local recipes = require("recipes")
local tools = require("tools")

local windows = is_plat("windows")
local build_tools
local run_tools

if windows then
    tools.use("cargo", "cl")
    build_tools = { "cargo", "cl" }
    run_tools = { "cargo", "cl" }
else
    tools.use("cargo", "rustup", "x86_64-pc-windows-gnu", "c++", "x86_64-w64-mingw32-gcc", "wine")
    build_tools = { "cargo", "rustup", "x86_64-pc-windows-gnu", "c++", "x86_64-w64-mingw32-gcc" }
    run_tools = { "cargo", "rustup", "x86_64-pc-windows-gnu", "c++", "x86_64-w64-mingw32-gcc", "wine" }
end

local cpp_labs = { "1", "2", "5" }

task("build-lab", {
    description = "Build one C/C++ lab with its nbs recipe (1, 2 or 5)",
    args = { "num" },
    tools = windows and { "cl" } or { "c++", "x86_64-w64-mingw32-gcc" },
    run = function(args)
        local lab_dir = "lab-" .. args.num
        local nbs = fs.cwd() / lab_dir / (windows and "nbs.exe" or "nbs")

        if windows then
            if not fs.is_file(nbs) then
                sh({ "cl", "-nologo", "-EHsc", "nbs.cpp", "-Fe:nbs.exe" }, { cwd = lab_dir })
            end

            sh({ tostring(nbs) }, { cwd = lab_dir })
        else
            if not fs.is_file(nbs) then
                sh({ "c++", "nbs.cpp", "-o", "nbs" }, { cwd = lab_dir })
            end

            sh({ tostring(nbs) }, { cwd = lab_dir })
        end
    end,
})

task("build-rust", {
    description = "Build the Rust labs (3, 4 and 6)",
    tools = windows and { "cargo" } or { "cargo", "rustup", "x86_64-pc-windows-gnu" },
    run = windows and "cargo build --workspace" or "cargo build --workspace --target x86_64-pc-windows-gnu",
})

task("build", {
    description = "Build every lab",
    depends = { "build-rust" },
    tools = build_tools,
    run = function()
        for _, num in ipairs(cpp_labs) do
            run("build-lab", { num = num })
        end
    end,
})

task("run", {
    description = "Build and run one lab",
    args = recipes.extra_arg_specs({ "num" }),
    tools = run_tools,
    run = function(args)
        local num = args.num
        local extra = recipes.collect_extra_args(args)
        local root = fs.cwd()

        if windows then
            if fs.is_file("lab-" .. num .. "/nbs.cpp") then
                run("build-lab", { num = num })
                sh({ tostring(root / ("lab-" .. num) / "build" / "app.exe"), table.unpack(extra) })
            else
                sh({ "cargo", "run", "-q", "-p", "lab-" .. num, "--", table.unpack(extra) })
            end

            return
        end

        if num == "1" or num == "5" then
            run("build-lab", { num = num })
            sh({ tostring(root / ("lab-" .. num) / "build" / "app"), table.unpack(extra) })
        elseif num == "2" then
            run("build-lab", { num = "2" })
            sh(
                { "wine", "lab-2/build/app.exe", table.unpack(extra) },
                { env = { WINEDEBUG = "-all" } }
            )
        else
            sh(
                {
                    "cargo",
                    "run",
                    "-q",
                    "-p",
                    "lab-" .. num,
                    "--target",
                    "x86_64-pc-windows-gnu",
                    "--",
                    table.unpack(extra),
                },
                { env = { WINEDEBUG = "-all" } }
            )
        end
    end,
})

recipes.reports({
    prefix = "lab",
    items = { "1", "2", "3", "4", "5", "6" },
    report_description = "Compile one lab's report to PDF",
    all_description = "Compile every lab's report",
})
