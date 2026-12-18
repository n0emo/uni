local recipes = require("recipes")

recipes.dotnet()

task("test", {
    description = "Run the model tests (Expecto + FsCheck)",
    tools = { "dotnet" },
    run = "dotnet run --project tests",
})
