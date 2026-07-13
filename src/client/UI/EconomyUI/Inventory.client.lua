--[[
	================================================================================
	FILE: InventoryController.client.lua
	DESCRIPTION: Manages the Player's personal Inventory menu. Upgraded with 
	             left-hand world tabs to filter dimensional materials, and 
	             updated network routing to safely handle custom forged weapons.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- // ENVIRONMENT VARIABLES \\ --
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- // NETWORKING \\ --
local inventoryAction = ReplicatedStorage:WaitForChild("InventoryAction")
local craftAction = ReplicatedStorage:WaitForChild("CraftAction") 
local closeMenusEvent = ReplicatedStorage:WaitForChild("CloseMenusEvent")

local currentTab = "Materials"
local selectedWorldTab = 1 

-- Dimension Filtering Dictionary (Matches the Blacksmith perfectly!)
local WORLD_MATERIAL_FILTER = {
	[1] = { "Coal", "Iron", "Gold", "Emerald", "Ruby", "Sapphire", "Diamond" },
	[2] = { "Brimstone", "Obsidian", "Hellfire Alloy", "Cursed Topaz", "Bloodstone", "Soul Quartz", "Infernal Core" },
	[3] = { "Meteor Scrap", "Titanium", "Dark Matter", "Plasma Emerald", "Quantum Ruby", "Nebula Crystal", "Nova Core" }
}

-- // THE BULLETPROOF CLEANUP \\ --
-- If an old version of this UI already exists, destroy it!
local oldUI = playerGui:FindFirstChild("InventoryGui")
if oldUI then 
    oldUI:Destroy() 
end

-- // PROCEDURAL UI SETUP \\ --

local inventoryGui = Instance.new("ScreenGui")
inventoryGui.Name = "InventoryGui"
inventoryGui.ResetOnSpawn = false
inventoryGui.Parent = playerGui

-- The Unified Sidebar Button
local openBtn = Instance.new("TextButton")
openBtn.Name = "OpenInvBtn"
openBtn.Size = UDim2.new(0, 150, 0, 50)
openBtn.Position = UDim2.new(0, 20, 0.5, -60) 
openBtn.AnchorPoint = Vector2.new(0, 0.5)
openBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
openBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
openBtn.Font = Enum.Font.GothamBlack
openBtn.TextScaled = true
openBtn.Text = "INVENTORY"
openBtn.Parent = inventoryGui

local btnCorner = Instance.new("UICorner")
btnCorner.CornerRadius = UDim.new(0, 8)
btnCorner.Parent = openBtn

-- Expanded Main Frame to accommodate the sidebar (550 -> 680 width)
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 680, 0, 600)
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
mainFrame.Visible = false 
mainFrame.Parent = inventoryGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 12)
mainCorner.Parent = mainFrame

-- Left Side World Tab Container
local worldTabSidebar = Instance.new("Frame")
worldTabSidebar.Name = "WorldTabSidebar"
worldTabSidebar.Size = UDim2.new(0, 120, 1, -20)
worldTabSidebar.Position = UDim2.new(0, 10, 0, 10)
worldTabSidebar.BackgroundTransparency = 1
worldTabSidebar.Parent = mainFrame

local sidebarLayout = Instance.new("UIListLayout")
sidebarLayout.Padding = UDim.new(0, 10)
sidebarLayout.Parent = worldTabSidebar

-- Tabs Container (Shifted right for the sidebar)
local tabContainer = Instance.new("Frame")
tabContainer.Name = "TabContainer"
tabContainer.Size = UDim2.new(1, -140, 0, 50)
tabContainer.Position = UDim2.new(0, 140, 0, 0)
tabContainer.BackgroundTransparency = 1
tabContainer.Parent = mainFrame

local materialsTab = Instance.new("TextButton")
materialsTab.Name = "MaterialsTab"
materialsTab.Size = UDim2.new(0.5, 0, 1, 0)
materialsTab.BackgroundColor3 = Color3.fromRGB(45, 45, 50) 
materialsTab.Text = "MATERIALS"
materialsTab.TextColor3 = Color3.fromRGB(255, 255, 255)
materialsTab.Font = Enum.Font.GothamBold
materialsTab.TextScaled = true
materialsTab.BorderSizePixel = 0
materialsTab.Parent = tabContainer

local armorTab = Instance.new("TextButton")
armorTab.Name = "ArmorTab"
armorTab.Size = UDim2.new(0.5, 0, 1, 0)
armorTab.Position = UDim2.new(0.5, 0, 0, 0)
armorTab.BackgroundColor3 = Color3.fromRGB(35, 35, 40) 
armorTab.Text = "GEAR & WEAPONS"
armorTab.TextColor3 = Color3.fromRGB(200, 200, 200)
armorTab.Font = Enum.Font.GothamBold
armorTab.TextScaled = true
armorTab.BorderSizePixel = 0
armorTab.Parent = tabContainer

-- Scrolling Grid for Items (Shifted right for the sidebar)
local gridFrame = Instance.new("ScrollingFrame")
gridFrame.Name = "MaterialGrid"
gridFrame.Size = UDim2.new(1, -150, 1, -60) 
gridFrame.Position = UDim2.new(0, 140, 0, 50) 
gridFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
gridFrame.BorderSizePixel = 0
gridFrame.ScrollBarThickness = 6
gridFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
gridFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
gridFrame.Parent = mainFrame

local gridCorner = Instance.new("UICorner")
gridCorner.CornerRadius = UDim.new(0, 8)
gridCorner.Parent = gridFrame

local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellPadding = UDim2.new(0, 10, 0, 10)
gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
gridLayout.Parent = gridFrame

local gridPadding = Instance.new("UIPadding")
gridPadding.PaddingTop = UDim.new(0, 10)
gridPadding.Parent = gridFrame


-- // WALKIE-TALKIE SYNC \\ --
closeMenusEvent.Event:Connect(function(openedMenuName)
	if openedMenuName ~= "Inventory" then
		mainFrame.Visible = false
	end
end)


-- // PROCEDURAL BUILDERS \\ --
local refreshUI

local function renderMaterial(matName, amount)
	if amount <= 0 then return end

	local frame = Instance.new("Frame")
	frame.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
	frame.Parent = gridFrame
	
	local fCorner = Instance.new("UICorner")
	fCorner.CornerRadius = UDim.new(0, 8)
	fCorner.Parent = frame

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0.4, 0)
	title.BackgroundTransparency = 1
	title.Text = matName
	title.TextColor3 = Color3.fromRGB(200, 200, 200)
	title.Font = Enum.Font.GothamBold
	title.TextScaled = true
	title.Parent = frame

	local count = Instance.new("TextLabel")
	count.Size = UDim2.new(1, 0, 0.6, 0)
	count.Position = UDim2.new(0, 0, 0.4, 0)
	count.BackgroundTransparency = 1
	count.Text = tostring(amount)
	count.TextColor3 = Color3.fromRGB(255, 215, 0)
	count.Font = Enum.Font.GothamBlack
	count.TextScaled = true
	count.Parent = frame
end

local function renderGearCard(uniqueId, itemData, isEquipped)
	local frame = Instance.new("Frame")
	frame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
	frame.Parent = gridFrame
	
	local fCorner = Instance.new("UICorner")
	fCorner.CornerRadius = UDim.new(0, 8)
	fCorner.Parent = frame

	local borderColor = (itemData.Category == "Weapon") and Color3.fromRGB(200, 50, 50) or Color3.fromRGB(50, 150, 255)
	local uiStroke = Instance.new("UIStroke")
	uiStroke.Color = borderColor
	uiStroke.Thickness = 2
	uiStroke.Parent = frame

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0.25, 0)
	title.BackgroundTransparency = 1
	title.Text = (itemData.Slot or "Gear") .. "\n(Quality: " .. (itemData.QualityRoll or "1.00x") .. ")"
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.Font = Enum.Font.GothamBold
	title.TextScaled = true
	title.Parent = frame

	local stats = Instance.new("TextLabel")
	stats.Size = UDim2.new(1, 0, 0.4, 0)
	stats.Position = UDim2.new(0, 0, 0.25, 0)
	stats.BackgroundTransparency = 1
	
	-- Dynamically read new stats like IncomeBoost!
	local hp = itemData.HealthBoost or 0
	local dmg = itemData.DamageBoost or 0
	local inc = itemData.IncomeBoost or 0
	
	stats.Text = "HP: +" .. hp .. "\nDMG: +" .. dmg .. "\nINCOME: +" .. inc
	stats.TextColor3 = Color3.fromRGB(150, 255, 150)
	stats.Font = Enum.Font.GothamMedium
	stats.TextScaled = true
	stats.Parent = frame

	local equipBtn = Instance.new("TextButton")
	equipBtn.Size = UDim2.new(0.8, 0, 0.25, 0)
	equipBtn.Position = UDim2.new(0.1, 0, 0.7, 0)
	
	local btnCorner = Instance.new("UICorner")
	btnCorner.CornerRadius = UDim.new(0, 6)
	btnCorner.Parent = equipBtn
	
	if isEquipped then
		equipBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50) 
		equipBtn.Text = "UNEQUIP"
	else
		equipBtn.BackgroundColor3 = borderColor
		equipBtn.Text = "EQUIP"
	end
	
	equipBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	equipBtn.Font = Enum.Font.GothamBlack
	equipBtn.TextScaled = true
	equipBtn.Parent = frame

	equipBtn.Activated:Connect(function()
		equipBtn.Text = "..."
		local isWeapon = (itemData.Category == "Weapon")
		local slotToEquip = itemData.Slot or "Chestplate"
		
		if isEquipped then
			local success = false
			-- Safely split routing so Weapons go to the Weapon unequip channel
			if isWeapon then
				success = craftAction:InvokeServer("UnequipWeapon", uniqueId)
			else
				success = craftAction:InvokeServer("UnequipArmor", uniqueId, slotToEquip)
			end
			if success then refreshUI() end
		else
			local success = false
			if isWeapon then
				success = craftAction:InvokeServer("EquipWeapon", uniqueId)
			else
				success = craftAction:InvokeServer("EquipArmor", uniqueId, slotToEquip)
			end
			if success then refreshUI() end
		end
	end)
end

-- // PROCEDURAL SIDEBAR GENERATION \\ --
local worldButtonRefs = {}
for wIndex = 1, 3 do
	local wBtn = Instance.new("TextButton")
	wBtn.Size = UDim2.new(1, 0, 0, 45)
	wBtn.BackgroundColor3 = (wIndex == selectedWorldTab) and Color3.fromRGB(255, 150, 0) or Color3.fromRGB(45, 45, 50)
	wBtn.Text = "WORLD " .. wIndex
	wBtn.TextColor3 = (wIndex == selectedWorldTab) and Color3.fromRGB(20, 20, 20) or Color3.fromRGB(255, 255, 255)
	wBtn.Font = Enum.Font.GothamBlack
	wBtn.TextScaled = true
	wBtn.Parent = worldTabSidebar
	
	local wCorner = Instance.new("UICorner")
	wCorner.CornerRadius = UDim.new(0, 6)
	wCorner.Parent = wBtn
	
	wBtn.Activated:Connect(function()
		selectedWorldTab = wIndex
		for index, btn in ipairs(worldButtonRefs) do
			btn.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
			btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		end
		wBtn.BackgroundColor3 = Color3.fromRGB(255, 150, 0)
		wBtn.TextColor3 = Color3.fromRGB(20, 20, 20)
		
		-- If they click a world tab while looking at Gear, gently swap them over to the Materials tab
		if currentTab ~= "Materials" then
			currentTab = "Materials"
			materialsTab.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
			armorTab.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
			materialsTab.TextColor3 = Color3.fromRGB(255, 255, 255)
			armorTab.TextColor3 = Color3.fromRGB(200, 200, 200)
		end
		refreshUI()
	end)
	table.insert(worldButtonRefs, wBtn)
end


-- // CORE LOGIC \\ --

function refreshUI()
	local data = inventoryAction:InvokeServer("GetData")
	if not data then return end
    
	local activeFilterList = WORLD_MATERIAL_FILTER[selectedWorldTab]
	
	for _, child in ipairs(gridFrame:GetChildren()) do
		if child:IsA("Frame") or child:IsA("TextButton") then child:Destroy() end
	end
    
	if currentTab == "Materials" then
		gridLayout.CellSize = UDim2.new(0, 100, 0, 100) 
		
		-- Filter materials to only show what belongs in the selected World tab
		for matName, amount in pairs(data.Materials) do
			local coreMatName = string.gsub(matName, "Refined_", "")
			if table.find(activeFilterList, coreMatName) then
				renderMaterial(matName, amount)
			end
		end
        
	elseif currentTab == "Armor" then
		-- Gear is universal, so we show everything regardless of what World Tab is highlighted!
		gridLayout.CellSize = UDim2.new(0, 150, 0, 200) 
		
		if data.UnlockedWeapons then
			for uniqueId, itemData in pairs(data.UnlockedWeapons) do
				local isEquipped = (data.EquippedWeapon == uniqueId)
				renderGearCard(uniqueId, itemData, isEquipped)
			end
		end
		
		if data.UnlockedArmor then
			for uniqueId, itemData in pairs(data.UnlockedArmor) do
				local isEquipped = false
				for _, equippedId in pairs(data.EquippedArmor) do
					if equippedId == uniqueId then
						isEquipped = true
						break
					end
				end
				renderGearCard(uniqueId, itemData, isEquipped)
			end
		end
	end
end

-- // EVENT CONNECTIONS \\ --

materialsTab.Activated:Connect(function()
	currentTab = "Materials"
	materialsTab.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
	armorTab.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
	materialsTab.TextColor3 = Color3.fromRGB(255, 255, 255)
	armorTab.TextColor3 = Color3.fromRGB(200, 200, 200)
	refreshUI()
end)

armorTab.Activated:Connect(function()
	currentTab = "Armor"
	armorTab.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
	materialsTab.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
	armorTab.TextColor3 = Color3.fromRGB(255, 255, 255)
	materialsTab.TextColor3 = Color3.fromRGB(200, 200, 200)
	refreshUI()
end)

openBtn.Activated:Connect(function()
	mainFrame.Visible = not mainFrame.Visible
	if mainFrame.Visible then
		closeMenusEvent:Fire("Inventory")
		refreshUI()
	end
end)