local recipes = require("recipes")

recipes.typst_doc("presentation", {
    description = "Compile the presentation to PDF",
    input = "presentation/presentation.typ",
    output = "reports/presentation.pdf",
    inputs = {
        "presentation/presentation.typ",
        "presentation/config.typ",
        "presentation/assets/*",
        "presentation/notes.typ",
    },
})

recipes.typst_doc("speaker-notes", {
    description = "Compile the speaker notes to PDF",
    input = "presentation/speaker-notes.typ",
    output = "reports/speaker-notes.pdf",
    inputs = {
        "presentation/speaker-notes.typ",
        "presentation/config.typ",
        "presentation/notes.typ",
    },
})

task("build", {
    description = "Compile the presentation and speaker notes",
    depends = { "presentation", "speaker-notes" },
    tools = { "typst" },
})

task("report-all", {
    description = "Compile every report of the course",
    depends = { "presentation", "speaker-notes" },
    tools = { "typst" },
})

recipes.typst_fmt("presentation", "Format the Typst sources")
