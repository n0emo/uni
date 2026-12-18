use std::{env, fs, path::PathBuf, process::Command};

// Use the exact headers Cargo resolved, even with a custom registry or a vendored build.
fn raylib_source() -> PathBuf {
    let output = Command::new(env::var_os("CARGO").unwrap())
        .args([
            "metadata",
            "--offline",
            "--format-version=1",
            "--filter-platform",
        ])
        .arg(env::var("TARGET").unwrap())
        .output()
        .unwrap();
    assert!(
        output.status.success(),
        "{}",
        String::from_utf8_lossy(&output.stderr)
    );

    let metadata: serde_json::Value = serde_json::from_slice(&output.stdout).unwrap();
    let sys = metadata["packages"]
        .as_array()
        .unwrap()
        .iter()
        .find(|p| p["name"] == "sola-raylib-sys")
        .unwrap();

    PathBuf::from(sys["manifest_path"].as_str().unwrap())
        .parent()
        .unwrap()
        .into()
}

fn main() {
    println!("cargo:rerun-if-changed=build.rs");
    println!("cargo:rerun-if-changed=Cargo.lock");
    if env::var("CARGO_CFG_TARGET_OS").unwrap() == "macos" {
        println!("cargo:rustc-link-arg=-Wl,-undefined,dynamic_lookup");
    }

    let root = raylib_source();
    let src = root.join("raylib/src");
    let gui = root.join("binding/raygui.h");
    let headers = |files: &str| {
        bindgen::Builder::default()
            .clang_arg(format!("-I{}", src.display()))
            .allowlist_file(files)
            .allowlist_recursively(false)
            .rustified_enum(".*")
            .layout_tests(false)
            .generate_comments(false)
    };

    let api = headers(".*(raylib|rlgl|raygui)[.]h")
        .header(gui.to_str().unwrap())
        .header(src.join("rlgl.h").to_str().unwrap())
        .generate()
        .unwrap();

    // sola-raylib exports raymath's C symbols, but omits their inline declarations from ffi.
    let math = headers(".*raymath[.]h")
        .header(src.join("raylib.h").to_str().unwrap())
        .header(src.join("raymath.h").to_str().unwrap())
        .generate_inline_functions(true)
        .generate()
        .unwrap();

    let output = PathBuf::from(env::var_os("OUT_DIR").unwrap());
    fs::write(
        output.join("api.rs"),
        format!("raylib_macros::bindings! {{\n{api}\nmod math {{ {math} }}\n}}"),
    )
    .unwrap();
    println!(
        "cargo:rustc-env=RAYLIB_HEADER={}",
        src.join("raylib.h").display()
    );
}
