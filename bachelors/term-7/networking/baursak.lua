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

recipes.reports({
    prefix = "lab",
    items = { "1", "2", "3", "4", "5", "6" },
    extra_depends = { "course-work" },
    report_description = "Compile one lab's report to PDF",
    all_description = "Compile every report of the course",
})
