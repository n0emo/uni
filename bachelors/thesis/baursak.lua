local recipes = require("recipes")

recipes.typst_doc("thesis", {
    description = "Build the thesis PDF",
    input = "thesis.typ",
    output = "thesis.pdf",
    inputs = {
        "thesis.typ",
        "config.typ",
        "style.typ",
        "bibliography.yaml",
        "chapters/**/*.typ",
        "appendixes.typ",
        "appendixes/**/*.typ",
        "assets/**",
    },
})

recipes.typst_doc("presentation", {
    description = "Build the presentation PDF",
    input = "presentation.typ",
    output = "presentation.pdf",
    inputs = {
        "presentation.typ",
        "style.typ",
        "presentation/**/*.typ",
    },
})

task("build", {
    description = "Build the thesis and the presentation",
    depends = { "thesis", "presentation" },
    tools = { "typst" },
})

task("report-all", {
    description = "Build the thesis and the presentation",
    depends = { "build" },
    tools = { "typst" },
})

recipes.typst_fmt(".")
