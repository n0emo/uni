local recipes = require("recipes")
local tools = require("tools")

local compiler = is_plat("windows") and "cl" or "c++"
tools.use("cargo", "cmake", compiler, "typst")

tool("blender", {
    install = {
        linux = "sudo pacman -S blender",
        macos = "brew install --cask blender",
        windows = "winget install BlenderFoundation.Blender",
    },
})

tool("glslangValidator", {
    install = {
        linux = "sudo pacman -S glslang",
        macos = "brew install glslang",
        windows = "winget install KhronosGroup.VulkanSDK",
    },
})

tool("FamiStudio", {
    check = function()
        local env_bin = os.getenv("FAMISTUDIO")
        if env_bin and env_bin ~= "" then
            return fs.exists(env_bin)
        end
        return has_cmd("FamiStudio")
    end,
    install = "Install FamiStudio and add it to PATH or set FAMISTUDIO",
})

local demo_tools = { "cargo", "cmake", compiler, "blender", "glslangValidator", "FamiStudio" }

--- Export Blender 3D meshes to GLB using asset-pipeline.
task("assets:models", {
    description = "Export Blender 3D models to GLB",
    tools = { "blender" },
    cache = {
        inputs = { "assets/models/scene.blend", "assets/models/kitchen.blend", "baursak/pipeline.lua", "baursak/native/assets.so" },
        outputs = {
            "build/assets/models/baursak.glb",
            "build/assets/models/skillet.glb",
            "build/assets/models/totem.glb",
            "build/assets/models/sprite-cube.glb",
            "build/assets/models/speaker.glb",
            "build/assets/models/shader-orb.glb",
        },
    },
    run = function()
        require("pipeline").build_models()
    end,
})

--- Pack Aseprite sprites and animations into a texture atlas.
task("assets:sprites", {
    description = "Export Aseprite sprites and animations to an atlas",
    cache = {
        inputs = {
            "assets/sprites/*.aseprite",
            "assets/sprites/*.ase",
            "baursak/native/assets.so",
        },
        outputs = {
            "build/assets/sprites/mascot.png",
            "build/assets/sprites/mascot.json",
            "build/assets/sprites/tree.png",
            "build/assets/sprites/tree.json",
        },
    },
    run = function()
        require("pipeline").build_sprites()
    end,
})

task("assets:shader-vs", {
    private = true,
    tools = { "glslangValidator" },
    cache = {
        inputs = { "assets/shaders/scene.vs", "baursak/native/assets.so" },
        depfile = ".baursak/deps/scene-vs.d",
        outputs = { "build/assets/shaders/scene.vs" },
    },
    run = function()
        require("pipeline").build_shader(
            "assets/shaders/scene.vs",
            "vertex",
            "build/assets/shaders/scene.vs",
            ".baursak/deps/scene-vs.d"
        )
    end,
})

task("assets:shader-fs", {
    private = true,
    tools = { "glslangValidator" },
    cache = {
        inputs = { "assets/shaders/scene.fs", "baursak/native/assets.so" },
        depfile = ".baursak/deps/scene-fs.d",
        outputs = { "build/assets/shaders/scene.fs" },
    },
    run = function()
        require("pipeline").build_shader(
            "assets/shaders/scene.fs",
            "fragment",
            "build/assets/shaders/scene.fs",
            ".baursak/deps/scene-fs.d"
        )
    end,
})

--- Validate and preprocess GLSL shaders with #include depfiles.
task("assets:shaders", {
    description = "Validate GLSL shaders and expand includes",
    tools = { "glslangValidator" },
    run = function()
        run("assets:shader-vs")
        run("assets:shader-fs")
    end,
})

--- Export FamiStudio music and sound effects.
task("assets:audio", {
    description = "Export FamiStudio music and SFX",
    tools = { "FamiStudio" },
    cache = {
        inputs = { "assets/audio/demo.fms", "baursak/native/assets.so" },
        outputs = { "build/assets/audio/manifest.json" },
    },
    run = function()
        require("pipeline").build_audio()
    end,
})

--- Build all demo assets (models, sprites, shaders, audio).
task("assets", {
    description = "Build all 3D demo assets",
    depends = { "assets:models", "assets:sprites", "assets:shaders", "assets:audio" },
    tools = { "blender", "glslangValidator", "FamiStudio" },
})

--- Run the 3D showcase demo with live Lua and asset hot reload.
task("demo", {
    description = "Run the 3D live hot-reload demo",
    args = { { name = "startup", default = "" } },
    depends = { "assets" },
    tools = demo_tools,
    run = function(args)
        require("live").run(args.startup)
    end,
})

--- Compile the internship report.
recipes.typst_doc("report", {
    description = "Compile the internship report",
    input = "report.typ",
    output = "reports/practice.pdf",
    inputs = { "report.typ" },
})

task("report-all", {
    description = "Compile the internship report",
    depends = { "report" },
    tools = { "typst" },
})

--- Check raylib, raymath, raygui, rlgl and asset-pipeline without opening a window.
task("check", {
    description = "Verify native raylib and asset-pipeline modules",
    tools = { "cargo", "cmake", compiler },
    run = function()
        dofile("baursak/check.lua")
    end,
})

task("rehearsal", {
    description = "Render all cues to build/rehearsal without opening editors",
    depends = { "assets" },
    tools = demo_tools,
    run = function()
        dofile("baursak/rehearsal.lua")
    end,
})
