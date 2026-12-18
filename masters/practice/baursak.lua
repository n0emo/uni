local recipes = require("recipes")
local tools = require("tools")

local compiler = is_plat("windows") and "cl" or "c++"
tools.use("cargo", "cmake", compiler, "typst")

local demo_tools = { "cargo", "cmake", compiler }

--- Run the arcade demo with live Lua reload.
task("demo", {
    args = { { name = "startup", default = "check" } },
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

--- Check raylib, raymath, raygui and rlgl without opening a window.
task("check", {
    tools = demo_tools,
    run = function()
        dofile("baursak/check.lua")
    end,
})
