local recipes = require("recipes")

recipes.typst_doc("abstract", {
    description = "Compile the abstract to PDF",
    input = "abstract/abstract.typ",
    output = "reports/abstract.pdf",
    inputs = {
        "abstract/abstract.typ",
        "abstract/config.typ",
        "abstract/template.typ",
        "abstract/chapters/*.typ",
        "abstract/bibliography.yaml",
    },
})

recipes.typst_doc("presentation", {
    description = "Compile the presentation to PDF",
    input = "abstract/presentation.typ",
    output = "reports/presentation.pdf",
    inputs = {
        "abstract/presentation.typ",
        "abstract/config.typ",
        "abstract/assets/pgups.png",
        "abstract/assets/*.jpg",
        "abstract/notes.typ",
    },
})

recipes.typst_doc("speaker-notes", {
    description = "Compile the speaker notes to PDF",
    input = "abstract/speaker-notes.typ",
    output = "reports/speaker-notes.pdf",
    inputs = {
        "abstract/speaker-notes.typ",
        "abstract/config.typ",
        "abstract/notes.typ",
    },
})

task("build", {
    description = "Compile the abstract, presentation and speaker notes",
    depends = { "abstract", "presentation", "speaker-notes" },
    tools = { "typst" },
})

task("report-all", {
    description = "Compile every report of the course",
    depends = { "abstract", "presentation", "speaker-notes" },
    tools = { "typst" },
})

recipes.typst_fmt("abstract", "Format the Typst sources")
