-- [[
-- 	================================================================================
-- 	FILE: BlacksmithController.client.lua
-- 	DESCRIPTION: Manages the Blacksmith NPC interactions for the Advanced Forge.
-- 	             Upgraded with left-hand side tabs to allow players to view, forge,
-- 	             and refine materials from World 1, World 2, or World 3 seamlessly!
-- 	================================================================================
-- ]]

-- // DEPENDENCIES \\ --
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")

-- // ENVIRONMENT VARIABLES \\ --
local player = Players.LocalPlayer
local mouse = player:GetMouse()
local playerGui = player:WaitForChild("PlayerGui")

-- // NETWORKING & SYSTEM INTERACTION \\ --
local advancedCraft = ReplicatedStorage:WaitForChild("AdvancedCraftAction")
local inventoryAction = ReplicatedStorage:WaitForChild("InventoryAction") 
local closeMenusEvent = ReplicatedStorage:WaitForChild("CloseMenusEvent")
local CraftingDictionary = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CraftingDictionary"))

-- // NPC REFERENCE \\ --
local blacksmithNPC = Workspace:WaitForChild("BlacksmithNPC")
local prompt = blacksmithNPC:WaitForChild("ProximityPrompt", 10) 

-- // STATE TRACKING \\ --
local currentTab = "Forge"
local selectedWorldTab = 1 -- NEW: Tracks which world tab on the left side is active
local currentForgeRecipe = {} 

-- Dimension Filtering Dictionary
local WORLD_MATERIAL_FILTER = {
	[1] = { "Coal", "Iron", "Gold", "Emerald", "Ruby", "Sapphire", "Diamond" },
	[2] = { "Brimstone", "Obsidian", "Hellfire Alloy", "Cursed Topaz", "Bloodstone", "Soul Quartz", "Infernal Core" },
	[3] = { "Meteor Scrap", "Titanium", "Dark Matter", "Plasma Emerald", "Quantum Ruby", "Nebula Crystal", "Nova Core" }
}

-- // THE BULLETPROOF CLEANUP \\ --
-- If an old version of this UI already exists, destroy it!
local oldUI = playerGui:FindFirstChild("CraftingGui")
if oldUI then 
    oldUI:Destroy() 
end

-- // PROCEDURAL UI SETUP \\ --
local gui = Instance.new("ScreenGui")
gui.Name = "CraftingGui"
gui.ResetOnSpawn = false
gui.Parent = playerGui

-- Expanded width from 450 to 580 to comfortably make room for the left side tabs
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 580, 0, 550)
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
mainFrame.Visible = false
mainFrame.Parent = gui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 12)
mainCorner.Parent = mainFrame

-- Left Side World Tab Container
local worldTabSidebar = Instance.new("Frame")
worldTabSidebar.Name = "WorldTabSidebar"
worldTabSidebar.Size = UDim2.new(0, 120, 1, -40)
worldTabSidebar.Position = UDim2.new(0, 10, 0, 40)
worldTabSidebar.BackgroundTransparency = 1
worldTabSidebar.Parent = mainFrame

local sidebarLayout = Instance.new("UIListLayout")
sidebarLayout.Padding = UDim.new(0, 10)
sidebarLayout.Parent = worldTabSidebar

-- Header Close Button (Spans the entire frame width)
local closeBtn = Instance.new("TextButton")
closeBtn.Name = "CloseBtn"
closeBtn.Size = UDim2.new(1, 0, 0, 40)
closeBtn.Text = "Leave Anvil"
closeBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Parent = mainFrame

-- Top Horizontal Tab Container (Shifted right to account for the sidebar)
local tabContainer = Instance.new("Frame")
tabContainer.Name = "TabContainer"
tabContainer.Size = UDim2.new(1, -140, 0, 40)
tabContainer.Position = UDim2.new(0, 140, 0, 40)
tabContainer.BackgroundTransparency = 1
tabContainer.BorderSizePixel = 0
tabContainer.Parent = mainFrame

local forgeTab = Instance.new("TextButton")
forgeTab.Name = "ForgeTab"
forgeTab.Size = UDim2.new(0.5, 0, 1, 0)
forgeTab.BackgroundColor3 = Color3.fromRGB(45, 45, 50) 
forgeTab.Text = "FORGE"
forgeTab.TextColor3 = Color3.fromRGB(255, 255, 255)
forgeTab.Font = Enum.Font.GothamBold
forgeTab.TextScaled = true
forgeTab.BorderSizePixel = 0
forgeTab.Parent = tabContainer

local refineTab = Instance.new("TextButton")
refineTab.Name = "RefineTab"
refineTab.Size = UDim2.new(0.5, 0, 1, 0)
refineTab.Position = UDim2.new(0.5, 0, 0, 0)
refineTab.BackgroundColor3 = Color3.fromRGB(35, 35, 40) 
refineTab.Text = "REFINE"
refineTab.TextColor3 = Color3.fromRGB(200, 200, 200)
refineTab.Font = Enum.Font.GothamBold
refineTab.TextScaled = true
refineTab.BorderSizePixel = 0
refineTab.Parent = tabContainer

-- Scrolling Content Window (Shifted right to account for the sidebar)
local craftingList = Instance.new("ScrollingFrame")
craftingList.Name = "CraftingList"
craftingList.Size = UDim2.new(1, -150, 1, -90)
craftingList.Position = UDim2.new(0, 140, 0, 80)
craftingList.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
craftingList.BorderSizePixel = 0
craftingList.CanvasSize = UDim2.new(0, 0, 0, 0) 
craftingList.AutomaticCanvasSize = Enum.AutomaticSize.Y
craftingList.ScrollBarThickness = 6
craftingList.Parent = mainFrame

local listLayout = Instance.new("UIListLayout")
listLayout.Parent = craftingList
listLayout.Padding = UDim.new(0, 10)
listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center

local listPadding = Instance.new("UIPadding")
listPadding.PaddingTop = UDim.new(0, 10)
listPadding.Parent = craftingList


-- // MENU TOGGLE SYNC \\ --
closeMenusEvent.Event:Connect(function(openedMenuName)
	if openedMenuName ~= "Crafting" then
		mainFrame.Visible = false
	end
end)


-- // PROCEDURAL BUILDERS \\ --
local function createSlider(matName, maxAmount)
	if maxAmount <= 0 then return end
	currentForgeRecipe[matName] = 0

	local container = Instance.new("Frame")
	container.Size = UDim2.new(0.9, 0, 0, 60)
	container.BackgroundTransparency = 1
	container.Parent = craftingList

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(0.4, 0, 0.4, 0)
	title.BackgroundTransparency = 1
	title.Text = matName
	title.TextColor3 = Color3.fromRGB(200, 200, 200)
	title.Font = Enum.Font.GothamBold
	title.TextScaled = true
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = container

	local countDisplay = Instance.new("TextLabel")
	countDisplay.Size = UDim2.new(0.6, 0, 0.4, 0)
	countDisplay.Position = UDim2.new(0.4, 0, 0, 0)
	countDisplay.BackgroundTransparency = 1
	countDisplay.Text = "0 / " .. maxAmount
	countDisplay.TextColor3 = Color3.fromRGB(255, 215, 0)
	countDisplay.Font = Enum.Font.GothamBlack
	countDisplay.TextScaled = true
	countDisplay.TextXAlignment = Enum.TextXAlignment.Right
	countDisplay.Parent = container

	local sliderTrack = Instance.new("Frame")
	sliderTrack.Size = UDim2.new(1, 0, 0.2, 0)
	sliderTrack.Position = UDim2.new(0, 0, 0.6, 0)
	sliderTrack.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
	sliderTrack.BorderSizePixel = 0
	sliderTrack.Parent = container
	
	local trackCorner = Instance.new("UICorner")
	trackCorner.CornerRadius = UDim.new(0.5, 0)
	trackCorner.Parent = sliderTrack

	local sliderFill = Instance.new("Frame")
	sliderFill.Size = UDim2.new(0, 0, 1, 0)
	sliderFill.BackgroundColor3 = Color3.fromRGB(255, 150, 0) 
	sliderFill.BorderSizePixel = 0
	sliderFill.Parent = sliderTrack
	
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0.5, 0)
	fillCorner.Parent = sliderFill

	local dragButton = Instance.new("TextButton")
	dragButton.Size = UDim2.new(1, 0, 3, 0)
	dragButton.Position = UDim2.new(0, 0, -1, 0)
	dragButton.BackgroundTransparency = 1
	dragButton.Text = ""
	dragButton.Parent = sliderTrack

	local isDragging = false

	local function updateSlider()
		if not isDragging then return end
		local relativeX = mouse.X - sliderTrack.AbsolutePosition.X
		local percentage = math.clamp(relativeX / sliderTrack.AbsoluteSize.X, 0, 1)
		
		sliderFill.Size = UDim2.new(percentage, 0, 1, 0)
		
		local selectedAmount = math.floor(percentage * maxAmount)
		currentForgeRecipe[matName] = selectedAmount
		countDisplay.Text = selectedAmount .. " / " .. maxAmount

		if _G.UpdateForgePrediction then _G.UpdateForgePrediction() end
	end

	dragButton.MouseButton1Down:Connect(function()
		isDragging = true
		updateSlider()
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			isDragging = false
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			updateSlider()
		end
	end)
end

local function createRefineButton(matName, amount)
	if amount <= 0 then return end 

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(0.95, 0, 0, 60)
	frame.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
	frame.Parent = craftingList
	
	local frameCorner = Instance.new("UICorner")
	frameCorner.CornerRadius = UDim.new(0, 8)
	frameCorner.Parent = frame

	local info = Instance.new("TextLabel")
	info.Size = UDim2.new(0.6, 0, 1, 0)
	info.Position = UDim2.new(0.05, 0, 0, 0)
	info.BackgroundTransparency = 1
	info.Text = matName .. " (Owned: " .. amount .. ")\nCost: 10 = 1 Refined"
	info.TextColor3 = Color3.fromRGB(255, 255, 255)
	info.Font = Enum.Font.GothamBold
	info.TextXAlignment = Enum.TextXAlignment.Left
	info.TextScaled = true
	info.Parent = frame

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0.3, 0, 0.7, 0)
	btn.Position = UDim2.new(0.65, 0, 0.15, 0)
	btn.BackgroundColor3 = Color3.fromRGB(50, 150, 255) 
	btn.Text = "Refine"
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.GothamBlack
	btn.TextScaled = true
	btn.Parent = frame
	
	local btnCorner = Instance.new("UICorner")
	btnCorner.CornerRadius = UDim.new(0, 6)
	btnCorner.Parent = btn

	btn.Activated:Connect(function()
		if amount < 10 then
			btn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
			btn.Text = "Need 10!"
			task.wait(1)
			btn.Text = "Refine"
			btn.BackgroundColor3 = Color3.fromRGB(50, 150, 255)
			return
		end
		
		btn.Text = "..."
		local payload = { Material = matName, Amount = 10 }
		local success, msg = advancedCraft:InvokeServer("Refine", payload)
		
		if success then
			btn.BackgroundColor3 = Color3.fromRGB(50, 200, 50)
			btn.Text = "Success!"
			task.wait(0.5)
			refreshBlacksmithUI() 
		else
			btn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
			btn.Text = "Failed"
			task.wait(1)
			btn.Text = "Refine"
			btn.BackgroundColor3 = Color3.fromRGB(50, 150, 255)
		end
	end)
end


-- // CORE LOGIC \\ --
function refreshBlacksmithUI()
	local data = inventoryAction:InvokeServer("GetData")
	if not data then return end
	
	-- Read the material array from our left-side active tab filter selection
	local activeFilterList = WORLD_MATERIAL_FILTER[selectedWorldTab]
	
	for _, child in ipairs(craftingList:GetChildren()) do
		if child:IsA("Frame") or child:IsA("TextButton") then child:Destroy() end
	end
	
	if currentTab == "Forge" then
		currentForgeRecipe = {}
		
		-- // THE PREDICTION TRACKER \\ --
		local predictionContainer = Instance.new("Frame")
		predictionContainer.Size = UDim2.new(0.95, 0, 0, 70)
		predictionContainer.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
		predictionContainer.BorderSizePixel = 0
		predictionContainer.Parent = craftingList
		
		local predCorner = Instance.new("UICorner")
		predCorner.CornerRadius = UDim.new(0, 8)
		predCorner.Parent = predictionContainer

		local predictionLabel = Instance.new("TextLabel")
		predictionLabel.Size = UDim2.new(1, 0, 1, 0)
		predictionLabel.BackgroundTransparency = 1
		predictionLabel.Text = "Add materials to calculate odds..."
		predictionLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
		predictionLabel.Font = Enum.Font.GothamSemibold
		predictionLabel.TextScaled = true
		predictionLabel.Parent = predictionContainer

		local function updatePredictionUI()
			local totalItems = 0
			local totalStability = 0

			for matName, amount in pairs(currentForgeRecipe) do
				if amount > 0 then
					local isRefined = string.match(matName, "Refined_")
					local coreMaterial = string.gsub(matName, "Refined_", "")
					local matData = CraftingDictionary.Materials[coreMaterial]

					if matData then
						local stabMult = isRefined and CraftingDictionary.REFINED_MULTIPLIER.StabilityBoost or 1
						totalStability += (matData.Stability * stabMult * amount)
						totalItems += amount
					end
				end
			end

			if totalItems == 0 then
				predictionLabel.Text = "Add materials to calculate odds..."
				predictionLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
				return
			end

			local averageStability = totalStability / totalItems
			local minRoll = math.clamp(averageStability * 0.5, 0.1, 1.2)
			local maxRoll = math.clamp(1.0 + (1.0 - averageStability), 1.1, 2.5)

			if averageStability < 0.4 then
				predictionLabel.TextColor3 = Color3.fromRGB(255, 100, 100) 
			elseif averageStability > 0.8 then
				predictionLabel.TextColor3 = Color3.fromRGB(100, 255, 100) 
			else
				predictionLabel.TextColor3 = Color3.fromRGB(255, 200, 50)  
			end

			predictionLabel.Text = string.format("Expected Quality Range:\n%.2fx — %.2fx", minRoll, maxRoll)
		end

		_G.UpdateForgePrediction = updatePredictionUI

		-- Build Sliders matching the chosen sidebar tab filter
		for matName, amount in pairs(data.Materials) do
			local coreMatName = string.gsub(matName, "Refined_", "")
			if table.find(activeFilterList, coreMatName) then
				createSlider(matName, amount)
			end
		end
		
		-- 2. Build Slot Selector
		local selectedArmorSlot = "Helmet" 
		
		local slotContainer = Instance.new("Frame")
		slotContainer.Size = UDim2.new(0.95, 0, 0, 40)
		slotContainer.BackgroundTransparency = 1
		slotContainer.Parent = craftingList
		
		local slots = {"Helmet", "Chestplate", "Leggings", "Boots"}
		local slotButtons = {}
		
		for i, slotName in ipairs(slots) do
			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(0.23, 0, 1, 0)
			btn.Position = UDim2.new((i-1) * 0.25, 0, 0, 0) 
			btn.BackgroundColor3 = (slotName == selectedArmorSlot) and Color3.fromRGB(50, 150, 255) or Color3.fromRGB(40, 40, 45)
			btn.Text = slotName
			btn.TextColor3 = Color3.fromRGB(255, 255, 255)
			btn.Font = Enum.Font.GothamBold
			btn.TextScaled = true
			btn.Parent = slotContainer
			
			local sCorner = Instance.new("UICorner")
			sCorner.CornerRadius = UDim.new(0, 6)
			sCorner.Parent = btn
			
			btn.Activated:Connect(function()
				selectedArmorSlot = slotName
				for _, otherBtn in ipairs(slotButtons) do
					otherBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
				end
				btn.BackgroundColor3 = Color3.fromRGB(50, 150, 255)
			end)
			table.insert(slotButtons, btn)
		end

		-- 3. Build Forge Buttons
		local buttonContainer = Instance.new("Frame")
		buttonContainer.Size = UDim2.new(0.95, 0, 0, 60)
		buttonContainer.BackgroundTransparency = 1
		buttonContainer.Parent = craftingList

		local forgeArmorBtn = Instance.new("TextButton")
		forgeArmorBtn.Size = UDim2.new(0.48, 0, 1, 0)
		forgeArmorBtn.BackgroundColor3 = Color3.fromRGB(255, 100, 50)
		forgeArmorBtn.Text = "FORGE ARMOR"
		forgeArmorBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		forgeArmorBtn.Font = Enum.Font.GothamBlack
		forgeArmorBtn.TextScaled = true
		forgeArmorBtn.Parent = buttonContainer
		
		local faCorner = Instance.new("UICorner")
		faCorner.CornerRadius = UDim.new(0, 8)
		faCorner.Parent = forgeArmorBtn

		local forgeWeaponBtn = Instance.new("TextButton")
		forgeWeaponBtn.Size = UDim2.new(0.48, 0, 1, 0)
		forgeWeaponBtn.Position = UDim2.new(0.52, 0, 0, 0)
		forgeWeaponBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50) 
		forgeWeaponBtn.Text = "FORGE WEAPON"
		forgeWeaponBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		forgeWeaponBtn.Font = Enum.Font.GothamBlack
		forgeWeaponBtn.TextScaled = true
		forgeWeaponBtn.Parent = buttonContainer
		
		local fwCorner = Instance.new("UICorner")
		fwCorner.CornerRadius = UDim.new(0, 8)
		fwCorner.Parent = forgeWeaponBtn
		
		local function handleForge(category, btn, defaultColor)
			local totalMats = 0
			for _, amount in pairs(currentForgeRecipe) do totalMats += amount end
			
			local minReq = CraftingDictionary.MINIMUM_FORGE_AMOUNT or 20
			if totalMats < minReq then
				btn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
				btn.Text = "Need " .. minReq .. "+ Mats!"
				task.wait(1.5)
				btn.BackgroundColor3 = defaultColor
				btn.Text = "FORGE " .. string.upper(category)
				return
			end

			local activeSlot = (category == "Weapon") and "Weapon" or selectedArmorSlot
			local payload = { Category = category, Slot = activeSlot, Materials = currentForgeRecipe }
			
			local success, result = advancedCraft:InvokeServer("Forge", payload)

			if success then
				btn.BackgroundColor3 = Color3.fromRGB(50, 200, 50)
				btn.Text = "FORGED! Quality: " .. result.QualityRoll
				task.wait(1.5)
				refreshBlacksmithUI()
			else
				btn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
				btn.Text = result or "Failed!"
				task.wait(1.5)
				btn.BackgroundColor3 = defaultColor
				btn.Text = "FORGE " .. string.upper(category)
			end
		end

		forgeArmorBtn.Activated:Connect(function() handleForge("Armor", forgeArmorBtn, Color3.fromRGB(255, 100, 50)) end)
		forgeWeaponBtn.Activated:Connect(function() handleForge("Weapon", forgeWeaponBtn, Color3.fromRGB(200, 50, 50)) end)
		
	elseif currentTab == "Refine" then
		for matName, amount in pairs(data.Materials) do
			if not string.match(matName, "Refined_") and table.find(activeFilterList, matName) then
				createRefineButton(matName, amount)
			end
		end
	end
end

-- // NEW: PROCEDURAL SIDEBAR GENERATION \\ --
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
		refreshBlacksmithUI()
	end)
	table.insert(worldButtonRefs, wBtn)
end


-- // EVENT CONNECTIONS \\ --
forgeTab.Activated:Connect(function()
	currentTab = "Forge"
	refreshBlacksmithUI()
end)

refineTab.Activated:Connect(function()
	currentTab = "Refine"
	refreshBlacksmithUI()
end)

if prompt then
	prompt.Triggered:Connect(function(triggeringPlayer)
		if triggeringPlayer == player then
			mainFrame.Visible = true
			closeMenusEvent:Fire("Crafting")
			refreshBlacksmithUI() 
		end
	end)
end

closeBtn.Activated:Connect(function()
	mainFrame.Visible = false
end)