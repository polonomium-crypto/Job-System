-- [Services]
local TweenService = game:GetService("TweenService")

-- [General Variables] ----------------------------------------------------------------
local UIEffectsModule = {}
---------------------------------------------------------------------------------------
-- [Changable Variables] ----------------------------------------------------------------
local SLIGHT_ROTATION_LEN = 0.2
---------------------------------------------------------------------------------------

function UIEffectsModule.ChangeTransparency(ui, Transparency)
    if ui.Visible == false then
		ui.Visible = true
	end
	
	for _, v in ipairs(ui:GetDescendants()) do
		if v:IsA("ImageButton") or v:IsA("ImageLabel") then
			--v.BackgroundTransparency = Transparency
			v.ImageTransparency = Transparency
		elseif v:IsA("TextLabel") then
			--v.BackgroundTransparency = Transparency
			v.TextTransparency = Transparency
		elseif v:IsA("Frame") then
			v.BackgroundTransparency = Transparency
		elseif v:IsA("UIStroke") then
			v.Transparency = Transparency
		end
	end
end

function UIEffectsModule.FadeEverything(frame: Frame, duration: number, transparency: number, IncludeMainFrame: boolean?)
    if IncludeMainFrame == nil then IncludeMainFrame = true end -- sets the default of include main frame to false
	
	if IncludeMainFrame then
		if frame:IsA("Frame") then
			TweenService:Create(frame, TweenInfo.new(duration, Enum.EasingStyle.Exponential), {BackgroundTransparency = transparency}):Play()
		elseif frame:IsA("ImageButton") then
			TweenService:Create(frame, TweenInfo.new(duration, Enum.EasingStyle.Exponential), {ImageTransparency = transparency}):Play()
		end
	end
	
	for _, v in ipairs(frame:GetDescendants()) do
		if v:IsA("ImageButton") or v:IsA("ImageLabel") then
			TweenService:Create(v, TweenInfo.new(duration, Enum.EasingStyle.Exponential), {ImageTransparency = transparency}):Play()
			--TweenService:Create(v, TweenInfo.new(duration, fadingStyle), {BackgroundTransparency = transparency}):Play()
		elseif v:IsA("TextLabel") then
			TweenService:Create(v, TweenInfo.new(duration, Enum.EasingStyle.Exponential), {TextTransparency = transparency}):Play()
			--TweenService:Create(v, TweenInfo.new(duration, fadingStyle), {BackgroundTransparency = transparency}):Play()
		elseif v:IsA("Frame") then
			if v.Name == "Shadow" then break end
			TweenService:Create(v, TweenInfo.new(duration, Enum.EasingStyle.Exponential), {BackgroundTransparency = transparency}):Play()
		elseif v:IsA("UIStroke") then
			TweenService:Create(v, TweenInfo.new(duration, Enum.EasingStyle.Exponential), {Transparency = transparency}):Play()
		end
	end
end

function UIEffectsModule.slightRotFX(ui, rotation, delay)
    local tweenInfo = TweenInfo.new(SLIGHT_ROTATION_LEN, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    local goal1 = {Rotation = math.random(-rotation,rotation)}
	local goal2 = {Rotation = 0}
	local t1 = TweenService:Create(ui, tweenInfo, goal1)
	local t2 = TweenService:Create(ui, tweenInfo, goal2)

	t1:Play()
	task.wait(delay)
	t2:Play()
end

return UIEffectsModule