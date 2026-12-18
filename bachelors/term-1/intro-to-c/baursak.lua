local recipes = require("recipes")

recipes.cmake()

recipes.reports({
    prefix = "lab",
    items = { "1", "2", "3", "4", "5", "6", "7" },
    report_description = "Compile one lab's report to PDF",
    all_description = "Compile every lab's report",
})
