--[[
	================================================================================
	FILE: InventoryController.client.lua
	DESCRIPTION: Manages the interactive Inventory Menu. Handles the procedural 
	             formatting of UI elements, tab-based navigation (Materials vs Armor), 
	             and synchronous data fetching to ensure the display matches the server.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

-- // ENVIRONMENT VARIABLES \\ --
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- // NETWORKING \\ --
-- Uses InvokeServer to pause client execution until the exact material counts 
-- and armor unlocks are securely validated and returned by the server.
local inventoryAction = ReplicatedStorage:WaitForChild("InventoryAction")
local craftAction = ReplicatedStorage:WaitForChild("CraftAction")

-- // UI REFERENCES \\ --
local inventoryGui = playerGui:WaitForChild("InventoryGui")
local openBtn = inventoryGui:WaitForChild("OpenInvBtn")
local mainFrame = inventoryGui:WaitForChild("MainFrame")
local titleLabel = mainFrame:WaitForChild("TitleLabel")
local gridFrame = mainFrame:WaitForChild("MaterialGrid")

-- Tab Navigation References
local tabContainer = mainFrame:WaitForChild("TabContainer")
local materialsTab = tabContainer:WaitForChild("MaterialsTab")
local armorTab = tabContainer:WaitForChild("ArmorTab")

-- // CONSTANTS & CONFIGURATION \\ --
-- Enforces a strict display order so higher-tier materials always appear last.
local TIER_ORDER = {"Coal", "Iron", "Gold", "Emerald", "Ruby", "Sapphire", "Diamond"}
local currentTab = "Materials"


-- // UI INITIALIZATION & FORMATTING \\ --

--[[
	Auto-formats the core UI components dynamically via code.
	This guarantees that button sizes, text scaling, and frame anchoring remain 
	perfectly uniform across different screen resolutions.
]]
openBtn.Size = UDim2.new(0, 100, 0, 50)
openBtn.Position = UDim2.new(0, 20, 0.4, 0)
openBtn.Text = "Inventory"
openBtn.BackgroundColor3 = Color3.fromRGB(50, 150, 255)
openBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
openBtn.Font = Enum.Font.GothamBold
openBtn.TextScaled = true

mainFrame.Size = UDim2.new(0, 380, 0, 450)
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
mainFrame.BorderSizePixel = 2
mainFrame.Visible = false

titleLabel.Size = UDim2.new(1, 0, 0, 40)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "Inventory"
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.Font = Enum.Font.GothamBlack
titleLabel.TextScaled = true

-- Tab Formatting
tabContainer.Size = UDim2.new(1, 0, 0, 40)
tabContainer.Position = UDim2.new(0, 0, 0, 40)
tabContainer.BackgroundTransparency = 1

materialsTab.Size = UDim2.new(0.5, 0, 1, 0)
materialsTab.Text = "Materials"
materialsTab.Font = Enum.Font.GothamBold
materialsTab.TextScaled = true
materialsTab.TextColor3 = Color3.fromRGB(255, 255, 255)

armorTab.Size = UDim2.new(0.5, 0, 1, 0)
armorTab.Text = "Armor"
armorTab.Font = Enum.Font.GothamBold
armorTab.TextScaled = true
armorTab.TextColor3 = Color3.fromRGB(255, 255, 255)

-- Grid Formatting: UIGridLayout automatically handles the wrapping of items
gridFrame.Size = UDim2.new(0.95, 0, 1, -90)
gridFrame.Position = UDim2.new(0.025, 0, 0, 85)
gridFrame.BackgroundTransparency = 1
gridFrame.ScrollBarThickness = 6
gridFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
gridFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y

local gridLayout = Instance.new("UIGridLayout")
gridLayout.Parent = gridFrame
gridLayout.CellSize = UDim2.new(0, 100, 0, 100)
gridLayout.CellPadding = UDim2.new(0, 10, 0, 10)
gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder


-- // CORE LOGIC \\ --

--[[
	Fetches server data and procedurally populates the active tab.
	Flushes the old grid objects first to prevent severe memory leaks and UI duplication.
]]
local function refreshUI()
	local data = inventoryAction:InvokeServer("GetData")
	if not data then return end
    
	-- 1. Memory Cleanup
	for _, child in ipairs(gridFrame:GetChildren()) do
		if child:IsA("Frame") or child:IsA("TextButton") then child:Destroy() end
	end
    
	-- 2. Render Active Tab Content
	if currentTab == "Materials" then
		-- Update Active Tab Highlight Colors
		materialsTab.BackgroundColor3 = Color3.fromRGB(50, 150, 255)
		armorTab.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
        
		-- Generate Material Cards based on predefined TIER_ORDER
		for index, matName in ipairs(TIER_ORDER) do
			local amount = data.Materials[matName] or 0
            
			local matCard = Instance.new("Frame")
			matCard.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
			matCard.LayoutOrder = index
            
			local nameLabel = Instance.new("TextLabel")
			nameLabel.Size = UDim2.new(1, 0, 0.4, 0)
			nameLabel.BackgroundTransparency = 1
			nameLabel.Text = matName
			nameLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
			nameLabel.Font = Enum.Font.GothamBold
			nameLabel.TextScaled = true
			nameLabel.Parent = matCard
            
			local amountLabel = Instance.new("TextLabel")
			amountLabel.Size = UDim2.new(1, 0, 0.6, 0)
			amountLabel.Position = UDim2.new(0, 0, 0.4, 0)
			amountLabel.BackgroundTransparency = 1
			amountLabel.Text = "x" .. amount
			amountLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
			amountLabel.Font = Enum.Font.GothamBlack
			amountLabel.TextScaled = true
			amountLabel.Parent = matCard
            
			matCard.Parent = gridFrame
		end
        
	elseif currentTab == "Armor" then
		-- Update Active Tab Highlight Colors
		armorTab.BackgroundColor3 = Color3.fromRGB(50, 150, 255)
		materialsTab.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
        
		-- Generate interactive Armor Equipment Buttons
		for armorId, _ in pairs(data.UnlockedArmor) do
			-- Uses string.match to split combined keys (e.g., "Iron_Helmet") into 
			-- two separate variables ("Iron", "Helmet") for the remote event calls.
			local materialName, pieceName = string.match(armorId, "(%a+)_(%a+)")
			local isEquipped = (data.EquippedArmor[pieceName] == materialName)
            
			local equipBtn = Instance.new("TextButton")
			equipBtn.Text = materialName .. "\n" .. pieceName
			equipBtn.Font = Enum.Font.GothamBold
			equipBtn.TextScaled = true
			equipBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
            
			-- Dynamically alter button color to reflect equip state
			if isEquipped then
				equipBtn.BackgroundColor3 = Color3.fromRGB(80, 200, 80)
				equipBtn.Text = equipBtn.Text .. "\n(EQUIPPED)"
			else
				equipBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
			end
			
			equipBtn.Parent = gridFrame
            
			-- Bind the local toggle logic to server validation
			equipBtn.Activated:Connect(function()
				if not isEquipped then
					local s, msg = craftAction:InvokeServer("EquipArmor", materialName, pieceName)
					if s then refreshUI() end
				else
					local s, msg = craftAction:InvokeServer("UnequipArmor", materialName, pieceName)
					if s then refreshUI() end
				end
			end)
		end
	end
end


-- // EVENT CONNECTIONS \\ --

-- Tab State Tracking
materialsTab.Activated:Connect(function()
	currentTab = "Materials"
	refreshUI()
end)

armorTab.Activated:Connect(function()
	currentTab = "Armor"
	refreshUI()
end)

-- UI Visibility Toggle
openBtn.Activated:Connect(function()
	mainFrame.Visible = not mainFrame.Visible
	
	-- Only trigger a network call when the menu actually opens
	if mainFrame.Visible then
		refreshUI()
	end
end)

print("INVENTORY SCRIPT FULLY LOADED!")