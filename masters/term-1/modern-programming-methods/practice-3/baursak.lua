local recipes = require("recipes")

recipes.dotnet({
    forward_args = true,
    run_description = "Analyze a text (argument, -- -f <file> or - for stdin); without arguments, the sample set",
})
