local recipes = require("recipes")

recipes.typst_doc("course-work", {
    description = "Compile the course project to PDF",
    root = "course-project",
    input = "course-project/course-work.typ",
    output = "reports/course-work.pdf",
    inputs = {
        "course-project/**/*.typ",
        "course-project/bibliography.yaml",
        "course-project/assets/**",
    },
})

task("report-all", {
    description = "Compile every report of the course",
    depends = { "course-work" },
    tools = { "typst" },
})
