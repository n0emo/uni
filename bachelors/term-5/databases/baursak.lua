local recipes = require("recipes")
local tools = require("tools")

tools.use("java", "lein", "dotnet", "cargo", "docker")

task("build:practice-2", {
    description = "Compile the Clojure web application of practice 2",
    tools = { "java", "lein" },
    run = function()
        sh({ "lein", "compile" }, { cwd = "practice-2" })
    end,
})

task("build:practice-4", {
    description = "Build the data integrity demo of practice 4",
    tools = { "dotnet" },
    run = function()
        sh({ "dotnet", "build" }, { cwd = "practice-4" })
    end,
})

task("build:practice-6", {
    description = "Build the image storage service of practice 6",
    tools = { "cargo" },
    run = "cargo build --workspace",
})

task("build", {
    description = "Build every program of the course",
    depends = { "build:practice-2", "build:practice-4", "build:practice-6" },
})

task("run-practice-2", {
    description = "Run the Clojure web application of practice 2 (needs DATABASE_URL)",
    tools = { "java", "lein" },
    run = function()
        sh({ "lein", "ring", "server-headless" }, { cwd = "practice-2" })
    end,
})

task("run-practice-4", {
    description = "Run the data integrity demo of practice 4",
    tools = { "dotnet" },
    run = function()
        sh({ "dotnet", "run", "--no-launch-profile" }, { cwd = "practice-4" })
    end,
})

task("s3:up", {
    description = "Start the S3-compatible storage for practice 6",
    tools = { "docker" },
    run = function()
        sh({ "docker", "compose", "up", "-d" }, { cwd = "practice-6" })
    end,
})

task("s3:down", {
    description = "Stop the S3-compatible storage for practice 6",
    tools = { "docker" },
    run = function()
        sh({ "docker", "compose", "down" }, { cwd = "practice-6" })
    end,
})

task("run-practice-6", {
    description = "Run the image storage service of practice 6 at http://localhost:3000",
    tools = { "cargo" },
    run = "cargo run -p image-storage",
})

recipes.reports({
    items = {
        "lab-1",
        "lab-2",
        "practice-1",
        "practice-2",
        "practice-3",
        "practice-4",
        "practice-5",
        "practice-6",
        "practice-7",
    },
    report_description = "Compile one work's report to PDF",
    all_description = "Compile every report of the course",
})
