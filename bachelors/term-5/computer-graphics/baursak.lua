local recipes = require("recipes")
local tools = require("tools")

tools.use("cargo", "rustup", "wasm32-unknown-unknown", "trunk", "stylance")

task("build", {
    description = "Build every lab and the course project natively",
    tools = { "cargo" },
    run = "cargo build --workspace --exclude web",
})

task("run", {
    description = "Run one lab natively",
    args = { "num" },
    tools = { "cargo" },
    run = function(args)
        sh({ "cargo", "run", "-p", "lab-" .. args.num })
    end,
})

task("run-course-project", {
    description = "Run the course project natively",
    tools = { "cargo" },
    run = "cargo run -p course-project",
})

task("web", {
    description = "Build the web application with every lab and the course project",
    tools = { "cargo", "rustup", "wasm32-unknown-unknown", "trunk", "stylance" },
    run = function()
        sh({ "trunk", "build", "--release" }, { cwd = "web" })
    end,
})

task("web-serve", {
    description = "Serve the web application locally",
    tools = { "cargo", "rustup", "wasm32-unknown-unknown", "trunk", "stylance" },
    run = function()
        sh({ "trunk", "serve" }, { cwd = "web" })
    end,
})

recipes.typst_doc("course-work", {
    description = "Compile the course project to PDF",
    input = "course-project/course-work.typ",
    output = "reports/course-work.pdf",
    inputs = {
        "course-project/**/*.typ",
        "course-project/bibliography.yaml",
        "course-project/assets/**",
        "course-project/src/**",
        "framework/src/**",
        "web/**",
    },
})

recipes.reports({
    prefix = "lab",
    items = { "1", "2", "3" },
    extra_depends = { "course-work" },
    report_description = "Compile one lab's report to PDF",
    all_description = "Compile every report of the course",
})
