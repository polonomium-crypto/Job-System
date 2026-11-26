--[[
	JobRegistry

	Scans a folder of job ModuleScripts and builds a lookup table of
	jobId -> jobModule. This is the ONLY script that needs to know the
	Jobs folder exists — everything else asks the registry.

	Expected shape for every job module (see Jobs/CutGrass.lua):

	return {
		{
			id 					= "unique_string_id",
			name                = "Display name for UI",
			pay                 = int or num to pay player,
			title               = "UI",
			profilePicture      = "roblox id for images",
			location            = "Information for player displayed as UI",
			description         = " UI",

			onStart = function(player, jobInstance) end,
			onProgress = function(player, jobInstance, data) end,
			onComplete = function(player, jobInstance) return true end, -- legitimacy check
			onCancel = function(player, jobInstance) end,
		},
		...
	}	
]]

-- [General Variables] -----------------------------------------------------------------
local JobRegistry = {}

local jobsById = {}
local loaded = false

local REQUIRED_FIELDS = { "id", "name", "pay", "title", "profilePicture", "location", "description" }
----------------------------------------------------------------------------------------

local function validateModule(moduleScript, job)
	if typeof(job) ~= "table" then
		warn(("[JobRegistry] '%s' did not return a table — skipping"):format(moduleScript.Name))
		return false
	end
	--[[
	for _, field in ipairs(REQUIRED_FIELDS) do
		if job[field] == nil then
			warn(("[JobRegistry] '%s' is missing required field '%s' — skipping"):format(job.id, field))
			return false
		end
	end]]
	return true
end

-- Call once at server startup with the Jobs folder.
function JobRegistry.Load(jobsFolder: Folder)
	if loaded then
		return jobsById
	end

	for _, child in ipairs(jobsFolder:GetChildren()) do
		if child:IsA("ModuleScript") then
			local success, jobModule = pcall(require, child)

			-- Checking if requiring module was successful or not
			if not success then
				warn(("[JobRegistry] Failed to load '%s': %s"):format(child.Name, tostring(jobModule)))
			end
			
			-- Each module has many tables of "Jobs" which needs to be varified and inserted.
			for _, job in jobModule do
				if validateModule(child, job) then
					if jobsById[job.id] then
						warn(("[JobRegistry] Duplicate job id '%s' in '%s' — overwriting"):format(job.id, child.Name))
					end
					jobsById[job.id] = job
					--print(("[JobRegistry] Loaded job '%s' (%s)"):format(job.id, child.Name))
				end
			end
		end
	end

	loaded = true
	--print("JobsByID: ", jobsById)
	return jobsById
end

-- Getting full data of job
function JobRegistry.Get(jobId: string)
	return jobsById[jobId]
end

-- Getting public data of job
function JobRegistry.GetPublic(id)
	local job = jobsById[id]
	local pData = {
			Id 					= job.id,
			Name 				= job.name,
			Pay 				= job.pay,
			Title 				= job.title,
			ProfilePicture 		= job.profilePicture,
			Company 			= job.company,
			Location 			= job.location,
			Description 		= job.description,
			DesiredTalent       = job.desiredTalent,
        	PaymentDescription  = job.paymentDescription,
		}
	return pData
end

-- Data-only view safe to send to clients — never send functions over the network.
function JobRegistry.GetPublicListing()
	local listing = {}
	for id, job in pairs(jobsById) do
		listing[id] = {
			Id 					= job.id,
			Name 				= job.name,
			Pay 				= job.pay,
			Title 				= job.title,
			ProfilePicture 		= job.profilePicture,
			Company 			= job.company,
			Location 			= job.location,
			Description 		= job.description,
			DesiredTalent       = job.desiredTalent,
        	PaymentDescription  = job.paymentDescription,
		}
	end
	return listing
end

return JobRegistry