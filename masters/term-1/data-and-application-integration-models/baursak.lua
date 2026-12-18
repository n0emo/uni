local recipes = require("recipes")
local tools = require("tools")

tools.use("julia")

local solver_labs = { "1", "2", "3", "5" }

recipes.typst_doc("review", {
    description = "Compile the Saaty AHP interface and source code review to PDF",
    input = "saaty-ahp-review/report.typ",
    output = "reports/saaty-ahp-review.pdf",
    inputs = {
        "common.typ",
        "saaty-ahp-review/*.typ",
        "saaty-ahp-review/excerpts/*.txt",
        "saaty-ahp-review/screenshots/*.png",
    },
})

recipes.reports({
    prefix = "lab",
    items = { "1", "2", "3", "4", "5" },
    extra_depends = { "review" },
    report_description = "Compile one lab's report from saved results to PDF",
    all_description = "Compile all five lab reports and the Saaty AHP review",
})

task("solve", {
    description = "Regenerate Julia solver results for the selected lab",
    args = { "num" },
    tools = { "julia" },
    run = function(args)
        local valid = false
        for _, num in ipairs(solver_labs) do
            if num == args.num then
                valid = true
                break
            end
        end

        if not valid then
            error("unknown solver lab '" .. args.num .. "' (expected: 1, 2, 3, 5)")
        end

        if args.num == "3" then
            sh(
                { "julia", "--startup-file=no", "lab-3/solve.jl", "--demo-tsv" },
                { stdout = { file = "lab-3/results/demo.tsv" } }
            )
        else
            sh({ "julia", "--startup-file=no", "lab-" .. args.num .. "/solve.jl" })
        end
    end,
})

task("expert", {
    description = "Start an interactive consultation for the photo workshop expert system",
    tools = { "julia" },
    run = "julia --startup-file=no lab-3/solve.jl --interactive",
})

task("test", {
    description = "Run tests for the solvers and expert system rules",
    tools = { "julia" },
    run = function()
        for _, num in ipairs(solver_labs) do
            sh({ "julia", "--startup-file=no", "lab-" .. num .. "/test.jl" })
        end
    end,
})
