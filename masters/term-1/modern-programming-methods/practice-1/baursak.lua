local recipes = require("recipes")
local tools = require("tools")

tools.use("docker")

recipes.dotnet({
    serve = true,
    publish = true,
    serve_description = "Run the app on :8080, rebuilding on changes",
    env = {
        ASPNETCORE_ENVIRONMENT = "Development",
        ASPNETCORE_HTTP_PORTS = "8080",
    },
})

task("image", {
    description = "Build the container image from the Dockerfile",
    tools = { "docker" },
    run = "docker build -t url-shortener .",
})

task("db:up", {
    description = "Start PostgreSQL (:5432) and Adminer (:8081) for development",
    tools = { "docker" },
    run = "docker compose -f compose.development.yaml up -d --wait",
})

task("db:down", {
    description = "Stop the development database containers",
    tools = { "docker" },
    run = "docker compose -f compose.development.yaml down",
})
