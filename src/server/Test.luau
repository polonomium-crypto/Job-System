local Players = game:GetService("Players")
local DataManager = require(script.Parent.Modules.DataManager)

local test = {}

function test.init()
    local plr
    Players.PlayerAdded:Connect(function(player)
        plr = player
    end)

    task.wait(3)
    --DataManager.AddMoney(plr, 10)
end

return test