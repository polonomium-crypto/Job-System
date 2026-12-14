--!strict

-- [Services]
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterGui = game:GetService("StarterGui")

-- [Packages]
local ServerPackages = ServerScriptService.ServerPackages
local ProfileStore = require(ServerPackages.ProfileStore)

-- [Modules]
local Modules = script.Parent
local ProfileTemplate = require(Modules.Profile_Template)

-- [General Variables] ------------------------------------------------------------------
local DataManager = {}

local playerDataStore = DataStoreService:GetDataStore("PlayerData")
-----------------------------------------------------------------------------------------

local PlayerStore = ProfileStore.New("player_data", ProfileTemplate) -- Creating the store
local Profiles: {[Player]: typeof(PlayerStore:StartSessionAsync())} = {} -- Cache for player data. To avoid calling datastore frequently.

export type Profile = typeof(PlayerStore:StartSessionAsync())

local function initLeaderstats(plr:Player)
    -- Must be named "leaderstats" in all lowercase
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = plr

	local balance = Instance.new("IntValue")
	balance.Name = "Balance"

	local Profile = DataManager.GetProfile(plr) -- Getting data from datastore.

	balance.Value = Profile.Data.money
	balance.Parent = leaderstats

    StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, true) -- Making sure the playerlist is visible
end

local function updateLeaderstats(plr:Player)
    local leaderstats = plr.leaderstats
    local balance:IntValue = leaderstats.Balance
    local Profile = DataManager.GetProfile(plr)

    -- Updating balance
    balance.Value = Profile.Data.money
end

local function onPlayerAdded(plr:Player)
    local profile = PlayerStore:StartSessionAsync("Player_"..plr.UserId, { -- Retrieving player data
        Cancel = function()
            return plr.Parent ~= Players
        end
    })

    if profile == nil then -- When could not retrieve the data. When the Roblox server is shutting down.
        plr:Kick("Unable to retrieve data. Please rejoin. :P")
        return
    end

    profile:Reconcile() -- Adding missing template fields.

    -- Handling session end
    profile.OnSessionEnd:Connect(function()
        Profiles[plr] = nil
        if plr.Parent == Players then
            plr:Kick("Your data session has ended. Please rejoin.")
        end
    end)

    -- Gaurding against race conditions where player left during :StartSessionAsync()
    if plr.Parent == Players then -- Player loaded in properly
        Profiles[plr] = profile
        initLeaderstats(plr)
        print("Data loaded for: "..plr.Name)
        print(profile)
    else -- Player did not load in
        profile:EndSession() -- This function also handles saving players data to datastore.
    end
end

-- Calling onPlayerAdded function like this to avoid it from not being called. Aka player being added before the script is loaded in.
for _, plr:Player in Players:GetChildren() do
    task.spawn(onPlayerAdded, plr)
end

Players.PlayerAdded:Connect(onPlayerAdded) -- Calling player added function to player added event

Players.PlayerRemoving:Connect(function(plr: Player) -- function for when player is leaving.
    local profile = Profiles[plr]
    if profile then
        profile:EndSession()
    end
end)

-- Getting profile
function DataManager.GetProfile(plr:Player):Profile?
    return Profiles[plr]
end

-- Giving money to player with specified amount.
function DataManager.AddMoney(plr:Player, amount:IntValue):boolean
    local profile = Profiles[plr]
    if not profile or amount <= 0 then
        return false
    end

    profile.Data.money += amount
    updateLeaderstats(plr)
    return true
end

-- Deducting money from player with specified amount
function DataManager.DeductMoney(plr:Player, amount:IntValue):boolean
    local profile = Profiles[plr]
    if not profile or amount <= 0 then
        return false
    end

    profile.Data.money -= amount
    updateLeaderstats(plr)
    return true
end


-- Getting player data
-- function DataManager.getPlayerData(player)
--     local key = "User_" .. player.UserId
--     local success, ret = pcall(function()
--         return playerDataStore:GetAsync(key)
--     end)

--     if success then
--         -- Load data or set default values if nil
--         print("Data loaded for " .. player.Name)
--         return ret or 0
--     else
--         warn("Failed to load data: " .. ret)
--     end
-- end

-- Saving player data
-- function DataManager.savePlayerData(player, dataToSave)
--     local key = "User_" .. player.UserId

--     local success, ret = pcall(function()
--         playerDataStore:UpdateAsync(key, function()
--             return dataToSave
--         end)
--     end)

--     if success then
--         -- Load data or set default values if nil
--         print("Data saved for " .. player.Name)
--         return ret
--     else
--         warn("Failed to save data: " .. ret)
--     end
-- end

-- Adding money to player data while also saving it to the server
-- function DataManager.addMoney(plr: Player, amount)
--     local leaderstats = plr:FindFirstChild("leaderstats")
-- 	if leaderstats then
-- 		print("Paying player "..plr.Name.." "..tostring(amount))
-- 		leaderstats.Balance.Value += amount

--         -- Saving current balance to the server
--         DataManager.savePlayerData(plr, leaderstats.Balance.Value)
-- 	else
-- 		warn("Could not find players leaderstat data.")
-- 	end
-- end

return DataManager