--[[
To dos:
1. Make sure there aren't any duplicate hirings
]]

-- [Services]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

-- [Folders]
local sharedFolder = ReplicatedStorage.Shared
local DLCFolder = script.Parent.DLCsServer
local moduleFolder = sharedFolder.Modules

-- [Modules]
local modules = script.Parent.Modules
local JobRegistry = require(modules:WaitForChild("JobRegistry"))
local Remotes = require(ReplicatedStorage.Shared.Modules:WaitForChild("Remotes"))
local DataModule = require(script.Parent.Modules.DataModule)

-- [General Variables] -----------------------------------------------------------------
local hSysServer = {}

local rDLCs = {}                -- Required DLCs
local plrData = {}              -- Player = {Lists job data}
local activeJobs = {}           -- player.UserId -> { jobId = string, module = table, instance = table }
local jobsById					-- (READ ONLY) Contains all the jobs and their information once it is loaded.
local jobKeys = {}    			-- (READ ONLY) All keys that refrence jobs.
----------------------------------------------------------------------------------------
-- [Changable Variables] -----------------------------------------------------------------
local MAX_AVAILABLE_JOBS = 5	-- Variable that represents max number of jobs given to each player at the beginning (Make sure the number of jobs is more then this variable)
----------------------------------------------------------------------------------------

-- Creates new job for player. (Will always create a new job that the player does not have. Unless MAX_AVAILABLE_JOBS is under total job count.)
local function createNewRandJob(plr)
	-- The Method used here may seem counter productive, but its the only thing that I can think of to avoid infinite loops.

	local randIndex
	local randJobId

	-- Making a copy of jobKeys to not meddle with the original.
	local jobCandidate = table.clone(jobKeys)

	-- Removing keys from job candidate
	for targetKey, _ in plrData[plr.UserId] do
		if jobCandidate[targetKey] then
			jobCandidate[targetKey] = nil
		end
	end

	-- Creating a temp table to handle picking random key
	local temp = {}
	for i, v in jobCandidate do
		table.insert(temp, v)
	end

	-- Picking a random key
	randIndex = math.random(1,#temp)
	randJobId = temp[randIndex]

	-- Insert data into player data
	plrData[plr.UserId][randJobId] = jobsById[randJobId]
	return JobRegistry.GetPublic(randJobId)
end

-- Initialize the jobs for players when they join
local function initJobs(plr: Player)

	-- Getting all the random jobs and putting them inside player data table
	local publicClientData = {}
	plrData[plr.UserId] = {}

	-- Warn that there would be duplicants if MAX_AVAILABLE_JOBS is more then
	if MAX_AVAILABLE_JOBS == #jobKeys then
		warn("MAX_AVAILABLE_JOBS exceeds the number of jobs available. Warning: there will be duplicants.")
	end

	-- Choosing Jobs without getting duplicants
	--[[
	local indexPool = {}				-- List of numbers that isnt used
	for i = 1, #jobKeys do
		table.insert(indexPool, i)
	end]]
	for _ = 1, MAX_AVAILABLE_JOBS do
		--[[
		local randNum = math.random(1,#indexPool)
		local randIndex = indexPool[randNum]	-- Getting random usable index
		table.remove(indexPool, randNum)		-- Removing indexes index. (I know its confusing but if u read the code it makes sense.)

		local key = jobKeys[randIndex]
		plrData[plrId][jobsById[key].id] = jobsById[key]
		table.insert(publicClientData, JobRegistry.GetPublic(key))
		]]
		table.insert(publicClientData, createNewRandJob(plr))
	end
	return publicClientData
end

local function initPlayerData(player)
	-- Must be named "leaderstats" in all lowercase
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player
	local balance = Instance.new("IntValue")
	balance.Name = "Balance"

	local data = DataModule.getPlayerData(player)

	balance.Value = data
	balance.Parent = leaderstats
end

-- Initializing
function hSysServer.init()
	-- Loading in all the job using job registry module
	jobsById = JobRegistry.Load(DLCFolder)
	table.freeze(jobsById)

	-- Getting all keys
	for key,_ in jobsById do
		--table.insert(jobKeys, key)
		jobKeys[key] = key
	end
	table.freeze(jobKeys)

	-- Init all DLCs
	Remotes.InitJobs:Fire()

	-- Inilize when player joins
	for _, plr:Player in Players:GetChildren() do
		initPlayerData(plr)
		local publicClientData = initJobs(plr)		-- Initializing jobs for plr and returning client side data to send over
		Remotes.SendJobList:FireClient(plr, publicClientData)
	end

	Players.PlayerAdded:Connect(function(plr)
		initPlayerData(plr)
		local publicClientData = initJobs(plr)		-- Initializing jobs for plr and returning client side data to send over
		Remotes.SendJobList:FireClient(plr, publicClientData)
	end)

	-- Handing player leaving
	Players.PlayerRemoving:Connect(function(player)
		local leaderstats = player:FindFirstChild("leaderstats")
		if leaderstats then
			local cashValue = leaderstats.Balance.Value
			DataModule.savePlayerData(player, cashValue)
		end
	end)
end

-- Client tells server that they want to take a job.
Remotes.RequestTakeJob.OnServerEvent:Connect(function(player, jobId)
	if activeJobs[player.UserId] then
		return -- already has a job; ignore (or fire a "busy" state back)
	end

	local jobModule = JobRegistry.Get(jobId)
	if not jobModule then
        warn("No such job module.")
		return -- unknown job id
	end

	-- activeJobs[player.UserId] = jobModule
	activeJobs[player.UserId] = {
		jobId = jobId,
		definition = jobModule,   -- shared, read-only
		instance = {},            -- per-player, mutable state lives here
	}

	local ret
	if jobModule.onStart then
		ret = jobModule.onStart(player, activeJobs[player.UserId])
	end

	Remotes.JobStateChanged:FireClient(player, { status = "started", data = ret })
end)

-- Client tells the server they want to quit their job
Remotes.CancelJob.OnServerEvent:Connect(function(player, jobId)

	local jobModule = JobRegistry.Get(jobId)
	if not jobModule then
        warn("No such job module.")
		return -- unknown job id
	end

	if jobModule.onStart then
		jobModule.onCancel(jobModule.instanceFolder)
	end

	if activeJobs[player.UserId] then
		activeJobs[player.UserId] = nil
	end

	Remotes.JobStateChanged:FireClient(player, { status = "canceled", jobId = jobId })
end)

-- Client telling server that progress was made. But server is doubtful so its going to check if its being honest.
Remotes.ReportProgress.OnServerEvent:Connect(function(player, data)
	local active = activeJobs[player.UserId]
	if not active then
        warn("Player doesn't have a active job.")
		return
	end

    -- Activate onProgress function if there is one.
	if active.module.onProgress then
		active.module.onProgress(player, active)
	end
end)

-- Client tells server that the job is done. But server is doubtful so its going to check.
Remotes.RequestCompleteJob.OnServerEvent:Connect(function(player)
	local active = activeJobs[player.UserId]
	if not active then
		return
	end

	local success, paymentAmount
	if active.definition.onComplete then
		success, paymentAmount = active.definition.onComplete(player, active)
	end

	if success then
		--payPlayer(player,active.pay)
		DataModule.addMoney(player, paymentAmount)

		local newJobPublic = createNewRandJob(player)			-- Creating a new job and putting them into plrData table

		-- Removing job data from player job data
		local completedJobName = activeJobs[player.UserId].jobId
		plrData[player.UserId][completedJobName] = nil

		activeJobs[player.UserId] = nil
		Remotes.JobStateChanged:FireClient(player, { status = "completed", job = newJobPublic })
	else
		-- legitimacy check failed — do NOT complete, tell the client why
		Remotes.JobStateChanged:FireClient(player, { status = "rejected", jobId = active.definition.jobId })
	end
end)

-- Player leaving event
Players.PlayerRemoving:Connect(function(player)
	activeJobs[player.UserId] = nil
end)

return hSysServer