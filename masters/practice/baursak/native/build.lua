local root = "baursak/native"
local library = is_plat("macos") and "libraylib.dylib" or "libraylib.so"
local output = root .. "/raylib.so"

return {
    cache = {
        inputs = {
            root .. "/build.lua",
            root .. "/build.rs",
            root .. "/Cargo.toml",
            root .. "/Cargo.lock",
            root .. "/src/**/*.rs",
            root .. "/macros/Cargo.toml",
            root .. "/macros/src/**/*.rs",
        },
        outputs = { output },
        env = { "RUSTFLAGS", "CC", "CFLAGS" },
    },
    run = function()
        sh({ "cargo", "build", "--locked", "--target-dir", "target" }, { cwd = root })
        fs.copy(root .. "/target/debug/" .. library, output .. ".tmp")
        fs.rename(output .. ".tmp", output)
    end,
}
