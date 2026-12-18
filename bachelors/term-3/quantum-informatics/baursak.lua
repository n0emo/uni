local tools = require("tools")

tools.use("uv")

task("sync", {
    description = "Install the Python environment",
    tools = { "uv" },
    cache = {
        inputs = { "pyproject.toml", "uv.lock" },
        outputs = { ".venv/pyvenv.cfg" },
    },
    run = "uv sync",
})

task("lab", {
    description = "Launch a JupyterLab server for the lab 1 notebooks",
    depends = { "sync" },
    tools = { "uv" },
    run = "uv run jupyter-lab",
})

task("run", {
    description = "Run lab 2 (qubits, gates and Deutsch's algorithm)",
    depends = { "sync" },
    tools = { "uv" },
    run = "uv run lab-2/src/lab.py",
})
