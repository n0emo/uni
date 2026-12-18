local tools = require("tools")

tools.use("latexmk", "xelatex")

local homeworks = { "1" }
local item_tasks = {}

for _, num in ipairs(homeworks) do
    local sub_name = "report:" .. num
    table.insert(item_tasks, sub_name)

    task(sub_name, {
        private = true,
        tools = { "latexmk", "xelatex" },
        cache = {
            inputs = { "individual-homework-" .. num .. "/**" },
            outputs = { "reports/homework-" .. num .. ".pdf" },
        },
        run = function()
            local root = fs.cwd()

            fs.mkdir("reports", { parents = true, exist_ok = true })
            fs.mkdir("build", { parents = true, exist_ok = true })

            sh({
                "latexmk",
                "-xelatex",
                "-cd",
                "-interaction=nonstopmode",
                "-halt-on-error",
                "-outdir=" .. tostring(root / "reports"),
                "-auxdir=" .. tostring(root / "build" / ("homework-" .. num)),
                "-jobname=homework-" .. num,
                "individual-homework-" .. num .. "/doc.tex",
            })
        end,
    })
end

task("report", {
    description = "Compile one individual homework to PDF",
    args = { "num" },
    tools = { "latexmk", "xelatex" },
    run = function(args)
        local valid = false
        for _, num in ipairs(homeworks) do
            if num == args.num then
                valid = true
                break
            end
        end

        if not valid then
            error("unknown homework '" .. args.num .. "' (expected: " .. table.concat(homeworks, ", ") .. ")")
        end

        run("report:" .. args.num)
    end,
})

task("report-all", {
    description = "Compile every individual homework",
    depends = item_tasks,
    tools = { "latexmk", "xelatex" },
})
