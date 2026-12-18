local recipes = require("recipes")
local tools = require("tools")

tools.use("ngspice")

task("simulate", {
    description = "Run one lab's ngspice netlists in batch mode, writing their data next to them",
    args = { "num" },
    tools = { "ngspice" },
    run = function(args)
        local lab_dir = "lab-" .. args.num

        for path in fs.glob(lab_dir .. "/*.cir") do
            sh({ "ngspice", "-b", path.name }, { cwd = lab_dir, stdout = "null" })
        end
    end,
})

recipes.reports({
    prefix = "lab",
    items = { "1", "2", "3", "4", "5" },
    extra_tools = { "ngspice" },
    inputs = function(num)
        return { "lab-" .. num .. "/*.cir" }
    end,
    before_report = function(num)
        run("simulate", { num = num })
    end,
    report_description = "Compile one lab's report to PDF",
    all_description = "Compile every lab's report",
})
