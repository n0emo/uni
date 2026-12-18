local recipes = require("recipes")

task("default", {
    quiet = true,
    run = "bk --list",
})

task("definitions", {
    description = "Regenerate LuaLS type definitions in meta/",
    run = function()
        sh({ "bk", "--definitions" })
    end,
})

task("report-all", {
    description = "Compile every report across the workspace",
    depends = { "//**:report-all" },
})

recipes.typst_fmt(".", "Format all Typst sources across the repository")
