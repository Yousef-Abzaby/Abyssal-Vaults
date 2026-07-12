-- [[
-- 	================================================================================
-- 	FILE: ClassController.client.lua
-- 	DESCRIPTION: Handles local client processing for character class selections.
-- 	             Procedurally creates structural frames, list layouts, and triggers
-- 	             server updates for combat readiness.
-- 	================================================================================
-- ]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- // SYSTEM SYNC NETWORKING \\ --
local classAction = ReplicatedStorage:WaitForChild("ClassAction")
local closeMenusEvent = ReplicatedStorage:WaitForChild("CloseMenusEvent")

-- // BULLETPROOF CLEANUP \\ --
local oldClassMenu = playerGui:FindFirstChild("ClassGui")
if oldClassMenu then oldClassMenu:Destroy() end

-- // 1. PROCEDURAL UI SETUP \\ --
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ClassGui"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

-- Sidebar Trigger Button
local openBtn = Instance.new("TextButton")
openBtn.Name = "OpenClassBtn"
openBtn.Size = UDim2.new(0, 150, 0, 50)
openBtn.Position = UDim2.new(0, 20, 0.5, 120) 
openBtn.AnchorPoint = Vector2.new(0, 0.5)
openBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
openBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
openBtn.Font = Enum.Font.GothamBlack
openBtn.TextScaled = true
openBtn.Text = "CLASSES"
openBtn.Parent = screenGui

local btnCorner = Instance.new("UICorner")
btnCorner.CornerRadius = UDim.new(0, 8)
btnCorner.Parent = openBtn

-- Main Layout Window
local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 420, 0, 500)
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
mainFrame.Visible = false
mainFrame.Parent = screenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 12)
mainCorner.Parent = mainFrame

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, 0, 0, 50)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "CHOOSE YOUR RAID ROLE"
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.Font = Enum.Font.GothamBlack
titleLabel.TextScaled = true
titleLabel.Parent = mainFrame

local listFrame = Instance.new("ScrollingFrame")
listFrame.Size = UDim2.new(0.9, 0, 1, -80)
listFrame.Position = UDim2.new(0.05, 0, 0, 60)
listFrame.BackgroundTransparency = 1
listFrame.BorderSizePixel = 0
listFrame.ScrollBarThickness = 6
listFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
listFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
listFrame.Parent = mainFrame

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 12)
listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
listLayout.Parent = listFrame

-- Close Menues Signal Interception
closeMenusEvent.Event:Connect(function(openedMenu)
	if openedMenu ~= "Classes" then mainFrame.Visible = false end
end)

-- // 2. CORE RENDERING ENGINE \\ --
local function refreshClassMenu()
	local success, data = classAction:InvokeServer("GetConfig")
	if not success or not data then return end

	-- Wipe old cards out cleanly
	for _, child in ipairs(listFrame:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end

	for className, details in pairs(data.Archetypes) do
		local isActiveRole = (data.CurrentClass == className)
		
		-- Check if the database says this class is unlocked!
		local isUnlocked = data.UnlockedClasses and data.UnlockedClasses[className]

		local card = Instance.new("Frame")
		card.Size = UDim2.new(1, -10, 0, 110)
		card.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
		card.Parent = listFrame

		local cardCorner = Instance.new("UICorner")
		cardCorner.CornerRadius = UDim.new(0, 8)
		cardCorner.Parent = card

		local nameLabel = Instance.new("TextLabel")
		nameLabel.Size = UDim2.new(0.6, 0, 0.3, 0)
		nameLabel.Position = UDim2.new(0.05, 0, 0.1, 0)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Text = string.upper(className)
		nameLabel.TextColor3 = isActiveRole and Color3.fromRGB(255, 200, 50) or Color3.fromRGB(255, 255, 255)
		nameLabel.Font = Enum.Font.GothamBlack
		nameLabel.TextXAlignment = Enum.TextXAlignment.Left
		nameLabel.TextScaled = true
		nameLabel.Parent = card

		local descLabel = Instance.new("TextLabel")
		descLabel.Size = UDim2.new(0.6, 0, 0.5, 0)
		descLabel.Position = UDim2.new(0.05, 0, 0.45, 0)
		descLabel.BackgroundTransparency = 1
		descLabel.Text = details.Description
		descLabel.TextColor3 = Color3.fromRGB(170, 170, 175)
		descLabel.Font = Enum.Font.GothamMedium
		descLabel.TextXAlignment = Enum.TextXAlignment.Left
		descLabel.TextWrapped = true
		descLabel.Parent = card

		local selectBtn = Instance.new("TextButton")
		selectBtn.Size = UDim2.new(0.25, 0, 0.4, 0)
		selectBtn.Position = UDim2.new(0.7, 0, 0.3, 0)
		selectBtn.Font = Enum.Font.GothamBlack
		selectBtn.TextScaled = true
		selectBtn.Parent = card

		local sCorner = Instance.new("UICorner")
		sCorner.CornerRadius = UDim.new(0, 6)
		sCorner.Parent = selectBtn

		-- Dynamic Button Logic based on Unlock State!
		if isActiveRole then
			selectBtn.BackgroundColor3 = Color3.fromRGB(50, 180, 90)
			selectBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			selectBtn.Text = "ACTIVE"
			selectBtn.Interactable = false
		elseif not isUnlocked then
			-- If they haven't beaten the trial, lock it down visually
			selectBtn.BackgroundColor3 = Color3.fromRGB(70, 70, 75)
			selectBtn.TextColor3 = Color3.fromRGB(130, 130, 130)
			selectBtn.Text = "LOCKED"
			selectBtn.Interactable = false
		else
			-- If it's unlocked and not active, let them click it
			selectBtn.BackgroundColor3 = Color3.fromRGB(50, 150, 255)
			selectBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			selectBtn.Text = "SELECT"
			selectBtn.Interactable = true
			
			selectBtn.Activated:Connect(function()
				selectBtn.Text = "..."
				local status, message = classAction:InvokeServer("SelectClass", className)
				if status then
					refreshClassMenu()
				else
					selectBtn.Text = "ERR"
					task.wait(1)
					refreshClassMenu()
				end
			end)
		end
	end
end

-- // 3. INTERACTION BINDINGS \\ --
openBtn.Activated:Connect(function()
	mainFrame.Visible = not mainFrame.Visible
	if mainFrame.Visible then
		closeMenusEvent:Fire("Classes")
		refreshClassMenu()
	end
end)