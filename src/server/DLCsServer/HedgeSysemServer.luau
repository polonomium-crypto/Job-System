-- [Services]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

-- [Modules]
local Modules = ReplicatedStorage.Shared.Modules
local Remotes = require(Modules.Remotes)

-- [General Variables] --------------------------------------------------------------
local hedgeSystem = {}

local hedgeFolder = Workspace.JobSystemInstances.HedgeInstances
local ppList = {}

local playerJob = {}        -- List of currently active job for each player
-------------------------------------------------------------------------------------
-- [Changable Variables]-------------------------------------------------------------
-- Proximity Prompt Settings
local HOLD_DURATION = 5
local MAX_ACTIVATION_DISTANCE = 9

-- Limits
local MAX_DIST_FROM_HEDGE = 13              -- This value should be larger then MAX_ACTIVATION_DISTANCE.
-------------------------------------------------------------------------------------

local function init()
    print("FIRED")
    for _, v in hedgeFolder:GetChildren() do
        local mainHedge = v.Hedge:FindFirstChild("Main hedge")
        if mainHedge and  mainHedge.ProximityPrompt then
            local pp:ProximityPrompt = mainHedge.ProximityPrompt

            -- Initializing pp
            pp.HoldDuration = HOLD_DURATION
            pp.MaxActivationDistance = MAX_ACTIVATION_DISTANCE

            ppList[v.Name] = pp
        else
            warn("Could not find 'Main hedge'. Please insert 'Main hedge' into model Hedge.")
        end
    end
end
Remotes.InitJobs.Event:Connect(init)

-- Checks necessary things before starting the function
local function check(plr, hedge)
    -- Check if the hedge is already cut. (To avoid issues when 2 or more people interacted with the proximity prompt at the same time).
    local leavesFolder = hedge["Extra leaves"]
    if leavesFolder:FindFirstChild("Leaves").Transparency == 1 then -- Checking one leaves part would probably be enough.
        return false
    end

    local character = plr.Character or plr.CharacterAdded:Wait()
    local HRP = character:WaitForChild("HumanoidRootPart")

    -- Check if player has right tool and has it equipped.
    local Trimmer = character:FindFirstChildWhichIsA("Tool")
    if not Trimmer or Trimmer.Name ~= "Trimmer" then
        -- Warn player that they don't have a tool or have the right tool
        print("Player does not have the right tools to finished the job!")
        return false
    end

    -- If the above check pass, check if player is near the hedge
    local dist = (HRP.CFrame.Position - hedge.PrimaryPart.CFrame.Position).Magnitude
    if dist > MAX_DIST_FROM_HEDGE then
        warn("Player is too far away to cut the hedge.")
        return false
    end

    return true
end

-- Check if the player really did complete the task, and pay them if they did.
local function onComplete(plr:Player, jobData: table)
    local instanceFolder = jobData.definition.instanceFolder

    -- Check the number of hedges that are cut
    local hedgeCount = 0
    for _, hedge:Model in instanceFolder:GetChildren() do
        if hedge:GetAttribute("Cut") then
            hedgeCount += 1
        end
    end
    local totalNumOfHedges = #instanceFolder:GetChildren()

    -- Removing the current job name data
    if playerJob[plr.UserId] then
        playerJob[plr.UserId] = nil
    end

    -- Checking if all the hedges are cut
    if totalNumOfHedges == hedgeCount then
        return true, jobData.definition.pay
    else
        return false
    end
end

local function onProgress(plr:Player, hedge:Model)  -- Compared to other DLCs this function's argument is special. Others use jobData instead of the model.
    -- Check if the hedge exists
    if not hedge then
        warn("Could not find the hedge the player interacted with.")
        return
    end

    local character = plr.Character or plr.CharacterAdded:Wait()
    local leavesFolder = hedge["Extra leaves"]

    -- If all the checks pass, cut the hedge. (Make the leaves invisble)
    for _, leaves:BasePart in leavesFolder:GetChildren()do
        if leaves.Transparency == 0 then
            leaves.Transparency = 1
        end
    end

    -- Hedge cut atttribute
    hedge:SetAttribute("Cut", true)

    if hedge.Parent.Name == playerJob[plr.UserId] then  -- Checking if the hedge is the one they are supposed to cut
        -- Count the number of un-cut hedge in target hedge
        local counter = 0
        for _, v:Model in hedge.Parent:GetChildren() do
            if not v:GetAttribute("Cut") then
                counter += 1
            end
        end

        -- Tell the player to update there side bar progress
        Remotes.UpdateProgress:FireClient(plr, counter)
    end
end

local function onStart(plr:Player, jobData: table)
    local jobName = jobData.jobId

    playerJob[plr.UserId] = jobName        -- Saving name for later use in onProgress function

    -- Retrieving the right collection of hedges
    local targetHedges = hedgeFolder[jobName]
    if not targetHedges then return end

    -- Initializing specific hedge
    local count = 0
    for _, hedge in targetHedges:GetChildren() do
        count += 1

        -- Resetting hedges (Replenish leaves, aka make them visible)
        for _, leaves in hedge["Extra leaves"]:GetChildren() do
            leaves.Transparency = 0
        end

        -- Setting attribute of hedge
        hedge:SetAttribute("Cut", false)

        -- Giving hedges function. (Enabling Proximity prompts and giving them functions)
        if hedge:FindFirstChild("Main hedge") then
            local pp:ProximityPrompt = hedge["Main hedge"].ProximityPrompt
            pp.Enabled = true

            -- PP usage started event. (Emit leaves particle while cutting and play cutting sounds)
            local leavesEmitter:ParticleEmitter = hedge["Main hedge"].LeavesEmitter
            local SFX:Sound = hedge["Main hedge"].ShearingSound

            pp.PromptButtonHoldBegan:Connect(function(playerWhoTriggered)
                if check(playerWhoTriggered, hedge) then
                    leavesEmitter.Enabled = true

                    SFX:Play()
                end
            end)

            -- PP usage ended event. (Stop leaves particle while cutting and play cutting sounds)
            pp.PromptButtonHoldEnded:Connect(function(playerWhoTriggered)
                if check(playerWhoTriggered, hedge) then
                    leavesEmitter.Enabled = false

                    if SFX.Playing then
                        SFX:Stop()
                    end
                end
            end)

            -- PP triggered event
            pp.Triggered:Connect(function(playerWhoTriggered)
                if check(playerWhoTriggered, hedge) then
                    onProgress(playerWhoTriggered, hedge)
                    leavesEmitter.Enabled = false
                    pp.Enabled = false

                    if SFX.Playing then
                        SFX:Pause()
                    end
                end
            end)
        end
    end

    return {"Hedges", count}
end

local function onCancel(instanceFolder)
    print("HedgeSystem on cancel function.")
end

hedgeSystem = {
    {
        id                  = "hs01",
        name                = "Bob",
        pay                 = 50,
        title               = "Need lawn mowed.",
        profilePicture      = "8508980527",
        location            = "Biblo 5th ave",
        description         = "This is job for cutting hedges.",
        desiredTalent       = nil,
        paymentDescription  = nil,
        instanceFolder      = hedgeFolder.hs01,
        onStart             = onStart,
        onProgress          = onProgress,
        onComplete          = onComplete,
        onCancel            = onCancel
    },
    {
        id                  = "hs02",
        name                = "Jimmy",
        pay                 = 75,
        title               = "WEHHH",
        profilePicture      = "",
        location            = "John 6th ave",
        description         = "Yo, got a hedge need cuttin.",
        desiredTalent       = nil,
        paymentDescription  = nil,
        instanceFolder      = hedgeFolder.hs02,
        onStart             = onStart,
        onProgress          = onProgress,
        onComplete          = onComplete,
        onCancel            = onCancel
    },
    {
        id                  = "hs03",
        name                = "Biblo",
        pay                 = 75,
        title               = "Need some hedges cut",
        profilePicture      = "",
        location            = "Jiglo ave",
        description         = "Just some normal things need cutting.",
        desiredTalent       = "If you can cut some hedges, you are hired.",
        paymentDescription  = "Not much needed done so u won't be payed that much.",
        instanceFolder      = hedgeFolder.hs03,
        onStart             = onStart,
        onProgress          = onProgress,
        onComplete          = onComplete,
        onCancel            = onCancel
    },
    {
        id                  = "hs04",
        name                = "DIABLO",
        pay                 = 1,
        title               = "Charity ;)",
        profilePicture      = "",
        location            = "Hell",
        description         = "Hedges cut.",
        desiredTalent       = "Cut",
        paymentDescription  = "Charity.",
        instanceFolder      = hedgeFolder.hs04,
        onStart             = onStart,
        onProgress          = onProgress,
        onComplete          = onComplete,
        onCancel            = onCancel
    },
    {
        id                  = "hs05",
        name                = "Junglo",
        pay                 = 100,
        title               = "Hedges need cutting",
        profilePicture      = "",
        location            = "Jane Doe ave",
        description         = "Just some normal things need cutting.",
        desiredTalent       = "If you can cut some hedges, you are hired.",
        paymentDescription  = "Not much needed done so u won't be payed that much.",
        instanceFolder      = hedgeFolder.hs05,
        onStart             = onStart,
        onProgress          = onProgress,
        onComplete          = onComplete,
        onCancel            = onCancel
    },
    {
        id                  = "hs06",
        name                = "Jinglo",
        pay                 = 20,
        title               = "Hedges need cutting",
        profilePicture      = "",
        location            = "Johnathan ave",
        description         = "Just some normal things need cutting.",
        desiredTalent       = "If you can cut some hedges, you are hired.",
        paymentDescription  = "Not much needed done so u won't be payed that much.",
        instanceFolder      = hedgeFolder.hs06,
        onStart             = onStart,
        onProgress          = onProgress,
        onComplete          = onComplete,
        onCancel            = onCancel
    }
}

return hedgeSystem