--[[
	Remotes
	Location: ReplicatedStorage/Remotes.lua

	Central place both server and client require to get the same
	RemoteEvent/RemoteFunction instances. Avoids typos in remote names
	scattered across scripts, and creates them on first require so you
	don't have to hand-place them in Studio.
]]

-- [Services]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- [General Variables] -------------------------------------------------------------------------
local FOLDER_NAME = "Events"
local remotesFolder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
------------------------------------------------------------------------------------------------

if not remotesFolder then
	remotesFolder = Instance.new("Folder")
	remotesFolder.Name = FOLDER_NAME
	remotesFolder.Parent = ReplicatedStorage
end

local function getOrCreate(className, name)
	local existing = remotesFolder:FindFirstChild(name)
	if existing then
		return existing
	end
	local instance = Instance.new(className)
	instance.Name = name
	instance.Parent = remotesFolder
	return instance
end

return {
	-- Server -> Client: Sending over public data over to the client
	SendJobList = getOrCreate("RemoteEvent", "SendJobList"),

	-- Client -> Server: player wants to accept a job
	RequestTakeJob = getOrCreate("RemoteEvent", "RequestTakeJob"),

	-- Client -> Server: player reports progress on their active job
	ReportProgress = getOrCreate("RemoteEvent", "ReportProgress"),

	-- Client -> Server: player claims they finished the job
	RequestCompleteJob = getOrCreate("RemoteEvent", "RequestCompleteJob"),

	-- Server -> Client: authoritative update on job state
	JobStateChanged = getOrCreate("RemoteEvent", "JobStateChanged"),

	-- Client -> Server: player wants to quit the job
	CancelJob = getOrCreate("RemoteEvent", "CancelJob"),

	-- Server -> Client: Tell the player to update their progress
	UpdateProgress = getOrCreate("RemoteEvent", "UpdateProgress"),

	-- Server : Tells every DLC to initialize
	InitJobs = getOrCreate("BindableEvent", "InitJobs")
}