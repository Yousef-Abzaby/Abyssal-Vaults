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

-- // UI REFERENCES \\ --
local upgradeMenu = playerGui:WaitForChild("UpgradeMenu")
local mainFrame = upgradeMenu:WaitForChild("MainFrame")
local closeBtn = mainFrame:WaitForChild("CloseBtn")

local valueTitle = mainFrame:WaitForChild("ValueTitle")
local valueStats = mainFrame:WaitForChild("ValueStats")
local valueBtn = mainFrame:WaitForChild("ValueBtn")

local speedTitle = mainFrame:WaitForChild("SpeedTitle")
local speedStats = mainFrame:WaitForChild("SpeedStats")
local speedBtn = mainFrame:WaitForChild("SpeedBtn")

-- Fallback creation ensures the script doesn't break if the button isn't pre-built in Studio
local overclockBtn = mainFrame:FindFirstChild("OverclockBtn") or Instance.new("TextButton")
overclockBtn.Name = "OverclockBtn"
overclockBtn.Parent = mainFrame

-- // NETWORKING & STATE \\ --
local upgradeEvent = ReplicatedStorage:WaitForChild("UpgradeExtractorEvent")

local currentExtractor = nil
local attributeConnection = nil

-- // CONSTANTS & CONFIGURATION \\ --
local MIN_DROP_SPEED = 0.3
local MAX_VALUE_LEVEL = 10


-- // UI INITIALIZATION & FORMATTING \\ --

--[[
	Auto-formats the core UI components dynamically via code.
	This ensures UI elements stack perfectly and maintain their aspect ratio and 
	anchoring across all devices, eliminating "Studio Drift".
]]
mainFrame.Size = UDim2.new(0, 300, 0, 440)
mainFrame.Position = UDim2.new(0.5, -150, 0.5, -190)
mainFrame.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
mainFrame.BorderSizePixel = 2

-- UIListLayout enforces strict vertical stacking and spacing
local layout = mainFrame:FindFirstChild("UIListLayout") or Instance.new("UIListLayout")
layout.Parent = mainFrame
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 10)

-- Provide breathing room at the top of the frame
local topPadding = Instance.new("UIPadding")
topPadding.Parent = mainFrame
topPadding.PaddingTop = UDim.new(0, 10)

-- Configuration table for procedural property application
local elements = {
	{ UI = closeBtn, Order = 1, Height = 35, Color = Color3.fromRGB(200, 60, 60), Text = "Close X" },
    
	{ UI = valueTitle, Order = 2, Height = 25, Color = Color3.fromRGB(35, 35, 40) },
	{ UI = valueStats, Order = 3, Height = 25, Color = Color3.fromRGB(35, 35, 40) },
	{ UI = valueBtn,   Order = 4, Height = 45, Color = Color3.fromRGB(60, 160, 80) },
    
	{ UI = speedTitle, Order = 5, Height = 25, Color = Color3.fromRGB(35, 35, 40) },
	{ UI = speedStats, Order = 6, Height = 25, Color = Color3.fromRGB(35, 35, 40) },
	{ UI = speedBtn,   Order = 7, Height = 45, Color = Color3.fromRGB(60, 160, 80) },

	{ UI = overclockBtn, Order = 8, Height = 45, Color = Color3.fromRGB(150, 50, 200) },
}

-- Apply properties from the configuration table
for _, data in ipairs(elements) do
	local el = data.UI
	el.LayoutOrder = data.Order
	el.Size = UDim2.new(0.9, 0, 0, data.Height)
	el.BackgroundColor3 = data.Color
	el.TextColor3 = Color3.fromRGB(255, 255, 255)
	el.TextScaled = true
	el.Font = Enum.Font.GothamBold
	if data.Text then el.Text = data.Text end
end


-- // CORE LOGIC \\ --

--[[
	Reads the current attributes of the active extractor and updates the UI math.
	This function is called both when the menu opens AND when the server confirms a purchase.
]]
local function updateMenu()
	if not currentExtractor then return end
    
	local baseCost = currentExtractor:GetAttribute("BaseCost")
	local isOverclocked = currentExtractor:GetAttribute("IsOverclocked")
    
	-- ==========================================
	-- VALUE MATH & RENDERING
	-- ==========================================
	local vLevel = currentExtractor:GetAttribute("ValueLevel")
	local cValue = currentExtractor:GetAttribute("CashValue")
    
	valueTitle.Text = "Cash Value (Lv. " .. vLevel .. ")"
    
	if vLevel >= MAX_VALUE_LEVEL then
		-- Cap reached: lock the UI to prevent further purchase attempts
		valueStats.Text = "Current: $" .. cValue .. " (MAXED)"
		valueBtn.Text = "Max Level"
	else
		-- Calculate progression metrics locally to preview the next tier
		local vCost = baseCost * vLevel * 2
		local nextValue = math.floor(cValue * 1.5)
		valueStats.Text = "Current: $" .. cValue .. " -> Next: $" .. nextValue
		valueBtn.Text = "Upgrade ($" .. vCost .. ")"
	end
    
	-- ==========================================
	-- SPEED MATH & OVERCLOCK RENDERING
	-- ==========================================
	local sLevel = currentExtractor:GetAttribute("SpeedLevel")
	local cSpeed = currentExtractor:GetAttribute("DropSpeed")
    
	speedTitle.Text = "Drop Speed (Lv. " .. sLevel .. ")"
    
	-- Resolve the true visual speed if the premium boost is active
	local displaySpeed = isOverclocked and (cSpeed / 2) or cSpeed
    
	if cSpeed <= MIN_DROP_SPEED then
		if isOverclocked then
			speedStats.Text = string.format("Current: %.2fs (BOOSTED!)", displaySpeed)
			speedStats.TextColor3 = Color3.fromRGB(255, 215, 0) -- Premium Gold indicator
		else
			speedStats.Text = "Current: " .. MIN_DROP_SPEED .. "s (MAXED)"
			speedStats.TextColor3 = Color3.fromRGB(255, 255, 255)
		end
		speedBtn.Text = "Max Level"
	else
		local sCost = baseCost * sLevel * 2
		-- Ensure the preview doesn't display a speed faster than the hardcoded minimum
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
    
	-- ==========================================
	-- OVERCLOCK STATE TOGGLE
	-- ==========================================
	if isOverclocked then
		overclockBtn.Text = "ACTIVE (2x Speed!)"
		overclockBtn.BackgroundColor3 = Color3.fromRGB(100, 100, 100) -- Disabled state
	else
		overclockBtn.Text = "Overclock: 2x Speed (1 Crystal)"
		overclockBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 200) -- Active state
	end
end

--[[
	Binds the UI to a specific extractor instance in the workspace.
]]
local function openMenu(extractor)
	currentExtractor = extractor
    
	-- Memory Management: Disconnect previous listeners to prevent UI cross-talk and memory leaks
	if attributeConnection then
		attributeConnection:Disconnect()
	end
    
	-- Binds an active listener to the current extractor's attributes. 
	-- This ensures the UI instantly reflects state changes authorized by the server.
	attributeConnection = currentExtractor.AttributeChanged:Connect(function()
		if mainFrame.Visible then
			updateMenu()
		end
	end)
    
	updateMenu()
	mainFrame.Visible = true
end


-- // EVENT CONNECTIONS \\ --

-- Global listener for world interaction
ProximityPromptService.PromptTriggered:Connect(function(prompt, triggeringPlayer)
	if triggeringPlayer == player and prompt.Name == "MenuPrompt" then
		-- Resolves the interaction target to the root Model, as ProximityPrompts 
		-- are typically nested inside base parts while state attributes reside on the Model.
		local extractorModel = prompt:FindFirstAncestorOfClass("Model")
        
		if extractorModel then
			openMenu(extractorModel)
		end
	end
end)

-- Overclock Purchase Request
overclockBtn.MouseButton1Click:Connect(function()
	if currentExtractor and not currentExtractor:GetAttribute("IsOverclocked") then
		upgradeEvent:FireServer(currentExtractor, "Overclock")
	end
end)

-- Value Upgrade Request
valueBtn.MouseButton1Click:Connect(function()
	if currentExtractor then
		upgradeEvent:FireServer(currentExtractor, "Value")
	end
end)

-- Speed Upgrade Request
speedBtn.MouseButton1Click:Connect(function()
	if currentExtractor then
		upgradeEvent:FireServer(currentExtractor, "Speed")
	end
end)

-- UI Dismissal & Cleanup
closeBtn.MouseButton1Click:Connect(function()
	mainFrame.Visible = false
	currentExtractor = nil
	
	-- Destroy the attribute listener to halt background processing while the menu is closed
	if attributeConnection then
		attributeConnection:Disconnect()
	end
end)