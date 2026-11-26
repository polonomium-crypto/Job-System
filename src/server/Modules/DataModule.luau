-- [Services]
local DataStoreService = game:GetService("DataStoreService")

-- [General Variables] ------------------------------------------------------------------
local dataModule = {}

local playerDataStore = DataStoreService:GetDataStore("PlayerData")
-----------------------------------------------------------------------------------------

-- Getting player data
function dataModule.getPlayerData(player)
    local key = "User_" .. player.UserId
    local success, ret = pcall(function()
        return playerDataStore:GetAsync(key)
    end)

    if success then
        -- Load data or set default values if nil
        print("Data loaded for " .. player.Name)
        return ret or 0
    else
        warn("Failed to load data: " .. ret)
    end
end

-- Saving player data
function dataModule.savePlayerData(player, dataToSave)
    local key = "User_" .. player.UserId

    local success, ret = pcall(function()
        playerDataStore:UpdateAsync(key, function()
            return dataToSave
        end)
    end)

    if success then
        -- Load data or set default values if nil
        print("Data saved for " .. player.Name)
        return ret
    else
        warn("Failed to save data: " .. ret)
    end
end

-- Adding money to player data while also saving it to the server
function dataModule.addMoney(plr: Player, amount)
    local leaderstats = plr:FindFirstChild("leaderstats")
	if leaderstats then
		print("Paying player "..plr.Name.." "..tostring(amount))
		leaderstats.Balance.Value += amount

        -- Saving current balance to the server
        dataModule.savePlayerData(plr, leaderstats.Balance.Value)
	else
		warn("Could not find players leaderstat data.")
	end
end

-- Removing money from player while also saving it to the server
function dataModule.removeMoney()
    
end

game:BindToClose(function()
    task.wait(1)        -- Give time for player remove event to function (Saving data etc)
end)

return dataModule