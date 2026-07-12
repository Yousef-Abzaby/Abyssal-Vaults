-- [[
-- 	================================================================================
-- 	FILE: ClassController.client.lua
-- 	DESCRIPTION: Handles local client processing for character class selections.
-- 	             Upgraded to display infinite Class Mastery scaling and bonus %!
-- 	================================================================================
-- ]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local classAction = ReplicatedStorage:WaitForChild("ClassAction")
local closeMenusEvent = ReplicatedStorage:WaitForChild("CloseMenusEvent")

local oldClassMenu = playerGui:FindFirstChild("ClassGui")
if oldClassMenu then oldClassMenu:Destroy() end

-- // 1. PROCEDURAL UI SETUP \\ --
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ClassGui"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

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
Instance.new("UICorner", openBtn).CornerRadius = UDim.new(0, 8)

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 420, 0, 500)
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
mainFrame.Visible = false
mainFrame.Parent = screenGui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 12)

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

closeMenusEvent.Event:Connect(function(openedMenu)
	if openedMenu ~= "Classes" then mainFrame.Visible = false end
end)

-- // 2. CORE RENDERING ENGINE \\ --
local function refreshClassMenu()
	local success, data = classAction:InvokeServer("GetConfig")
	if not success or not data then return end

	for _, child in ipairs(listFrame:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end

	for className, details in pairs(data.Archetypes) do
		local isActiveRole = (data.CurrentClass == className)
		local isUnlocked = data.UnlockedClasses and data.UnlockedClasses[className]
		
		-- // NEW: Calculate Mastery Stats for UI \\ --
		local masteryLvl = data.ClassMastery and data.ClassMastery[className] or 0
		local masteryBonusPercent = masteryLvl * 5 -- 5% per level

		local card = Instance.new("Frame")
		card.Size = UDim2.new(1, -10, 0, 110)
		card.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
		card.Parent = listFrame
		Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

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
		
		-- // NEW: The Gold Mastery Badge \\ --
		local masteryBadge = Instance.new("TextLabel")
		masteryBadge.Size = UDim2.new(0.4, 0, 0.2, 0)
		masteryBadge.Position = UDim2.new(0.55, 0, 0.15, 0)
		masteryBadge.BackgroundTransparency = 1
		masteryBadge.Text = "MASTERY LV." .. masteryLvl .. " (+" .. masteryBonusPercent .. "%)"
		masteryBadge.TextColor3 = Color3.fromRGB(255, 215, 0)
		masteryBadge.Font = Enum.Font.GothamBold
		masteryBadge.TextXAlignment = Enum.TextXAlignment.Right
		masteryBadge.TextScaled = true
		masteryBadge.Parent = card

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
		selectBtn.Position = UDim2.new(0.7, 0, 0.45, 0) -- Shifted down slightly to make room for badge
		selectBtn.Font = Enum.Font.GothamBlack
		selectBtn.TextScaled = true
		selectBtn.Parent = card
		Instance.new("UICorner", selectBtn).CornerRadius = UDim.new(0, 6)

		if isActiveRole then
			selectBtn.BackgroundColor3 = Color3.fromRGB(50, 180, 90)
			selectBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			selectBtn.Text = "ACTIVE"
			selectBtn.Interactable = false
		elseif not isUnlocked then
			selectBtn.BackgroundColor3 = Color3.fromRGB(70, 70, 75)
			selectBtn.TextColor3 = Color3.fromRGB(130, 130, 130)
			selectBtn.Text = "LOCKED"
			selectBtn.Interactable = false
		else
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