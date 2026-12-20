local examples = require("game.scenes.examples")
local graph = require("game.scenes.graph")
local reload = require("game.scenes.reload")
local scene = require("game.scenes.stage")
local vm = require("game.scenes.vm")
local workspace = require("game.scenes.workspace")

-- Page numbers match the keyboard shortcuts. Steps start at zero.
-- Prepare panel textures before drawing the chapter into the main canvas.
return {
    { last = 4, draw = scene.intro },
    {
        title = "Рабочее пространство",
        last = 2,
        prepare = workspace.prepare,
        draw = workspace.draw,
    },
    { title = "Граф задач", last = 3, prepare = graph.prepare, draw = graph.draw },
    { title = "Работа с ВМ Lua", last = 2, prepare = vm.prepare, draw = vm.draw },
    { title = "Горячая перезагрузка", last = 1, draw = reload.draw },
    { title = "Проекты", last = examples.last, prepare = examples.prepare, draw = examples.draw },
    { last = 0, draw = scene.intro },
}
