--[[
	================================================================================
	FILE: UpgradeController.client.lua
	DESCRIPTION: Manages the interactive Extractor Upgrade Menu. Handles proximity 
	             prompt detection, dynamic cost/level calculations, UI state 
	             synchronization via attributes, and premium "Overclock" features.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")

-- // ENVIRONMENT VARIABLES \\ --
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- // NETWORKING & STATE \\ --
local upgradeEvent = ReplicatedStorage:WaitForChild("UpgradeExtractorEvent")
local closeMenusEvent = ReplicatedStorage:WaitForChild("CloseMenusEvent")

local currentExtractor = nil
local attributeConnection = nil

-- // CONSTANTS & CONFIGURATION \\ --
local MIN_DROP_SPEED = 0.3
local MAX_VALUE_LEVEL = 10

-- // THE BULLETPROOF CLEANUP \\ --
-- If an old version of this UI already exists, destroy it!
local oldUI = playerGui:FindFirstChild("UpgradeMenuGui")
if oldUI then 
    oldUI:Destroy() 
end


-- // PROCEDURAL UI SETUP \\ --

local gui = Instance.new("ScreenGui")
gui.Name = "UpgradeMenuGui"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 320, 0, 480)
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
mainFrame.Visible = false
mainFrame.Parent = gui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 12)
mainCorner.Parent = mainFrame

local layout = Instance.new("UIListLayout")
layout.Parent = mainFrame
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 10)

local topPadding = Instance.new("UIPadding")
topPadding.Parent = mainFrame
topPadding.PaddingTop = UDim.new(0, 15)

-- Helper Builders for consistency
local function createLabel(name, order, height)
	local lbl = Instance.new("TextLabel")
	lbl.Name = name
	lbl.LayoutOrder = order
	lbl.Size = UDim2.new(0.9, 0, 0, height)
	lbl.BackgroundTransparency = 1
	lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.Parent = mainFrame
	return lbl
end

local function createButton(name, text, order, height, color)
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.LayoutOrder = order
	btn.Size = UDim2.new(0.9, 0, 0, height)
	btn.BackgroundColor3 = color
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.GothamBlack
	btn.TextScaled = true
	btn.Text = text
	btn.Parent = mainFrame

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = btn
	return btn
end

-- Procedurally generating the stack
local closeBtn = createButton("CloseBtn", "CLOSE X", 1, 40, Color3.fromRGB(200, 60, 60))

local valueTitle = createLabel("ValueTitle", 2, 25)
local valueStats = createLabel("ValueStats", 3, 25)
local valueBtn = createButton("ValueBtn", "UPGRADE", 4, 50, Color3.fromRGB(60, 160, 80))

local speedTitle = createLabel("SpeedTitle", 5, 25)
local speedStats = createLabel("SpeedStats", 6, 25)
local speedBtn = createButton("SpeedBtn", "UPGRADE", 7, 50, Color3.fromRGB(60, 160, 80))

local overclockBtn = createButton("OverclockBtn", "OVERCLOCK", 8, 50, Color3.fromRGB(150, 50, 200))


-- // WALKIE-TALKIE SYNC \\ --
closeMenusEvent.Event:Connect(function(openedMenuName)
	if openedMenuName ~= "Upgrade" then
		mainFrame.Visible = false
	end
end)


-- // CORE LOGIC \\ --

local function updateMenu()
	if not currentExtractor then return end
    
	local baseCost = currentExtractor:GetAttribute("BaseCost")
	local isOverclocked = currentExtractor:GetAttribute("IsOverclocked")
    
	-- VALUE MATH
	local vLevel = currentExtractor:GetAttribute("ValueLevel")
	local cValue = currentExtractor:GetAttribute("CashValue")
    
	valueTitle.Text = "Cash Value (Lv. " .. vLevel .. ")"
    
	if vLevel >= MAX_VALUE_LEVEL then
		valueStats.Text = "Current: $" .. cValue .. " (MAXED)"
		valueBtn.Text = "Max Level"
	else
		local vCost = baseCost * vLevel * 2
		local nextValue = math.floor(cValue * 1.5)
		valueStats.Text = "Current: $" .. cValue .. " -> Next: $" .. nextValue
		valueBtn.Text = "Upgrade ($" .. vCost .. ")"
	end
    
	-- SPEED MATH
	local sLevel = currentExtractor:GetAttribute("SpeedLevel")
	local cSpeed = currentExtractor:GetAttribute("DropSpeed")
    
	speedTitle.Text = "Drop Speed (Lv. " .. sLevel .. ")"
    
	local displaySpeed = isOverclocked and (cSpeed / 2) or cSpeed
    
	if cSpeed <= MIN_DROP_SPEED then
		if isOverclocked then
			speedStats.Text = string.format("Current: %.2fs (BOOSTED!)", displaySpeed)
			speedStats.TextColor3 = Color3.fromRGB(255, 215, 0) 
		else
			speedStats.Text = "Current: " .. MIN_DROP_SPEED .. "s (MAXED)"
			speedStats.TextColor3 = Color3.fromRGB(255, 255, 255)
		end
		speedBtn.Text = "Max Level"
	else
		local sCost = baseCost * sLevel * 2
		local nextSpeed = math.max(MIN_DROP_SPEED, cSpeed - 0.2)
        
		if isOverclocked then
			speedStats.Text = string.format("Current: %.2fs (BOOSTED!) -> Normal: %.1fs", displaySpeed, cSpeed)
			speedStats.TextColor3 = Color3.fromRGB(255, 215, 0)
		else
			speedStats.Text = string.format("Current: %.1fs -> Next: %.1fs", displaySpeed, nextSpeed)
			speedStats.TextColor3 = Color3.fromRGB(255, 255, 255)
		end
        
		speedBtn.Text = "Upgrade ($" .. sCost .. ")"
	end
    
	-- OVERCLOCK TOGGLE
	if isOverclocked then
		overclockBtn.Text = "ACTIVE (2x Speed!)"
		overclockBtn.BackgroundColor3 = Color3.fromRGB(100, 100, 100) 
	else
		overclockBtn.Text = "Overclock: 2x Speed (1 Crystal)"
		overclockBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 200) 
	end
end

local function openMenu(extractor)
	currentExtractor = extractor
    
	if attributeConnection then
		attributeConnection:Disconnect()
	end
    
	attributeConnection = currentExtractor.AttributeChanged:Connect(function()
		if mainFrame.Visible then
			updateMenu()
		end
	end)
    
	updateMenu()
	mainFrame.Visible = true
	closeMenusEvent:Fire("Upgrade") -- Tell all other menus to hide!
end


-- // EVENT CONNECTIONS \\ --

ProximityPromptService.PromptTriggered:Connect(function(prompt, triggeringPlayer)
	if triggeringPlayer == player and prompt.Name == "MenuPrompt" then
		local extractorModel = prompt:FindFirstAncestorOfClass("Model")
		if extractorModel then
			openMenu(extractorModel)
		end
	end
end)

overclockBtn.MouseButton1Click:Connect(function()
	if currentExtractor and not currentExtractor:GetAttribute("IsOverclocked") then
		upgradeEvent:FireServer(currentExtractor, "Overclock")
	end
end)

valueBtn.MouseButton1Click:Connect(function()
	if currentExtractor then
		upgradeEvent:FireServer(currentExtractor, "Value")
	end
end)

speedBtn.MouseButton1Click:Connect(function()
	if currentExtractor then
		upgradeEvent:FireServer(currentExtractor, "Speed")
	end
end)

closeBtn.MouseButton1Click:Connect(function()
	mainFrame.Visible = false
	currentExtractor = nil
	if attributeConnection then
		attributeConnection:Disconnect()
	end
end)