---Shared task builders reused across repository projects.
local tools = require("tools")

local M = {}

local DEFAULT_EXTRA_ARGS = 12

---@param ... string[]|nil
---@return string[]
local function merge_list(...)
    local result = {}

    for i = 1, select("#", ...) do
        local list = select(i, ...)
        if list then
            for _, value in ipairs(list) do
                table.insert(result, value)
            end
        end
    end

    return result
end

local function contains(list, target)
    for _, item in ipairs(list) do
        if item == target then
            return true
        end
    end

    return false
end

---Build an argument schema with required prefix arguments followed by optional variadic slots.
---@param prefix_args? (string|TaskArgument)[]
---@param count? integer
---@return (string|TaskArgument)[]
function M.extra_arg_specs(prefix_args, count)
    local specs = {}
    local limit = count or DEFAULT_EXTRA_ARGS

    if prefix_args then
        for _, item in ipairs(prefix_args) do
            table.insert(specs, item)
        end
    end

    for i = 1, limit do
        table.insert(specs, { name = "arg" .. i, optional = true })
    end

    return specs
end

---Collect non-nil optional positional arguments declared with `extra_arg_specs`.
---@param args table<string, string?>
---@param count? integer
---@return string[]
function M.collect_extra_args(args, count)
    local values = {}
    local limit = count or DEFAULT_EXTRA_ARGS

    for i = 1, limit do
        local value = args["arg" .. i]
        if value ~= nil then
            table.insert(values, value)
        end
    end

    return values
end

local function depfile_path(name)
    return ".baursak/deps/" .. name:gsub("[^%w._-]", "_") .. ".d"
end

---Compile a Typst source file to PDF, creating missing output parent directories.
---@param input PathLike
---@param output PathLike
---@param root? PathLike
---@param depfile? PathLike
function M.typst_compile(input, output, root, depfile)
    local parent = tostring(fs.path(output).parent)

    if parent ~= "" then
        fs.mkdir(parent, { parents = true, exist_ok = true })
    end

    local cmd = { "typst", "compile", "--root", root or "." }

    if depfile then
        local dep_parent = tostring(fs.path(depfile).parent)
        if dep_parent ~= "" then
            fs.mkdir(dep_parent, { parents = true, exist_ok = true })
        end

        table.insert(cmd, "--deps")
        table.insert(cmd, depfile)
        table.insert(cmd, "--deps-format")
        table.insert(cmd, "make")
    end

    table.insert(cmd, input)
    table.insert(cmd, output)

    sh(cmd)
end

---@class TypstDocOptions
---@field input PathLike
---@field output PathLike
---@field root? PathLike
---@field description? string
---@field inputs? PathLike[]

---Register a cached Typst document compilation task.
---@param name string
---@param opts TypstDocOptions
function M.typst_doc(name, opts)
    tools.use("typst")

    local depfile = depfile_path(name)
    local inputs = opts.inputs and merge_list(opts.inputs) or {}

    if not contains(inputs, opts.input) then
        table.insert(inputs, 1, opts.input)
    end

    task(name, {
        description = opts.description,
        tools = { "typst" },
        cache = {
            inputs = inputs,
            depfile = depfile,
            outputs = { opts.output },
        },
        run = function()
            M.typst_compile(opts.input, opts.output, opts.root, depfile)
        end,
    })
end

---Register a `fmt` task running `typstyle` on the given target directory.
---@param target? PathLike
---@param description? string
function M.typst_fmt(target, description)
    tools.use("typstyle")

    task("fmt", {
        description = description or "Format all Typst sources",
        tools = { "typstyle" },
        run = function()
            sh({ "typstyle", "--inplace", "--line-width", "100", "--wrap-text", target or "." })
        end,
    })
end

---@class ReportsOptions
---@field items string[]
---@field prefix? string
---@field arg_name? string
---@field root? PathLike
---@field extra_tools? string[]
---@field extra_depends? string[]
---@field validate? boolean
---@field before_report? fun(item: string)
---@field inputs? fun(item: string): PathLike[]
---@field src? fun(item: string): PathLike
---@field out? fun(item: string): PathLike
---@field report_description? string
---@field all_description? string

---Register `report` and `report-all` Typst compilation tasks.
---@param opts ReportsOptions
function M.reports(opts)
    local report_tools = merge_list({ "typst" }, opts.extra_tools)
    tools.use(table.unpack(report_tools))

    local arg_name = opts.arg_name or (opts.prefix and "num" or "work")
    local root = opts.root or "."

    local function resolve_paths(item)
        local slug = opts.prefix and (opts.prefix .. "-" .. item) or item
        local input = opts.src and opts.src(item) or (slug .. "/report.typ")
        local output = opts.out and opts.out(item) or ("reports/" .. slug .. ".pdf")
        return input, output
    end

    local item_tasks = {}

    for _, item in ipairs(opts.items or {}) do
        local sub_name = "report:" .. item
        local input, output = resolve_paths(item)
        local depfile = depfile_path(sub_name)
        local inputs = opts.inputs and merge_list(opts.inputs(item)) or {}

        if not contains(inputs, input) then
            table.insert(inputs, 1, input)
        end

        table.insert(item_tasks, sub_name)

        task(sub_name, {
            private = true,
            tools = report_tools,
            cache = {
                inputs = inputs,
                depfile = depfile,
                outputs = { output },
            },
            run = function()
                if opts.before_report then
                    opts.before_report(item)
                end

                M.typst_compile(input, output, root, depfile)
            end,
        })
    end

    task("report", {
        description = opts.report_description or "Compile one report to PDF",
        args = { arg_name },
        tools = report_tools,
        run = function(args)
            local item = args[arg_name]

            if opts.items and contains(opts.items, item) then
                run("report:" .. item)
                return
            end

            if opts.items and opts.validate ~= false then
                error("unknown report target '" .. item .. "' (expected: " .. table.concat(opts.items, ", ") .. ")")
            end

            if opts.before_report then
                opts.before_report(item)
            end

            local input, output = resolve_paths(item)
            M.typst_compile(input, output, root)
        end,
    })

    task("report-all", {
        description = opts.all_description or "Compile every report",
        depends = merge_list(item_tasks, opts.extra_depends),
        tools = report_tools,
    })
end

---@class CMakeOptions
---@field configure_inputs? PathLike[]

---Register CMake + Ninja `configure` and `build` tasks.
---@param opts? CMakeOptions
function M.cmake(opts)
    opts = opts or {}
    tools.use("cmake", "ninja")

    task("configure", {
        description = "Configure a CMake project with Ninja",
        tools = { "cmake", "ninja" },
        cache = {
            inputs = opts.configure_inputs or { "CMakeLists.txt", "lab-*/CMakeLists.txt" },
            outputs = { "build/build.ninja" },
        },
        run = "cmake -S . -B build -G Ninja",
    })

    task("build", {
        description = "Build a configured CMake project",
        depends = { "configure" },
        tools = { "cmake", "ninja" },
        run = "cmake --build build",
    })
end

---@class DotnetOptions
---@field build_description? string
---@field run? boolean
---@field forward_args? boolean
---@field run_description? string
---@field serve? boolean
---@field serve_description? string
---@field publish? boolean
---@field publish_description? string
---@field env? table<string, string|false>

---Register .NET `build`, `run`, and optional `serve` / `publish` tasks.
---@param opts? DotnetOptions
function M.dotnet(opts)
    opts = opts or {}
    tools.use("dotnet")

    local function run_dotnet(cmd_args)
        sh(cmd_args, opts.env and { env = opts.env } or nil)
    end

    task("build", {
        description = opts.build_description or "Build a .NET project",
        tools = { "dotnet" },
        run = function()
            run_dotnet({ "dotnet", "build" })
        end,
    })

    if opts.run ~= false then
        local run_args = opts.forward_args and M.extra_arg_specs() or {}

        task("run", {
            description = opts.run_description or "Run a .NET project, ignoring launchSettings.json",
            args = run_args,
            tools = { "dotnet" },
            run = function(args)
                local cmd = { "dotnet", "run", "--no-launch-profile" }
                local extra = opts.forward_args and M.collect_extra_args(args) or {}

                if #extra > 0 then
                    table.insert(cmd, "--")
                    for _, value in ipairs(extra) do
                        table.insert(cmd, value)
                    end
                end

                run_dotnet(cmd)
            end,
        })
    end

    if opts.serve then
        task("serve", {
            description = opts.serve_description or "Run a .NET project, rebuilding on changes",
            tools = { "dotnet" },
            run = function()
                run_dotnet({ "dotnet", "watch", "run", "--no-launch-profile" })
            end,
        })
    end

    if opts.publish then
        task("publish", {
            description = opts.publish_description or "Publish a .NET project in Release configuration",
            tools = { "dotnet" },
            run = function()
                run_dotnet({ "dotnet", "publish", "-c", "Release", "-o", "publish" })
            end,
        })
    end
end

---@class NotebookOptions
---@field items string[]

---Register Jupyter notebook execution, PDF export, and JupyterLab tasks via `uv`.
---@param opts NotebookOptions
function M.notebooks(opts)
    tools.use("uv")

    task("execute", {
        description = "Re-run one lab's notebook and save its outputs",
        args = { "num" },
        tools = { "uv" },
        run = function(args)
            if opts.items and not contains(opts.items, args.num) then
                error("unknown notebook lab '" .. args.num .. "' (expected: " .. table.concat(opts.items, ", ") .. ")")
            end

            sh({
                "uv",
                "run",
                "jupyter-nbconvert",
                "--to",
                "notebook",
                "--execute",
                "--inplace",
                "--ExecutePreprocessor.record_timing=False",
                "--NotebookExporter.preprocessors=nbconvert.preprocessors.CoalesceStreamsPreprocessor",
                "--CoalesceStreamsPreprocessor.enabled=True",
                "lab-" .. args.num .. "/lab.ipynb",
            })
        end,
    })

    task("notebook-pdf", {
        description = "Print one lab's notebook to PDF as Jupyter shows it",
        args = { "num" },
        tools = { "uv" },
        run = function(args)
            if opts.items and not contains(opts.items, args.num) then
                error("unknown notebook lab '" .. args.num .. "' (expected: " .. table.concat(opts.items, ", ") .. ")")
            end

            fs.mkdir("reports", { parents = true, exist_ok = true })
            sh({
                "uv",
                "run",
                "jupyter-nbconvert",
                "--to",
                "webpdf",
                "--allow-chromium-download",
                "--output-dir",
                "reports",
                "--output",
                "lab-" .. args.num .. "-notebook",
                "lab-" .. args.num .. "/lab.ipynb",
            })
        end,
    })

    task("notebook-pdf-all", {
        description = "Print every lab's notebook to PDF",
        tools = { "uv" },
        run = function()
            for _, num in ipairs(opts.items) do
                run("notebook-pdf", { num = num })
            end
        end,
    })

    task("lab", {
        description = "Launch a JupyterLab server for the labs",
        tools = { "uv" },
        run = "uv run jupyter-lab",
    })
end

return M
