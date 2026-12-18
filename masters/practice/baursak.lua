--- Run the arcade demo with live Lua reload.
task("demo", {
    args = { { name = "startup", default = "check" } },
    run = function(args)
        require("live").run(args.startup)
    end,
})

--- Compile the internship report.
task("report", function()
    fs.mkdir("reports", { exist_ok = true })
    sh({ "typst", "compile", "--root", ".", "report.typ", "reports/practice.pdf" })
end)

--- Check raylib, raymath, raygui and rlgl without opening a window.
task("check", function()
    dofile("baursak/check.lua")
end)
