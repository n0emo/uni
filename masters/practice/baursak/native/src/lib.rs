mod value;

use mlua::{Error, Function, LightUserData, Lua, MultiValue, Result, Table, UserDataFields, Value};
use sola_raylib::ffi::*;
use value::{Buffer, Native, register};

include!(concat!(env!("OUT_DIR"), "/api.rs"));

#[mlua::lua_module]
fn raylib(lua: &Lua) -> Result<Table> {
    let module = lua.create_table()?;
    install(lua, &module)?;
    define_constants(lua, &module)?;

    macro_rules! scalar {
        ($name:literal, $ty:ty) => {
            register::<$ty>(lua, &module, $name, |lua, args| match args.front() {
                Some(v) => Native::read(lua, v),
                None => Ok(Default::default()),
            })?;
        };
    }

    scalar!("int", i32);
    scalar!("uint", u32);
    scalar!("byte", u8);
    scalar!("char", std::ffi::c_char);
    scalar!("ushort", u16);
    scalar!("float", f32);
    scalar!("double", f64);
    scalar!("bool", bool);
    scalar!("pointer", *mut std::ffi::c_void);

    module.set(
        "string",
        lua.create_function(|lua, (p, size): (LightUserData, Option<usize>)| {
            if let Some(size) = size {
                if p.0.is_null() {
                    return Err(Error::runtime("null pointer"));
                }
                let bytes = unsafe { std::slice::from_raw_parts(p.0.cast::<u8>(), size) };
                return Ok(Value::String(lua.create_string(bytes)?));
            }
            unsafe { value::text(lua, p.0.cast()) }
        })?,
    )?;

    // Never pass user text directly to a variadic printf format parameter.
    let format: Function = lua.globals().get::<Table>("string")?.get("format")?;
    module.set("text_format", format.clone())?;
    module.set(
        "trace_log",
        lua.create_function(move |_, (level, args): (i32, MultiValue)| {
            let message = format.call::<mlua::LuaString>(args)?;
            unsafe {
                TraceLog(
                    level,
                    c"%s".as_ptr(),
                    message
                        .as_bytes_with_nul()
                        .as_ptr()
                        .cast::<std::ffi::c_char>(),
                )
            };
            Ok(())
        })?,
    )?;

    module.set(
        "baursak_meta",
        lua.create_function(baursak_meta)?.bind(module.clone())?,
    )?;
    Ok(module)
}

fn baursak_meta(_: &Lua, module: Table) -> Result<String> {
    use std::{collections::BTreeMap, fmt::Write};

    // Include the header's color literals and compatibility aliases as installed.
    let mut constants = BTreeMap::new();
    for pair in module.pairs::<String, Value>() {
        let (name, value) = pair?;
        let ty = match value {
            Value::Integer(_) => "integer",
            Value::Number(_) => "number",
            Value::String(_) => "string",
            Value::UserData(_) => "raylib.Color",
            _ => continue,
        };
        constants.insert(name, ty);
    }

    let mut text = RAYLIB_META.to_owned();
    for (name, ty) in constants {
        writeln!(text, "---@field {name} {ty}").unwrap();
    }
    text.push_str(
        r#"---@field string fun(ptr: lightuserdata, size?: integer): string|nil
---@field text_format fun(format: string, ...): string
---@field trace_log fun(level: integer, format: string, ...)
---@field baursak_meta fun(): string
local raylib = {}
return raylib
"#,
    );
    Ok(text)
}

// Bindgen omits the compound color literals and compatibility aliases.
fn define_constants(lua: &Lua, module: &Table) -> Result<()> {
    for line in include_str!(env!("RAYLIB_HEADER")).lines() {
        let Some(definition) = line.strip_prefix("#define ") else {
            continue;
        };
        let mut words = definition.split_whitespace();
        let (Some(name), Some(value)) = (words.next(), words.next()) else {
            continue;
        };

        if value.starts_with("CLITERAL(Color)") {
            let rgba = definition
                .split_once('{')
                .unwrap()
                .1
                .split_once('}')
                .unwrap()
                .0;
            let mut channels = rgba.split(',').map(|s| s.trim().parse::<u8>().unwrap());
            let mut next = || channels.next().unwrap();
            let color = Color {
                r: next(),
                g: next(),
                b: next(),
                a: next(),
            };
            module.set(name, color.push(lua)?)?;
        } else if module.contains_key(value)? {
            module.set(name, module.get::<Value>(value)?)?;
        }
    }
    Ok(())
}
