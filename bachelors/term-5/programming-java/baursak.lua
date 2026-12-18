local recipes = require("recipes")
local tools = require("tools")

tools.use("java", "lein")

local labs = { "1", "2", "3", "4" }

task("build-lab", {
    description = "Compile one lab",
    args = { "num" },
    tools = { "java", "lein" },
    run = function(args)
        sh({ "lein", "compile" }, { cwd = "lab-" .. args.num })
    end,
})

task("build:deanery", {
    description = "Compile the deanery web application",
    tools = { "java", "lein" },
    run = function()
        sh({ "lein", "compile" }, { cwd = "deanery" })
    end,
})

task("build", {
    description = "Compile every lab and the deanery web application",
    depends = { "build:deanery" },
    tools = { "java", "lein" },
    run = function()
        for _, num in ipairs(labs) do
            run("build-lab", { num = num })
        end
    end,
})

task("test", {
    description = "Run the quick sort tests of lab 1",
    tools = { "java", "lein" },
    run = function()
        sh({ "lein", "test" }, { cwd = "lab-1" })
    end,
})

task("run", {
    description = "Run one lab",
    args = recipes.extra_arg_specs({ "num" }),
    tools = { "java", "lein" },
    run = function(args)
        local extra = recipes.collect_extra_args(args)

        if #extra > 0 then
            sh({ "lein", "run", "--", table.unpack(extra) }, { cwd = "lab-" .. args.num })
        else
            sh({ "lein", "run" }, { cwd = "lab-" .. args.num })
        end
    end,
})

task("deanery:migrate", {
    description = "Apply the deanery database migrations (needs DATABASE_URL)",
    tools = { "java", "lein" },
    run = function()
        sh({ "lein", "migrate" }, { cwd = "deanery" })
    end,
})

task("deanery:rollback", {
    description = "Roll back the last deanery database migration (needs DATABASE_URL)",
    tools = { "java", "lein" },
    run = function()
        sh({ "lein", "rollback" }, { cwd = "deanery" })
    end,
})

task("deanery:serve", {
    description = "Run the deanery web application (needs DATABASE_URL)",
    tools = { "java", "lein" },
    run = function()
        sh({ "lein", "ring", "server-headless" }, { cwd = "deanery" })
    end,
})

recipes.typst_doc("course-work", {
    description = "Compile the course work to PDF",
    input = "course-work/course-work.typ",
    output = "reports/course-work.pdf",
    inputs = {
        "course-work/**/*.typ",
        "course-work/bibliography.yaml",
        "course-work/assets/**",
        "deanery/**",
    },
})

recipes.reports({
    items = { "lab-1", "lab-2", "lab-3", "lab-4", "practice-1", "practice-2", "practice-3" },
    extra_depends = { "course-work" },
    report_description = "Compile one work's report to PDF",
    all_description = "Compile every report of the course",
})
