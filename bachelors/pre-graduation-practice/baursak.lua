local recipes = require("recipes")

recipes.typst_doc("build", {
    description = "Build the practice report PDF",
    input = "practice.typ",
    output = "practice.pdf",
    inputs = {
        "practice.typ",
        "config.toml",
        "bibliography.yaml",
        "assets/**",
    },
})

task("report-all", {
    description = "Build the practice report PDF",
    depends = { "build" },
    tools = { "typst" },
})

recipes.typst_fmt(".")
