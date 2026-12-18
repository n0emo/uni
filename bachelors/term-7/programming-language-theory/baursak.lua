local recipes = require("recipes")

recipes.typst_doc("course-work", {
    description = "Compile the course work to PDF",
    root = "course-work",
    input = "course-work/course-work.typ",
    output = "reports/course-work.pdf",
    inputs = {
        "course-work/**/*.typ",
        "course-work/bibliography.yaml",
        "course-work/assets/**",
    },
})

task("report-all", {
    description = "Compile every report of the course",
    depends = { "course-work" },
    tools = { "typst" },
})
