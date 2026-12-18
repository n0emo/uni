use std::ffi::{CStr, c_char, c_void};
use std::ptr;

use mlua::{
    Error, FromLua, IntoLua, LightUserData, Lua, MultiValue, Result, Table, UserData,
    UserDataFields, UserDataMethods, Value,
};

// A single value and an array have the same stable storage. Raylib can update
// a camera, image or output parameter in place without copying it back to Lua.
pub struct Buffer<T>(pub Box<[T]>);

pub trait Native: Copy + 'static {
    fn read(lua: &Lua, value: &Value) -> Result<Self>;
    fn push(self, lua: &Lua) -> Result<Value>;

    fn fields<F: UserDataFields<Buffer<Self>>>(_fields: &mut F) {}
}

macro_rules! scalars {
    ($($ty:ty),*) => {$(
        impl Native for $ty {
            fn read(lua: &Lua, value: &Value) -> Result<Self> {
                Self::from_lua(value.clone(), lua)
            }

            fn push(self, lua: &Lua) -> Result<Value> {
                self.into_lua(lua)
            }
        }
    )*};
}

scalars!(i8, u8, i16, u16, i32, u32, i64, u64, f32, f64, bool);

impl<T: Native, const N: usize> Native for [T; N] {
    fn read(lua: &Lua, value: &Value) -> Result<Self> {
        let table = Table::from_lua(value.clone(), lua)?;
        let mut items = unsafe { std::mem::zeroed::<Self>() };
        for (i, slot) in items.iter_mut().enumerate() {
            *slot = T::read(lua, &table.raw_get(i + 1)?)?;
        }
        Ok(items)
    }

    fn push(self, lua: &Lua) -> Result<Value> {
        let table = lua.create_table_with_capacity(N, 0)?;
        for (i, element) in self.into_iter().enumerate() {
            table.raw_set(i + 1, element.push(lua)?)?;
        }
        Ok(Value::Table(table))
    }
}

pub fn raw(value: &Value) -> Result<*mut c_void> {
    match value {
        Value::Nil => Ok(ptr::null_mut()),
        Value::LightUserData(p) => Ok(p.0),
        _ => Err(Error::runtime("expected a native pointer or nil")),
    }
}

impl<T: 'static> Native for *mut T {
    fn read(_: &Lua, value: &Value) -> Result<Self> {
        Ok(raw(value)?.cast())
    }

    fn push(self, _: &Lua) -> Result<Value> {
        Ok(if self.is_null() {
            Value::Nil
        } else {
            Value::LightUserData(LightUserData(self.cast()))
        })
    }
}

pub fn pointer<T: Native>(value: &Value) -> Result<*mut T> {
    if let Value::UserData(data) = value {
        return Ok(data.borrow_mut::<Buffer<T>>()?.0.as_mut_ptr());
    }
    Ok(raw(value)?.cast())
}

// The function's MultiValue roots the original string until the C call returns.
pub fn bytes<T>(value: &Value) -> Result<*const T> {
    if let Value::String(s) = value {
        return Ok(s.as_bytes_with_nul().as_ptr().cast());
    }
    Ok(raw(value)?.cast())
}

pub fn input<T: Native>(value: &Value) -> Result<*const T> {
    if matches!(value, Value::UserData(_)) {
        return Ok(pointer(value)?);
    }
    bytes(value)
}

pub unsafe fn text(lua: &Lua, p: *const c_char) -> Result<Value> {
    if p.is_null() {
        return Ok(Value::Nil);
    }
    let bytes = unsafe { CStr::from_ptr(p) }.to_bytes();
    Ok(Value::String(lua.create_string(bytes)?))
}

fn index(i: usize, len: usize) -> Result<usize> {
    if i == 0 || i > len {
        return Err(Error::runtime("array index out of bounds"));
    }
    Ok(i - 1)
}

impl<T: Native> UserData for Buffer<T> {
    fn add_fields<F: UserDataFields<Self>>(fields: &mut F) {
        T::fields(fields);
    }

    fn add_methods<M: UserDataMethods<Self>>(methods: &mut M) {
        methods.add_method("get", |lua, this, i: usize| {
            this.0[index(i, this.0.len())?].push(lua)
        });
        methods.add_method_mut("set", |lua, this, (i, value): (usize, Value)| {
            let i = index(i, this.0.len())?;
            this.0[i] = T::read(lua, &value)?;
            Ok(())
        });
        methods.add_method_mut("ptr", |_, this, i: Option<usize>| {
            let i = index(i.unwrap_or(1), this.0.len())?;
            Ok(LightUserData(ptr::from_mut(&mut this.0[i]).cast()))
        });
    }
}

// Only instantiated for plain C data with a valid all-zero representation.
pub fn register<T: Native>(
    lua: &Lua,
    module: &Table,
    name: &str,
    new: fn(&Lua, MultiValue) -> Result<T>,
) -> Result<()> {
    let class = lua.create_table()?;
    class.set("size", size_of::<T>())?;
    class.set(
        "new",
        lua.create_function(move |lua, args| Ok(Buffer(Box::new([new(lua, args)?]) as Box<[T]>)))?,
    )?;
    class.set(
        "array",
        lua.create_function(|_, n: usize| {
            if n == 0 {
                return Err(Error::runtime("expected a positive array length"));
            }
            let mut items = Vec::new();
            items.try_reserve_exact(n).map_err(Error::external)?;
            items.resize(n, unsafe { std::mem::zeroed::<T>() });
            Ok(Buffer(items.into_boxed_slice()))
        })?,
    )?;

    // Explicit, unchecked access to raylib-owned arrays. Indices start at 1.
    class.set(
        "read",
        lua.create_function(|lua, (p, i): (LightUserData, Option<usize>)| {
            let offset = index(i.unwrap_or(1), usize::MAX)?;
            if p.0.is_null() {
                return Err(Error::runtime("null pointer"));
            }
            unsafe { p.0.cast::<T>().add(offset).read() }.push(lua)
        })?,
    )?;
    class.set(
        "write",
        lua.create_function(|lua, (p, i, v): (LightUserData, usize, Value)| {
            let offset = index(i, usize::MAX)?;
            let item = T::read(lua, &v)?;
            if p.0.is_null() {
                return Err(Error::runtime("null pointer"));
            }
            unsafe { p.0.cast::<T>().add(offset).write(item) };
            Ok(())
        })?,
    )?;
    module.set(name, class)
}
