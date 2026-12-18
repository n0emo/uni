local recipes = require("recipes")
local tools = require("tools")

tools.use("java", "javac", "jar")

local labs = { "1", "2" }

local function validate_lab(num)
    if num ~= "1" and num ~= "2" then
        error("unknown lab '" .. num .. "' (expected: 1, 2)")
    end
end

task("build", {
    description = "Compile one lab into an executable jar",
    args = { "num" },
    tools = { "javac", "jar" },
    run = function(args)
        validate_lab(args.num)

        local out_dir = "build/lab-" .. args.num
        local classes_dir = out_dir .. "/classes"
        local src_dir = "lab-" .. args.num .. "/src"

        fs.remove(out_dir, { recursive = true, missing_ok = true })
        fs.mkdir(classes_dir, { parents = true, exist_ok = true })

        local java_files = {}
        for path in fs.glob(src_dir .. "/*.java") do
            table.insert(java_files, path)
        end

        sh({ "javac", "-d", classes_dir, table.unpack(java_files) })

        if fs.is_dir(src_dir .. "/assets") then
            fs.copy(src_dir .. "/assets", classes_dir .. "/assets", { recursive = true })
        end

        local manifest = nil
        for path in fs.glob(src_dir .. "/*.mft") do
            manifest = path
            break
        end

        assert(manifest, "no .mft manifest found in " .. src_dir)
        sh({
            "jar",
            "--create",
            "--file",
            "build/lab-" .. args.num .. ".jar",
            "--manifest",
            manifest,
            "-C",
            classes_dir,
            ".",
        })
    end,
})

task("build-all", {
    description = "Compile every lab",
    tools = { "javac", "jar" },
    run = function()
        for _, num in ipairs(labs) do
            run("build", { num = num })
        end
    end,
})

task("run", {
    description = "Build and run one lab",
    args = recipes.extra_arg_specs({ "num" }),
    tools = { "java", "javac", "jar" },
    run = function(args)
        run("build", { num = args.num })

        local extra = recipes.collect_extra_args(args)
        sh({ "java", "-jar", "build/lab-" .. args.num .. ".jar", table.unpack(extra) })
    end,
})
