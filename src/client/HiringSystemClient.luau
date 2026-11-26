-- [Services]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

-- [Folders]
local ModulesFolder = ReplicatedStorage.Shared.Modules

-- [Modules]
local Remotes = require(ModulesFolder.Remotes)
local UIEffectsModule = require(ModulesFolder.UIEffectsModule)

-- [General Variables] -----------------------------------------------------------------
local hSysClient = {}
hSysClient.__index = hSysClient

-- Player GUI
local plrGUI = Players.LocalPlayer.PlayerGui
local jobTablet = plrGUI:WaitForChild("JobTablet")
local folderUI = jobTablet.FolderUI
local tablet = jobTablet.Tablet
local detail = tablet.Detail
local detailScroll = detail.DetailScroll
local titleArea = detail.TitleArea
local tabletButton = tablet.Button
local completeButton = tablet.CompleteButton
local cancelButton = tablet.CancelButton
local sideBar = jobTablet.SideBar
local sideBarButton = sideBar.Button
local sideBarMain = sideBar.Main
local jobButton = jobTablet.JobButton
local paycheck = jobTablet.Paycheck
local message = tablet.Message

local jobList = {}

local inJob = false
local currentlySelectedJobId = nil
local currentJobId = nil

local gaurdVar = true								-- Makes sure the client can't send multiple requests at once to the server.
local flipFlop = false

-- Folders
local soundsFolder = jobTablet.Sounds

-- TweenInfo
local tweenInfoStartAnim = TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local tweenInfoCompletion = TweenInfo.new(0.3, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)
local tweenInfoButtonHover = TweenInfo.new(0.3, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
local tweenInfoTransition = TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local tweenInfoSideBar = TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local tweenInfoTransClose = TweenInfo.new(0.5, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
local tweenInfoJButton = TweenInfo.new(0.2, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
local tweenInfoFileHover = TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local tweenInfoPaycheck = TweenInfo.new(0.8, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)

local tabletHovering = true
local sideBarHovering = true
----------------------------------------------------------------------------------------
-- [Changable Variables] ---------------------------------------------------------------
local START_ANIM_DELAY = 0.05
----------------------------------------------------------------------------------------

-- Displays info in the detail section
local function detailDisplay(data)
	-- Putting in title area text
	titleArea.Title.Text = data.Title
	titleArea.PaymentAmount.Text = tostring(data.Pay)
	titleArea.Location.Text = data.Location
	titleArea.CompanyName.Text = data.Company or "Private Employer"

	-- Putting in detail scroll text
	detailScroll.FurtherDetail.Description.Text = data.Description
	detailScroll["Desired Talent"].DesiredTalentDescription.Text = data.DesiredTalent or "Someone who gets the job done."
	detailScroll["Payment Section"]["Payment Description"].Text = data.PaymentDescription or "Will pay once the job is done."
end

local function initJobBoardUI(cJobData)
	jobTablet.Enabled = true

	-- Setting up button function
	tabletButton.Activated:Connect(hSysClient.tabletButtonFunc)
	--escButton.Activated:Connect(hSysClient.escButtonFunc)

	-- Creates new job object with UI
	for i, data in cJobData do
		local job = hSysClient.newJob(data)
		jobList[job.Id] = job
	end
end

local function tabletButtonEffect(remove: boolean, ui)
	if remove then
		ui.UIStroke.Color = Color3.fromRGB(190, 189, 191)
		ui.UIStroke.Thickness = 1
	else
		ui.UIStroke.Color = Color3.fromRGB(36, 128, 255)
		ui.UIStroke.Thickness = 2
	end
end

local function completeCancelButtonManager(on)
	completeButton.Visible = on
	cancelButton.Visible = on
end

local function updateApplyButton(clr, text, act)
	titleArea.ApplyButton.BackgroundColor3 = clr
	titleArea.ApplyButton.Text = text
	titleArea.ApplyButton.Active = act
end

local function applyButtonState(jobState)
	if inJob then
		updateApplyButton(Color3.fromRGB(255, 225, 0), "Currently in Job", false)
		return
	elseif jobState then
		updateApplyButton(Color3.fromRGB(255, 0, 0), "Done", false)
	else
		updateApplyButton(Color3.fromRGB(12, 117, 255), "Apply for Job", true)
	end
end

-- Creates a new job object
function hSysClient.newJob(data:table)
	local NewJob = {}
	setmetatable(NewJob, hSysClient)

	NewJob.data = data
	NewJob.done = false
	NewJob.Id = data.Id

	NewJob:newUI(data)

	return NewJob
end

-- Creates a new job UI
function hSysClient:newUI(data)
	self.UI = jobTablet.Templates.Template:Clone()
    self.UI.Name = data.Id
	self.UI.Parent = tablet.JobList

	--Setting up the title area
	self.UI.TitlesArea.JobTitle.Text = data.Title
	self.UI.TitlesArea.ProfilePicNPC.Image = "rbxassetid://"..data.ProfilePicture

	--Location
	self.UI.Location.Location.Text = data.Location

	--Info (If more info is needed, just duplicate "Payment" and change name if neeeded)
	self.UI.Info.Payment.Amount.Text = tostring(data.Pay)

	--Making sure the text size for the payment amount is the same as the payment text
	self.UI.Info.Payment.Amount.TextSize = self.UI.Info.Payment.PaymentText.TextSize

	--Description
	self.UI.Descrption.Description.Text = data.Description

	-- Highliting when hover overing the buttons
	self.UI.MouseEnter:Connect(function()
		self.UI.BackgroundColor3 = Color3.fromRGB(230, 230, 230)
		soundsFolder.ButtonHover:Play()
	end)
	self.UI.MouseLeave:Connect(function()
		self.UI.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	end)

	-- Job button press function
	local jbutton: TextButton = self.UI:FindFirstChild("Button")
	jbutton.Activated:Connect(function()
		detail.Visible = true
		soundsFolder.ButtonBlip:Play()
		UIEffectsModule.ChangeTransparency(detail, 1)
		detailDisplay(data)				-- Inputs the info needed in the detail section
		--jobList[currentlySelectedIndex] = self
		UIEffectsModule.FadeEverything(detail, 0.5, 0)

		applyButtonState(self.done)		-- Changes the look of the apply button depending on its state.

		-- Changing the look depending on if the job is done or not for the completion stamp
		if self.done then
			detail.Completed.Visible = true
		else
			detail.Completed.Visible = false
		end

		-- Giving animation when clicked. Expand and contract.
		if currentlySelectedJobId then	-- Contract animation
			TweenService:Create(jobList[currentlySelectedJobId].UI, tweenInfoJButton, {Size = UDim2.fromScale(0.9,0.3)}):Play()
		end

		TweenService:Create(self.UI, tweenInfoJButton, {Size = UDim2.fromScale(0.95,0.3)}):Play() -- Expanding animation
		
		currentlySelectedJobId = data.Id
	end)
end

-- Side bar start function. (Starts when player picks a job)
local function sideBarStart(data)
	local text = data[1]

	-- Duplicate template and insert it into list
	local template = sideBarMain.Templates.Template:Clone()
	template.Name = "Task"
	template.Parent = sideBarMain.List
	template.Text.Text = text
	template.Visible = true

	-- Inputing data into the template to display progress
	if data[2] then
		local num = data[2]
		template.Counter.Text = "["..num.."]"
	else
		template.Counter.Text = ""
	end
end

-- Side button function
sideBarButton.Activated:Connect(function()
	flipFlop = not flipFlop

	local sideBarGoalStart = {Position = UDim2.fromScale(0.685, 0.47)}
	local sideBarGoalEnd = {Position = UDim2.fromScale(0.685, 0.82)}
	if flipFlop then
		sideBarHovering = false
		TweenService:Create(sideBar, tweenInfoSideBar, sideBarGoalStart):Play()
	else
		sideBarHovering = true
		TweenService:Create(sideBar, tweenInfoTransClose, sideBarGoalEnd):Play()
	end
end)

-- Function for apply button
titleArea.ApplyButton.Activated:Connect(function()
	if gaurdVar then
		gaurdVar = false
		soundsFolder.ButtonBlip:Play()
		Remotes.RequestTakeJob:FireServer(currentlySelectedJobId)
	end
end)

-- Apply button reaction
titleArea.ApplyButton.MouseEnter:Connect(function()
	local applyButtonGoal = {Size = UDim2.fromScale(0.95,0.3)}
	TweenService:Create(titleArea.ApplyButton, tweenInfoButtonHover, applyButtonGoal):Play()
	soundsFolder.ButtonHover:Play()
	UIEffectsModule.slightRotFX(titleArea.ApplyButton, 5, 0.05)
end)

-- Apply button reaction
titleArea.ApplyButton.MouseLeave:Connect(function()
	local applyButtonGoal = {Size = UDim2.fromScale(1,0.3)}
	TweenService:Create(titleArea.ApplyButton, tweenInfoButtonHover, applyButtonGoal):Play()
end)

-- Function for complete button
completeButton.Activated:Connect(function()
	if gaurdVar then
		gaurdVar = false
		soundsFolder.ButtonBlip:Play()
		Remotes.RequestCompleteJob:FireServer()
		message.Visible = true
	end
end)

-- Complete button reaction
completeButton.MouseEnter:Connect(function()
	local completeButtonGoal = {Size = UDim2.fromScale(0.21,0.094)}
	soundsFolder.ButtonHover:Play()
	TweenService:Create(completeButton, tweenInfoButtonHover, completeButtonGoal):Play()
	UIEffectsModule.slightRotFX(completeButton, 5, 0.05)
end)

-- Complete button reaction
completeButton.MouseLeave:Connect(function()
	local completeButtonGoal = {Size = UDim2.fromScale(0.224,0.094)}
	TweenService:Create(completeButton, tweenInfoButtonHover, completeButtonGoal):Play()
end)

-- Cancel event call
cancelButton.Activated:Connect(function()
	if gaurdVar then
		gaurdVar = false
		soundsFolder.ButtonBlip:Play()
		Remotes.CancelJob:FireServer(currentlySelectedJobId)
	end
end)

-- Cancel button reaction
cancelButton.MouseEnter:Connect(function()
	local completeButtonGoal = {Size = UDim2.fromScale(0.21,0.094)}
	soundsFolder.ButtonHover:Play()
	TweenService:Create(cancelButton, tweenInfoButtonHover, completeButtonGoal):Play()
	UIEffectsModule.slightRotFX(cancelButton, 5, 0.05)
end)

-- Cancel button reaction
cancelButton.MouseLeave:Connect(function()
	local completeButtonGoal = {Size = UDim2.fromScale(0.224,0.094)}
	TweenService:Create(cancelButton, tweenInfoButtonHover, completeButtonGoal):Play()
end)

-- Accepting public data from the server once the server is finished with initializing.
Remotes.SendJobList.OnClientEvent:Connect(initJobBoardUI)

-- Update progress on side bar.
Remotes.UpdateProgress.OnClientEvent:Connect(function(count)
	local task = sideBarMain.List.Task
	task.Counter.Text = "["..tostring(count).."]"
end)

-- Recieves state from server and changes state
Remotes.JobStateChanged.OnClientEvent:Connect(function(state)
	gaurdVar = true
	if state.status == "started" then
		inJob = true
		applyButtonState()
		completeCancelButtonManager(true)
		sideBarStart(state.data)

		-- Managing currently selected
		--currentJobUI = currentlySelectedUI

		currentJobId = currentlySelectedJobId
		tabletButtonEffect(false, jobList[currentJobId].UI)
	elseif state.status == "completed" then
		jobList[currentJobId].done = true
		inJob = false
		applyButtonState(jobList[currentlySelectedJobId].done)
		completeCancelButtonManager(false)

		-- Add confetti sound effect and effct(Maybe)
		soundsFolder.Completion:Play()

		-- Remove text from side bar
		for _, v:Frame in sideBarMain.List:GetChildren() do
			if v.Name == "Task" then
				v:Destroy()
			end
		end

		-- Removing pending layer
		message.Visible = false

		-- Display paycheck
		task.spawn(function()
			-- Inputting pay
			paycheck.Pay.Text = "$" .. jobList[currentJobId].data.Pay

			-- Sound effect
			soundsFolder.Receipt:Play()

			-- Animation for paycheck
			TweenService:Create(paycheck, tweenInfoPaycheck, {Position = UDim2.fromScale(1,0.95)}):Play()
			task.wait(1.5)
			TweenService:Create(paycheck, tweenInfoPaycheck, {Position = UDim2.fromScale(1,0.85)}):Play()
			task.wait(1)
			TweenService:Create(paycheck, tweenInfoPaycheck, {Position = UDim2.fromScale(1,0.8)}):Play()
			task.wait(2)
			TweenService:Create(paycheck, tweenInfoPaycheck, {Position = UDim2.fromScale(1,0.6)}):Play()
			task.wait(1)
			soundsFolder.Receipt:Stop()

			task.wait(10)

			-- Moving the paycheck UI out
			TweenService:Create(paycheck, tweenInfoPaycheck, {Position = UDim2.fromScale(1.4,0.6)}):Play()
			task.wait(1)
			paycheck.Position = UDim2.fromScale(1,1)
		end)

		-- Stamp job list animation
		--[[
		local inst = jobList[currentJobId].UI.CompletedStamp
		inst.Size = UDim2.fromScale(0.5,0.5)			-- Initial size
		local tweenGoal1 = {TextTransparency = 0, Size = UDim2.fromScale(0.7,0.6)}
		inst.Visible = true
		TweenService:Create(inst, tweenInfoCompletion, tweenGoal1):Play()

		task.wait(0.3)]]

		-- Stamp job detail animation
		if currentJobId == currentlySelectedJobId then
			detail.Completed.Visible = true
			detail.Completed.ImageTransparency = 1
			detail.Completed.Size = UDim2.fromScale(0.5,0.5)	-- Initial size
			local tweenGoal2 = {ImageTransparency = 0, Size = UDim2.fromScale(0.6,0.6)}
			detail.Completed.Visible = true
			TweenService:Create(detail.Completed, tweenInfoCompletion, tweenGoal2):Play()

			-- contracting animation
			TweenService:Create(jobList[currentlySelectedJobId].UI, tweenInfoJButton, {Size = UDim2.fromScale(0.9,0.3)}):Play()
		end

		-- Removing highlight effect from job ui
		if currentJobId then
			tabletButtonEffect(true, jobList[currentJobId].UI)
		end

		-- Remove UI
		jobList[currentJobId].UI.Visible = false
		jobList[currentJobId].UI:Destroy()

		-- Remove data from client data list
		jobList[currentJobId] = nil

		-- Create new job object and adding it into the job list
		local newJob = hSysClient.newJob(state.job)
		currentJobId = newJob.Id
		jobList[currentJobId] = newJob

		currentJobId = nil
		currentlySelectedJobId = nil

	elseif state.status == "rejected" then	-- Job Complition rejected
		-- Display rejection
		message.TextLabel.Text = "Rejected"
		message.TextLabel.TextColor3 = Color3.fromRGB(255, 34, 34)

		soundsFolder.Rejection:Play()
		task.wait(3)

		-- Remove message layer
		message.Visible = false

		-- Reset message screen
		message.TextLabel.Text = "Pending..."
		message.TextLabel.TextColor3 = Color3.fromRGB(0, 0, 0)
	elseif state.status == "canceled" then
		inJob = false
		applyButtonState()
		completeCancelButtonManager(false)

		-- Removing highlight effect from job ui
		if currentJobId then
			tabletButtonEffect(true, jobList[currentJobId].UI)
			currentJobId = nil
		end

		-- Remove text from side bar
		for _, v:Frame in sideBarMain.List:GetChildren() do
			if v.Name == "Task" then
				v:Destroy()
			end
		end
	else
		warn("Unknown state: "..tostring(state.status))
	end
end)

local tabletButtonFlipFlop = true
function hSysClient.tabletButtonFunc()
	-- Animation for button
	if tabletButtonFlipFlop then
		tabletButtonFlipFlop = false
		tabletHovering = false
		-- Move main screen to the screen
		local goalMS = {Position = UDim2.fromScale(0.52, 0.1)}
		TweenService:Create(tablet, tweenInfoTransition, goalMS):Play()
		soundsFolder.Paper2:Play()
	else
		tabletButtonFlipFlop = true
		-- Move back out of frame and make it invisible
		local goalMS = {Position = UDim2.fromScale(0.52, 0.82)}
		TweenService:Create(tablet, tweenInfoTransClose, goalMS):Play()
		soundsFolder.Paper2:Play()
		task.wait(1)
		tabletHovering = true
	end
end
tabletButton.MouseEnter:Connect(function(x, y)
	if tabletHovering then
		local goal = {Position = UDim2.fromScale(0.52, 0.81)}
		TweenService:Create(tablet, tweenInfoFileHover, goal):Play()
		soundsFolder.Paper1:Play()
	end
end)
tabletButton.MouseLeave:Connect(function(x, y)
	if tabletHovering then
		local goal = {Position = UDim2.fromScale(0.52, 0.82)}
		TweenService:Create(tablet, tweenInfoFileHover, goal):Play()
		soundsFolder.Paper1:Play()
	end
end)

sideBarButton.MouseEnter:Connect(function(x, y)
	if sideBarHovering then
		local goal = {Position = UDim2.fromScale(0.685, 0.81)}
		TweenService:Create(sideBar, tweenInfoFileHover, goal):Play()
		soundsFolder.Paper1:Play()
	end
end)

sideBarButton.MouseLeave:Connect(function(x, y)
	if sideBarHovering then
		local goal = {Position = UDim2.fromScale(0.685, 0.82)}
		TweenService:Create(sideBar, tweenInfoFileHover, goal):Play()
		soundsFolder.Paper1:Play()
	end
end)

local jobButtonFlipFlop = true
jobButton.Activated:Connect(function()
	if jobButtonFlipFlop then
		jobButtonFlipFlop = false
		-- First animating the folder into place.
		local folderGoal = {Position = UDim2.fromScale(0.5,1.03)}
		TweenService:Create(folderUI, tweenInfoStartAnim, folderGoal):Play()
		soundsFolder.Paper2:Play()

		task.wait(START_ANIM_DELAY)

		-- Second animating the tablet into place
		local tabletGoal = {Position = UDim2.fromScale(0.52,0.82)}
		TweenService:Create(tablet, tweenInfoStartAnim, tabletGoal):Play()
		soundsFolder.Paper1:Play()

		task.wait(START_ANIM_DELAY)

		-- Lastly animating the side bar into place
		local sideBarGoal = {Position = UDim2.fromScale(0.685,0.82)}
		TweenService:Create(sideBar, tweenInfoStartAnim, sideBarGoal):Play()
		--soundsFolder.Paper1:Play()
	else
		jobButtonFlipFlop = true

		-- Second animating the tablet into place
		local tabletGoal = {Position = UDim2.fromScale(0.52,1.1)}
		TweenService:Create(tablet, tweenInfoStartAnim, tabletGoal):Play()

		--task.wait(START_ANIM_DELAY)

		-- Lastly animating the side bar into place
		local sideBarGoal = {Position = UDim2.fromScale(0.685,1.1)}
		TweenService:Create(sideBar, tweenInfoStartAnim, sideBarGoal):Play()

		--task.wait(START_ANIM_DELAY)

		-- Animating the folder into place.
		local folderGoal = {Position = UDim2.fromScale(0.5,1.25)}
		TweenService:Create(folderUI, tweenInfoStartAnim, folderGoal):Play()
	end
end)

return hSysClient