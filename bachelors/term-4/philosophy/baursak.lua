local recipes = require("recipes")

recipes.typst_doc("essay", {
    description = "Compile the essay to PDF",
    input = "essay/report.typ",
    output = "reports/essay.pdf",
})

recipes.reports({
    prefix = "practice",
    items = { "1", "2", "3", "4", "5", "6-1", "6-2", "6-3", "7" },
    extra_depends = { "essay" },
    report_description = "Compile one practice's write-up to PDF",
    all_description = "Compile every practice and the essay",
})
