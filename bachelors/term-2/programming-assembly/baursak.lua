local recipes = require("recipes")

recipes.reports({
    prefix = "lab",
    items = { "1-1", "1-2", "2-1" },
    report_description = "Compile one lab's report to PDF",
    all_description = "Compile every lab's report",
})
