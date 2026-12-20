local root = "baursak/native"
-- Keep Cargo artifacts outside the directory scanned by bk --definitions.
local target = "build/native"
local macos = is_plat("macos")
local ext = macos and ".dylib" or ".so"
-- Avoid capturing the workspace-specific package.path in the cached action.
local sh, copy, rename = sh, fs.copy, fs.rename

local raylib_output = root .. "/raylib.so"
local assets_output = root .. "/assets.so"

local function install(library, output)
    copy(target .. "/debug/" .. library, output .. ".tmp")
    rename(output .. ".tmp", output)
end

return {
    cache = {
        inputs = {
            root .. "/build.lua",
            root .. "/build.rs",
            root .. "/Cargo.toml",
            root .. "/Cargo.lock",
            root .. "/src/**/*.rs",
            root .. "/assets/Cargo.toml",
            root .. "/assets/src/**/*.rs",
            root .. "/macros/Cargo.toml",
            root .. "/macros/src/**/*.rs",
        },
        outputs = { raylib_output, assets_output },
        env = { "RUSTFLAGS", "CC", "CFLAGS" },
    },
    run = function()
        sh({ "cargo", "build", "--locked", "-p", "raylib", "--target-dir", "../../" .. target }, { cwd = root })
        install("libraylib" .. ext, raylib_output)

        local assets_cmd = {
            "cargo", "rustc", "--locked", "-p", "asset-pipeline-lua",
            "--lib", "--crate-type", "cdylib", "--target-dir", "../../" .. target,
        }
        if macos then
            -- Resolve the Lua 5.5 API against the host bk binary when loaded.
            assets_cmd[#assets_cmd + 1] = "--"
            assets_cmd[#assets_cmd + 1] = "-Clink-arg=-Wl,-undefined,dynamic_lookup"
        end

        sh(assets_cmd, { cwd = root })
        install("libassets" .. ext, assets_output)
    end,
}
