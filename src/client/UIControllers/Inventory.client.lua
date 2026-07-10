--[[
	================================================================================
	FILE: InventoryController.client.lua
	DESCRIPTION: Manages the Player's personal Inventory menu. Displays owned 
	             materials and procedurally generates stat cards for RNG-forged 
	             gear, allowing the player to equip their custom loadouts.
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

-- // UI REFERENCES \\ --
local inventoryGui = playerGui:WaitForChild("InventoryGui")
local openBtn = inventoryGui:WaitForChild("OpenInvBtn")
local mainFrame = inventoryGui:WaitForChild("MainFrame")
local gridFrame = mainFrame:WaitForChild("MaterialGrid")
local tabContainer = mainFrame:WaitForChild("TabContainer")

local materialsTab = tabContainer:WaitForChild("MaterialsTab")
local armorTab = tabContainer:WaitForChild("ArmorTab")

local currentTab = "Materials"


-- // UI INITIALIZATION \\ --

openBtn.AnchorPoint = Vector2.new(0, 0.5)
openBtn.Position = UDim2.new(0, 20, 0.5, -60)
openBtn.Size = UDim2.new(0, 150, 0, 50)
openBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
openBtn.Font = Enum.Font.GothamBlack
openBtn.Text = "INVENTORY"
openBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
openBtn.TextScaled = true
openBtn.BorderSizePixel = 0

mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
mainFrame.Size = UDim2.new(0, 550, 0, 600)
mainFrame.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
mainFrame.BorderSizePixel = 0
mainFrame.Visible = false 

local mainCorner = mainFrame:FindFirstChild("UICorner")
if not mainCorner then
	mainCorner = Instance.new("UICorner")
	mainCorner.Parent = mainFrame
end
mainCorner.CornerRadius = UDim.new(0, 12)

tabContainer.Size = UDim2.new(1, 0, 0, 50)
tabContainer.Position = UDim2.new(0, 0, 0, 0)
tabContainer.BackgroundTransparency = 1
tabContainer.BorderSizePixel = 0

materialsTab.Size = UDim2.new(0.5, 0, 1, 0)
materialsTab.Position = UDim2.new(0, 0, 0, 0)
materialsTab.BackgroundColor3 = Color3.fromRGB(45, 45, 50) 
materialsTab.Text = "MATERIALS"
materialsTab.TextColor3 = Color3.fromRGB(255, 255, 255)
materialsTab.Font = Enum.Font.GothamBold
materialsTab.TextScaled = true
materialsTab.BorderSizePixel = 0

armorTab.Size = UDim2.new(0.5, 0, 1, 0)
armorTab.Position = UDim2.new(0.5, 0, 0, 0)
armorTab.BackgroundColor3 = Color3.fromRGB(35, 35, 40) 
armorTab.Text = "GEAR & WEAPONS"
armorTab.TextColor3 = Color3.fromRGB(200, 200, 200)
armorTab.Font = Enum.Font.GothamBold
armorTab.TextScaled = true
armorTab.BorderSizePixel = 0

gridFrame.Size = UDim2.new(1, -20, 1, -70) 
gridFrame.Position = UDim2.new(0, 10, 0, 60) 
gridFrame.BackgroundTransparency = 1
gridFrame.BorderSizePixel = 0

local corner = openBtn:FindFirstChild("UICorner")
if not corner then
	corner = Instance.new("UICorner")
	corner.Parent = openBtn
end
corner.CornerRadius = UDim.new(0, 8)

-- // UI LAYOUT SETUP \\ --
local gridLayout = gridFrame:FindFirstChild("UIGridLayout")
if not gridLayout then
	gridLayout = Instance.new("UIGridLayout")
	gridLayout.CellPadding = UDim2.new(0, 10, 0, 10)
	gridLayout.Parent = gridFrame
end


-- // PROCEDURAL BUILDERS \\ --

local refreshUI

local function renderMaterial(matName, amount)
	if amount <= 0 then return end

	local frame = Instance.new("Frame")
	frame.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
	frame.Parent = gridFrame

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
	stats.Text = "HP: +" .. (itemData.HealthBoost or 0) .. "\nDMG: +" .. (itemData.DamageBoost or 0) .. "\nSTM: +" .. (itemData.StaminaBoost or 0)
	stats.TextColor3 = Color3.fromRGB(150, 255, 150)
	stats.Font = Enum.Font.GothamSemibold
	stats.TextScaled = true
	stats.Parent = frame

	local equipBtn = Instance.new("TextButton")
	equipBtn.Size = UDim2.new(0.8, 0, 0.25, 0)
	equipBtn.Position = UDim2.new(0.1, 0, 0.7, 0)
	
	-- Change the button color and text if they are currently wearing it
	if isEquipped then
		equipBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50) -- Red for Unequip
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
		local slotToEquip = itemData.Slot or "Chestplate"
		
		-- Toggle between Equipping and Unequipping based on the current state
		if isEquipped then
			local success, msg = craftAction:InvokeServer("UnequipArmor", uniqueId, slotToEquip)
			if success then
				refreshUI() -- Reload the UI instantly to turn the button back to Equip
			end
		else
			local success, msg = craftAction:InvokeServer("EquipArmor", uniqueId, slotToEquip)
			if success then
				refreshUI() -- Reload the UI instantly to turn the button red
			end
		end
	end)
end


-- // CORE LOGIC \\ --

function refreshUI()
	local data = inventoryAction:InvokeServer("GetData")
	if not data then return end
    
	for _, child in ipairs(gridFrame:GetChildren()) do
		if child:IsA("Frame") or child:IsA("TextButton") then child:Destroy() end
	end
    
	if currentTab == "Materials" then
		gridLayout.CellSize = UDim2.new(0, 100, 0, 100) 
		for matName, amount in pairs(data.Materials) do
			renderMaterial(matName, amount)
		end
        
	elseif currentTab == "Armor" then
		gridLayout.CellSize = UDim2.new(0, 150, 0, 200) 
		
		if data.UnlockedWeapons then
			for uniqueId, itemData in pairs(data.UnlockedWeapons) do
				-- Check if this specific weapon is equipped
				local isEquipped = (data.EquippedWeapon == uniqueId)
				renderGearCard(uniqueId, itemData, isEquipped)
			end
		end
		
		if data.UnlockedArmor then
			for uniqueId, itemData in pairs(data.UnlockedArmor) do
				-- Loop through all 4 armor slots to see if they are wearing this piece
				local isEquipped = false
				for slotName, equippedId in pairs(data.EquippedArmor) do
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
	refreshUI()
end)

armorTab.Activated:Connect(function()
	currentTab = "Armor"
	refreshUI()
end)

openBtn.Activated:Connect(function()
	mainFrame.Visible = not mainFrame.Visible
	if mainFrame.Visible then
		refreshUI()
	end
end)