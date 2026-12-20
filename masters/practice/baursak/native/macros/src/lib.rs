mod meta;

use heck::ToSnakeCase;
use proc_macro2::TokenStream;
use quote::{format_ident, quote};
use std::fmt::Write;
use syn::{FnArg, ForeignItem, Item, ItemStruct, ReturnType, Signature, Type, parse_macro_input};

#[proc_macro]
pub fn bindings(input: proc_macro::TokenStream) -> proc_macro::TokenStream {
    let file = parse_macro_input!(input as syn::File);
    let mut declarations = TokenStream::new();
    let mut registrations = Vec::new();
    let mut items = file.items;
    let mut types = String::from("---@meta raylib\n\n");
    let mut fields = String::from("---@class raylib.Module\n");
    for (name, ty) in [
        ("int", "integer"),
        ("uint", "integer"),
        ("byte", "integer"),
        ("char", "integer"),
        ("ushort", "integer"),
        ("float", "number"),
        ("double", "number"),
        ("bool", "boolean"),
        ("pointer", meta::POINTER),
    ] {
        writeln!(types, "---@class raylib.{name}").unwrap();
        meta::class(&mut types, name, ty, &format!("value?: {ty}"));
        writeln!(fields, "---@field {name} raylib.{name}Type").unwrap();
    }

    // Only raymath needs its own declarations. The others come from sola_raylib::ffi.
    let Some(Item::Mod(math)) = items.pop() else {
        panic!("expected the raymath declarations from build.rs");
    };
    let (_, math) = math.content.unwrap();
    declarations.extend(quote! { #(#math)* });
    items.extend(math);

    for item in items {
        match item {
            Item::ForeignMod(block) => {
                for entry in block.items {
                    if let ForeignItem::Fn(f) = entry {
                        registrations.push(function(f.sig, &mut fields));
                    }
                }
            }
            Item::Struct(s) if !s.ident.to_string().starts_with("rAudio") => {
                declarations.extend(structure(&s));
                let name = &s.ident;
                meta::structure(&mut types, &s);
                writeln!(fields, "---@field {name} raylib.{name}Type").unwrap();
                let constructor = format_ident!("new_{}", name);
                registrations
                    .push(quote! { register(lua, module, stringify!(#name), #constructor)?; });
            }
            Item::Type(t) => {
                let name = t.ident.to_string();
                if let Type::Path(target) = *t.ty
                    && let Some(original) = target.path.get_ident()
                {
                    let original = original.to_string();
                    writeln!(types, "---@alias raylib.{name} raylib.{original}").unwrap();
                    writeln!(fields, "---@field {name} raylib.{original}Type").unwrap();
                    registrations
                        .push(quote! { module.set(#name, module.get::<Table>(#original)?)?; });
                }
            }
            Item::Enum(e) => {
                let name = e.ident;
                for variant in e.variants {
                    let key = variant.ident;
                    registrations
                        .push(quote! { module.set(stringify!(#key), #name::#key as i64)?; });
                }
            }
            Item::Const(c) => {
                let name = c.ident;
                let value = match *c.ty {
                    Type::Reference(_) => quote! { lua.create_string(&#name[..#name.len()-1])? },
                    _ => quote! { #name },
                };
                registrations.push(quote! { module.set(stringify!(#name), #value)?; });
            }
            _ => {}
        }
    }

    // Limit stack use in unoptimized builds when installing nearly a thousand functions.
    let groups = registrations.chunks(48).map(|chunk| {
        quote! {
            {
                fn group(lua: &Lua, module: &Table) -> Result<()> {
                    #(#chunk)*
                    Ok(())
                }
                group(lua, module)?;
            }
        }
    });

    quote! {
        #declarations

        const RAYLIB_META: &str = concat!(#types, "\n", #fields);

        fn install(lua: &Lua, module: &Table) -> Result<()> {
            #(#groups)*
            Ok(())
        }
    }
    .into()
}

fn structure(s: &ItemStruct) -> TokenStream {
    let name = &s.ident;
    let constructor = format_ident!("new_{}", name);
    let mut fields = TokenStream::new();
    let mut init = TokenStream::new();
    let count = s.fields.len();

    for (i, field) in s.fields.iter().enumerate() {
        let key = field.ident.as_ref().unwrap();
        let label = meta::field_name(field);
        fields.extend(quote! {
            fields.add_field_method_get(#label, |lua, this| this.0[0].#key.push(lua));
            fields.add_field_method_set(#label, |lua, this, v: Value| {
                this.0[0].#key = Native::read(lua, &v)?;
                Ok(())
            });
        });
        init.extend(quote! {
            if let Some(v) = args.get(#i) {
                result.#key = Native::read(lua, v)?;
            }
        });
    }

    quote! {
        impl Native for #name {
            fn read(_: &Lua, value: &Value) -> Result<Self> {
                let Value::UserData(data) = value else {
                    return Err(Error::runtime(concat!("expected ", stringify!(#name))));
                };
                Ok(data.borrow::<Buffer<Self>>()?.0[0])
            }

            fn push(self, lua: &Lua) -> Result<Value> {
                Ok(Value::UserData(lua.create_userdata(Buffer(vec![self].into_boxed_slice()))?))
            }

            fn fields<F: UserDataFields<Buffer<Self>>>(fields: &mut F) {
                #fields
            }
        }

        #[allow(non_snake_case)]
        fn #constructor(lua: &Lua, args: MultiValue) -> Result<#name> {
            if args.len() > #count {
                return Err(Error::runtime(concat!("too many fields for ", stringify!(#name))));
            }
            let mut result: #name = unsafe { std::mem::zeroed() };
            #init
            Ok(result)
        }
    }
}

fn type_name(ty: &Type) -> String {
    match ty {
        Type::Path(p) => p.path.segments.last().unwrap().ident.to_string(),
        _ => String::new(),
    }
}

fn argument(ty: &Type, i: usize, release: bool) -> (TokenStream, String) {
    let arg = quote! { &args[#i] };
    if type_name(ty).ends_with("Callback") {
        // Only native callbacks can run on raylib's audio thread.
        return (
            quote! { std::mem::transmute::<*mut std::ffi::c_void, #ty>(value::raw(#arg)?) },
            meta::POINTER.into(),
        );
    }

    let Type::Ptr(p) = ty else {
        return (
            quote! { <#ty as Native>::read(lua, #arg)? },
            meta::value(ty),
        );
    };

    let target = &p.elem;
    let name = type_name(target);

    if release || name == "c_void" && p.mutability.is_some() {
        (quote! { value::raw(#arg)?.cast() }, meta::POINTER.into())
    } else if p.const_token.is_some() && name == "c_void" {
        (
            quote! { value::bytes::<#target>(#arg)? },
            format!("string|{}", meta::POINTER),
        )
    } else if p.const_token.is_some() && matches!(name.as_str(), "c_char" | "c_uchar") {
        (
            quote! { value::input::<#target>(#arg)? },
            format!("string|{}", meta::buffer(target)),
        )
    } else if matches!(**target, Type::Ptr(_)) {
        (
            quote! { value::pointer::<*mut std::ffi::c_void>(#arg)?.cast() },
            meta::buffer(target),
        )
    } else {
        (
            quote! { value::pointer::<#target>(#arg)? },
            meta::buffer(target),
        )
    }
}

fn function(sig: Signature, fields: &mut String) -> TokenStream {
    if sig.variadic.is_some() {
        // TextFormat and TraceLog use Lua formatting in the module initializer.
        return TokenStream::new();
    }

    let name = &sig.ident;
    let c_name = name.to_string();
    let label = c_name
        .replace("2D", "_2d")
        .replace("3D", "_3d")
        .to_snake_case();
    let count = sig.inputs.len();
    let usage = format!("{label} expects {count} arguments");
    let release =
        c_name.starts_with("Unload") || matches!(c_name.as_str(), "MemFree" | "MemRealloc");
    let (arguments, types): (Vec<_>, Vec<_>) = sig
        .inputs
        .iter()
        .enumerate()
        .map(|(i, arg)| {
            let FnArg::Typed(arg) = arg else {
                unreachable!()
            };
            argument(&arg.ty, i, release)
        })
        .unzip();
    meta::function(fields, &label, &sig, &types);

    let call = quote! { #name(#(#arguments),*) };
    let body = match sig.output {
        ReturnType::Default => quote! { #call; Ok(()) },
        ReturnType::Type(_, ty) if matches!(*ty, Type::Ptr(ref p) if p.const_token.is_some() && type_name(&p.elem) == "c_char") =>
        {
            quote! { value::text(lua, #call) }
        }
        _ => quote! { #call.push(lua) },
    };

    quote! {
        module.set(#label, lua.create_function(|lua, args: MultiValue| {
            if args.len() != #count {
                return Err(Error::runtime(#usage));
            }
            unsafe { #body }
        })?)?;
    }
}
