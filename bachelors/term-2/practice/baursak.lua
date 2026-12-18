local recipes = require("recipes")

recipes.typst_doc("report", {
    description = "Compile the practice report to PDF",
    input = "report.typ",
    output = "reports/practice.pdf",
    inputs = {
        "report.typ",
        "assets/**",
    },
})

task("report-all", {
    description = "Compile the practice report to PDF",
    depends = { "report" },
    tools = { "typst" },
})
