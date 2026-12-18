local recipes = require("recipes")
local tools = require("tools")

tools.use("go")

local code_labs = { "2-1", "2-2", "2-3", "2-4" }

recipes.reports({
    prefix = "lab",
    items = { "1-1", "1-2", "2-1", "2-2", "2-3", "2-4" },
    report_description = "Compile one lab's report to PDF",
    all_description = "Compile every lab's report",
})

task("build-lab", {
    description = "Build one lab's programs",
    args = { "num" },
    tools = { "go" },
    run = function(args)
        local out_dir = tostring(fs.cwd() / "build" / ("lab-" .. args.num)) .. "/"

        fs.mkdir(out_dir, { parents = true, exist_ok = true })
        sh({ "go", "build", "-o", out_dir, "./..." }, { cwd = "lab-" .. args.num .. "/src" })
    end,
})

task("build", {
    description = "Build every lab that has code",
    tools = { "go" },
    run = function()
        for _, num in ipairs(code_labs) do
            run("build-lab", { num = num })
        end
    end,
})

task("run", {
    description = "Run a single-program lab (2-1 or 2-2)",
    args = recipes.extra_arg_specs({ "num" }),
    tools = { "go" },
    run = function(args)
        local extra = recipes.collect_extra_args(args)

        sh({ "go", "run", ".", table.unpack(extra) }, { cwd = "lab-" .. args.num .. "/src" })
    end,
})

task("chat-server", {
    description = "Run the ciphered chat server (lab 2-3 or 2-4)",
    args = { "num", { name = "host", default = "127.0.0.1:8080" } },
    tools = { "go" },
    run = function(args)
        sh({ "go", "run", "./server", args.host }, { cwd = "lab-" .. args.num .. "/src" })
    end,
})

task("chat-client", {
    description = "Run the ciphered chat client (lab 2-3 or 2-4)",
    args = { "num", { name = "host", default = "127.0.0.1:8080" } },
    tools = { "go" },
    run = function(args)
        sh({ "go", "run", "./client", args.host }, { cwd = "lab-" .. args.num .. "/src" })
    end,
})

task("stats-2-2", {
    description = "Reproduce the cipher statistics measured in lab 2-2",
    args = { { name = "key", default = "h3SDn2lkeEbm29nnFe" } },
    tools = { "go" },
    run = function(args)
        local short = "He мысля гордый свет забавить"
        local double = short .. ", Вниманье дружбы возлюбя"
        local quad = double .. ", Хотел бы я тебе представить Залог достойнее тебя"
        local algorithms = { "rc2", "rc4", "rc5", "des", "tdes", "aes" }
        local src = "lab-2-2/src"

        for _, text in ipairs({ short, double, quad }) do
            print("Using: " .. text)

            for _, alg in ipairs(algorithms) do
                print("  Alg: " .. alg)
                sh(
                    { "go", "run", ".", "stats", "--alg", alg, "--key", args.key, "--print-encrypted", "true" },
                    { cwd = src, input = text .. "\n" }
                )
                print()
            end
        end

        print("Using: data/eugene-onegin.txt")

        for _, alg in ipairs(algorithms) do
            print("  Alg: " .. alg)
            sh(
                { "go", "run", ".", "stats", "--alg", alg, "--key", args.key, "--print-encrypted", "false" },
                { cwd = src, stdin = { file = "../data/eugene-onegin.txt" } }
            )
            print()
        end
    end,
})
