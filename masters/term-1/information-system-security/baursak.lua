local recipes = require("recipes")
local tools = require("tools")

tools.use("docker", "typst")

local database = "pamyatny_kadr"

-- -I: sqlcmd disables QUOTED_IDENTIFIER by default
local function sqlcmd(...)
    local cmd = {
        "docker",
        "compose",
        "exec",
        "-T",
        "mssql",
        "/opt/mssql-tools18/bin/sqlcmd",
        "-S",
        "localhost",
        "-U",
        "sa",
        "-C",
        "-I",
        "-f",
        "65001",
        "-W",
        "-s",
        "|",
    }

    for i = 1, select("#", ...) do
        table.insert(cmd, select(i, ...))
    end

    return cmd
end

local function query(sql)
    local result = sh(sqlcmd("-b", "-h", "-1", "-Q", "set nocount on; " .. sql), { capture = true })
    local lines = {}

    for line in result.stdout:gmatch("[^\r\n]+") do
        if line ~= "" then
            table.insert(lines, line)
        end
    end

    return lines
end

local function migrations()
    local list = {}

    for entry in fs.list("migrations") do
        local version, name = entry.name:match("^(%d+)_(.+)%.sql$")

        if version then
            table.insert(list, { version = tonumber(version), name = name, file = entry.name })
        end
    end

    table.sort(list, function(a, b)
        return a.version < b.version
    end)

    return list
end

task("default", {
    quiet = true,
    run = "bk --list",
})

task("up", {
    description = "Start the MSSQL container and wait until healthy",
    tools = { "docker" },
    run = "docker compose up --detach --wait",
})

task("down", {
    description = "Stop the MSSQL container and remove its volume",
    tools = { "docker" },
    run = "docker compose down --volumes",
})

task("migrate", {
    description = "Apply pending SQL migrations up to an optional target version",
    args = { { name = "target", optional = true } },
    depends = { "up" },
    tools = { "docker" },
    run = function(args)
        local target = tonumber(args.target) or math.huge

        query([[
            if object_id('master.dbo.schema_migrations') is null
                create table master.dbo.schema_migrations(
                    version int primary key,
                    name nvarchar(200) not null,
                    applied_at datetime2(0) not null default sysdatetime())]])

        local applied = {}
        for _, version in ipairs(query("select version from master.dbo.schema_migrations")) do
            applied[tonumber(version)] = true
        end

        for _, m in ipairs(migrations()) do
            if m.version <= target and not applied[m.version] then
                print("==> " .. m.file)
                sh(sqlcmd("-b", "-i", "/work/migrations/" .. m.file))
                query(string.format(
                    "insert into master.dbo.schema_migrations(version, name) values(%d, N'%s')",
                    m.version,
                    m.name
                ))
            end
        end
    end,
})

task("reset", {
    description = "Recreate the database and run migrations up to an optional target version",
    args = { { name = "target", optional = true } },
    tools = { "docker" },
    run = function(args)
        run("down")
        run("migrate", args.target and { target = args.target } or {})
    end,
})

task("sql", {
    description = "Execute a SQL script file or inline query against the database",
    args = { "script", { name = "output", optional = true } },
    depends = { "up" },
    tools = { "docker" },
    run = function(args)
        local script = assert(args.script, "usage: bk sql <file.sql | query> [output]")
        local db = query(string.format("select coalesce(db_name(db_id('%s')), 'master')", database))[1]
        local cmd

        if fs.is_file(script) then
            cmd = sqlcmd("-d", db, "-i", "/work/" .. script:gsub("^%./", ""))
        else
            cmd = sqlcmd("-d", db, "-Q", script)
        end

        sh(cmd, args.output and { stdout = { file = args.output } } or nil)
    end,
})

recipes.reports({
    prefix = "lab",
    items = { "1", "2", "3", "4", "5" },
    report_description = "Compile one lab's report to PDF",
    all_description = "Compile every lab's report",
    out = function(num)
        return "reports/ОБИС_ЛР-" .. num .. "_ИСМ-610_А.Шефнер_Н.Е.Антипов_Д.А.Цуканова.pdf"
    end,
})
