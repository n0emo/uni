local recipes = require("recipes")
local tools = require("tools")

tools.use("uv")

local notebook_labs = { "3", "4", "5", "6", "7", "8", "9", "10", "11" }

recipes.typst_doc("abstract", {
    description = "Compile the abstract to PDF",
    input = "abstract/abstract.typ",
    output = "reports/abstract.pdf",
    inputs = {
        "abstract/abstract.typ",
        "abstract/template.typ",
        "abstract/config.typ",
        "abstract/style.typ",
        "abstract/chapters/**/*.typ",
        "abstract/bibliography.yaml",
        "abstract/assets/**",
    },
})

recipes.typst_doc("presentation", {
    description = "Compile the presentation to PDF",
    input = "abstract/presentation.typ",
    output = "reports/presentation.pdf",
    inputs = {
        "abstract/presentation.typ",
        "abstract/config.typ",
        "abstract/style.typ",
        "abstract/presentation/**/*.typ",
        "abstract/bibliography.yaml",
        "abstract/assets/**",
    },
})

recipes.typst_doc("speaker-notes", {
    description = "Compile the presentation script with slide timings",
    input = "abstract/speaker-notes.typ",
    output = "reports/speaker-notes.pdf",
    inputs = {
        "abstract/speaker-notes.typ",
        "abstract/presentation/notes.typ",
    },
})

task("build", {
    description = "Compile the abstract, presentation and speaker notes",
    depends = { "abstract", "presentation", "speaker-notes" },
    tools = { "typst" },
})

recipes.reports({
    prefix = "lab",
    items = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "10", "11" },
    extra_depends = { "abstract", "presentation", "speaker-notes" },
    report_description = "Compile one laboratory report (1-11)",
    all_description = "Compile all 11 laboratory reports, the abstract, presentation and speaker notes",
})

recipes.typst_fmt("abstract", "Format the abstract and presentation Typst sources")

task("execute", {
    description = "Execute one lab notebook and save its outputs",
    args = { "num" },
    tools = { "uv" },
    run = function(args)
        local valid = false
        for _, num in ipairs(notebook_labs) do
            if num == args.num then
                valid = true
                break
            end
        end

        if not valid then
            error("unknown notebook lab '" .. args.num .. "' (expected: " .. table.concat(notebook_labs, ", ") .. ")")
        end

        sh({
            "uv",
            "run",
            "--frozen",
            "python",
            "-m",
            "nbconvert",
            "--to",
            "notebook",
            "--execute",
            "--inplace",
            "--ExecutePreprocessor.timeout=1800",
            "--ExecutePreprocessor.record_timing=False",
            "--NotebookExporter.preprocessors=nbconvert.preprocessors.CoalesceStreamsPreprocessor",
            "--CoalesceStreamsPreprocessor.enabled=True",
            "lab-" .. args.num .. "/lab.ipynb",
        })
    end,
})

task("execute-all", {
    description = "Execute the lab notebooks serially",
    tools = { "uv" },
    run = function()
        for _, num in ipairs(notebook_labs) do
            run("execute", { num = num })
        end
    end,
})

task("lab", {
    description = "Launch JupyterLab for the laboratory work",
    tools = { "uv" },
    run = "uv run --frozen python -m jupyterlab",
})
