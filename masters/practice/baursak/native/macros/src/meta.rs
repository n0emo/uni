// Build LuaLS types alongside the registrations from the same bindgen declarations.
use heck::ToSnakeCase;
use std::fmt::Write;
use syn::{FnArg, ItemStruct, Pat, ReturnType, Signature, Type};

use super::type_name;

pub const POINTER: &str = "lightuserdata|nil";

pub fn value(ty: &Type) -> String {
    match ty {
        Type::Array(a) => return format!("{}[]", value(&a.elem)),
        Type::Ptr(_) => return POINTER.into(),
        _ => {}
    }
    match type_name(ty).as_str() {
        "bool" => "boolean".into(),
        "f32" | "f64" => "number".into(),
        "ModelAnimPose" => POINTER.into(),
        name if name.starts_with("c_") => "integer".into(),
        name => format!("raylib.{name}"),
    }
}

pub fn buffer(ty: &Type) -> String {
    let name = type_name(ty);
    let name = match name.as_str() {
        "c_int" => "int",
        "c_uint" => "uint",
        "c_uchar" => "byte",
        "c_char" => "char",
        "f32" => "float",
        _ if matches!(ty, Type::Ptr(_)) => "pointer",
        _ => &name,
    };
    format!("raylib.{name}|{POINTER}")
}

pub fn field_name(field: &syn::Field) -> String {
    field
        .ident
        .as_ref()
        .unwrap()
        .to_string()
        .trim_end_matches('_')
        .to_snake_case()
}

pub fn class(out: &mut String, name: &str, item: &str, params: &str) {
    writeln!(
        out,
        r#"---@field get fun(self: raylib.{name}, index: integer): {item}
---@field set fun(self: raylib.{name}, index: integer, value: {item})
---@field ptr fun(self: raylib.{name}, index?: integer): lightuserdata

---@class raylib.{name}Type
---@field size integer
---@field new fun({params}): raylib.{name}
---@field array fun(length: integer): raylib.{name}
---@field read fun(ptr: lightuserdata, index?: integer): {item}
---@field write fun(ptr: lightuserdata, index: integer, value: {item})
"#
    )
    .unwrap();
}

pub fn structure(out: &mut String, s: &ItemStruct) {
    let name = s.ident.to_string();
    writeln!(out, "---@class raylib.{name}").unwrap();
    let mut params = Vec::new();
    for field in &s.fields {
        let key = field_name(field);
        let ty = value(&field.ty);
        writeln!(out, "---@field {key} {ty}").unwrap();
        params.push(format!("{key}?: {ty}"));
    }
    class(out, &name, &format!("raylib.{name}"), &params.join(", "));
}

pub fn function(out: &mut String, label: &str, sig: &Signature, types: &[String]) {
    let params = sig
        .inputs
        .iter()
        .zip(types)
        .map(|(arg, ty)| {
            let FnArg::Typed(arg) = arg else {
                unreachable!()
            };
            let Pat::Ident(p) = &*arg.pat else {
                unreachable!()
            };
            let mut key = p.ident.to_string().to_snake_case();
            if key == "end" {
                key.push('_');
            }
            format!("{key}: {ty}")
        })
        .collect::<Vec<_>>();
    write!(out, "---@field {label} fun({})", params.join(", ")).unwrap();
    if let ReturnType::Type(_, ty) = &sig.output {
        let result = if matches!(&**ty, Type::Ptr(p) if p.const_token.is_some() && type_name(&p.elem) == "c_char")
        {
            "string|nil".into()
        } else {
            value(ty)
        };
        write!(out, ": {result}").unwrap();
    }
    out.push('\n');
}
