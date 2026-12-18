local recipes = require("recipes")

recipes.reports({
    prefix = "practice",
    items = { "1", "2", "3", "4", "5", "6", "7", "8" },
    report_description = "Compile one practice's report to PDF",
    all_description = "Compile every practice's report",
})
