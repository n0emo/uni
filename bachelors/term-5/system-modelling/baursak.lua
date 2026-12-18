local recipes = require("recipes")
local tools = require("tools")

tools.use("miniserve", "plantuml")

task("run-lab-4", {
    description = "Serve the H2/M/1 simulation page of lab 4 at http://localhost:8080",
    tools = { "miniserve" },
    run = "miniserve --index index.html lab-4/src",
})

task("diagram", {
    description = "Render the lab 7 use case diagram to SVG",
    tools = { "plantuml" },
    cache = {
        inputs = { "lab-7/diagram-1.puml" },
        outputs = { "lab-7/assets/use-case.svg" },
    },
    run = "plantuml -tsvg -o assets lab-7/diagram-1.puml",
})

recipes.typst_doc("course-work", {
    description = "Compile the course work to PDF",
    input = "course-work/course-work.typ",
    output = "reports/course-work.pdf",
    inputs = {
        "course-work/**/*.typ",
        "course-work/bibliography.yaml",
        "course-work/assets/**",
    },
})

recipes.reports({
    items = { "lab-4", "lab-5-1", "lab-5-2", "lab-6", "lab-7" },
    extra_depends = { "course-work" },
    report_description = "Compile one lab's report to PDF",
    all_description = "Compile every report of the course",
})
