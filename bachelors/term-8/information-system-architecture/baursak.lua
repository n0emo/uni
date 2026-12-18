local recipes = require("recipes")

recipes.reports({
    prefix = "lab",
    items = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "10" },
    report_description = "Compile one lab's report to PDF",
    all_description = "Compile every lab's report",
})

recipes.notebooks({
    items = { "2", "3", "4", "6", "9" },
})
