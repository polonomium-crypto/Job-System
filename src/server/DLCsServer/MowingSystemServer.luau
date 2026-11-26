--This script activates once the player finishes the job
--The event from the client script will pass to this script telling what location to check.

--Services
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

--region parts
local Lawns = workspace.JobSystemInstances.LawnMowingFolder.Lawns

--Events
--local TerrainCheckerEvent = ReplicatedStorage.Events.LawnMowerEvents.TerrainCheckerEvent

-- Modules
local DataManager = require(ServerScriptService.Server.Modules.DataModule)

-- [General variables] ------------------------------------------------------------------------
local GrassCounter = 0
local GroundCounter = 0
local region: Region3
local MowingSystem = {}
-----------------------------------------------------------------------------------------------

local function resetTerrain(jobData:table)
	task.spawn(function()
		for _, folder: Folder in pairs(Lawns:GetChildren()) do-- Filling in every Area object with grass
			if jobData.jobId == folder.Name then--Finds the right job the player applied for and gets the appropriate region	
				for _, Area in pairs(folder:GetChildren()) do --Iterate through each object in the job folder and every "Area" object shall be checked
					workspace.Terrain:FillBlock(Area.CFrame, Area.Size, Enum.Material.Grass)
				end
			end
		end
	end)
end

local function onStart(plr: Player, jobData:table)
	local area = Lawns[jobData.jobId].Area
	workspace.Terrain:FillBlock(area.CFrame, area.Size, Enum.Material.Grass)

	return {"Cut grass"}
end

local function onComplete(plr:Player, jobData: table)
	local Payment = jobData.definition.pay

	--Finding folder of job in order to find the region of the lawn
	for _, folder: Folder in pairs(Lawns:GetChildren()) do
		if jobData.jobId == folder.Name then--Finds the right job the player applied for and gets the appropriate region
			for _, Area in pairs(folder:GetChildren()) do --Iterate through each object in the job folder and every "Area" object shall be checked
				--Create a function where it creates a proper region with area size and position
				region = Region3.new(Area.Position - Vector3.new(Area.Size.X/2, Area.Size.Y/2, Area.Size.Z/2), Area.Position + Vector3.new(Area.Size.X/2, Area.Size.Y/2, Area.Size.Z/2))

				if region then
					region = region:ExpandToGrid(4)
					local materials, occupancies = workspace.Terrain:ReadVoxels(region, 4)
					local size = materials.Size -- Same as occupancies.Size

					--Checks the Lawn area and sees the amount of grass cut.
					for x = 1, size.X, 1 do
						for y = 1, size.Y, 1 do
							for z = 1, size.Z, 1 do
								if materials[x][y][z] == Enum.Material.Grass then
									GrassCounter += 1
								elseif materials[x][y][z] == Enum.Material.Ground then
									GroundCounter += 1
								end
							end
						end
					end
					--Reseting Region
					region = nil
				else
					error("region was not created")
				end
			end
		end
	end

	--Finds the percentage of the grass being cut
	--print(GrassCounter, GroundCounter)
	local percentage = GroundCounter / (GrassCounter + GroundCounter)
	--[[
	print(GrassCounter, GroundCounter)
	print(percentage)
	print(math.ceil((percentage * 100) - 0.5), "%")
	]]
	
	--Reseting counters
	GrassCounter = 0
	GroundCounter = 0

	--Incrementing Value of money
	--DataManager.AddMoney(plr, Payment * percentage)

	--Reseting terrain after certain amount of time has passed
	task.wait(3)
	resetTerrain(jobData)

	-- NaN check for percentage
	if percentage ~= percentage then
		return false
	end

	--Sending the percentage * payment to the player
	return true, Payment * percentage
end

local function onCancel(jobData:table)
	--print("Lawn mowing job canceled.")
	--resetTerrain(jobData)
end

--Initializes the terrain for the first time, filling the area with grass.
local function InitializeTerrain()
	for _, v in pairs(Lawns:GetChildren()) do
		for _, Area in pairs(v:GetChildren()) do
			workspace.Terrain:FillBlock(Area.CFrame, Area.Size, Enum.Material.Grass)
		end
	end
end

InitializeTerrain()

--[[
TerrainCheckerEvent.OnServerInvoke = function(plr: Player, Selected:Frame)
	 return TerrainChecker(plr, Selected) rbxassetid://9676276904
end]]
MowingSystem = {
	{
		id 					= "ms01",
		name				= "Jimmy",
		pay                 = 75,
        title               = "Woof woof!",
        profilePicture      = "9676276904",
        location            = "Good boy street",
        description         = "Masters grass needs trimmming.",
        desiredTalent       = "Good boy who can cut grass.",
        paymentDescription  = "Will be paid after good work is done.",
        instanceFolder      = nil,
        onStart             = onStart,
        onProgress          = nil,
        onComplete          = onComplete,
        onCancel            = onCancel
	},
	
	{
		id                  = "ms02",
        name                = "Ragro",
        pay                 = 75,
        title               = "Grass need cutting",
        profilePicture      = "",
        location            = "John 6th ave",
        description         = "Thy grass needs a trim.",
        desiredTalent       = "",
        paymentDescription  = "",
        instanceFolder      = nil,
        onStart             = onStart,
        onProgress          = nil,
        onComplete          = onComplete,
        onCancel            = onCancel
	}
}

return MowingSystem