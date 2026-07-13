--[[
	================================================================================
	FILE: PetUIController.client.lua
	DESCRIPTION: Manages the Pet and Gacha system interface. Updated to correctly
	             translate universal Pad IDs into tier labels inside the visual grid.
	================================================================================
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local petAction = ReplicatedStorage:WaitForChild("PetAction")
local closeMenusEvent = ReplicatedStorage:WaitForChild("CloseMenusEvent")

-- // TRANSLATION DICTIONARY FOR UNIVERSAL STATE CARDS \\ --
local PAD_DISPLAY_NAMES = {
	Pad_1 = "Tier 1",
	Pad_2 = "Tier 2",
	Pad_3 = "Tier 3",
	Pad_4 = "Tier 4",
	Pad_5 = "Tier 5",
	Pad_6 = "Tier 6",
	Pad_7 = "Tier 7"
}

-- // THE BULLETPROOF CLEANUP \\ --
-- If an old version of this UI already exists, destroy it!
local oldUI = playerGui:FindFirstChild("PetGui")
if oldUI then 
    oldUI:Destroy() 
end

-- // 1. PROCEDURAL UI SETUP \\ --

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "PetGui"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

-- The Unified Sidebar Button
local openBtn = Instance.new("TextButton")
openBtn.Size = UDim2.new(0, 150, 0, 50)
openBtn.Position = UDim2.new(0, 20, 0.5, -120) 
openBtn.AnchorPoint = Vector2.new(0, 0.5)
openBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
openBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
openBtn.Font = Enum.Font.GothamBlack
openBtn.TextScaled = true
openBtn.Text = "PETS"
openBtn.Parent = screenGui

local btnCorner = Instance.new("UICorner")
btnCorner.CornerRadius = UDim.new(0, 8)
btnCorner.Parent = openBtn

-- Main Frame
local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 400, 0, 550) 
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
mainFrame.Visible = false
mainFrame.Parent = screenGui

closeMenusEvent.Event:Connect(function(openedMenu)
    if openedMenu ~= "Pets" then mainFrame.Visible = false end
end)

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 12)
mainCorner.Parent = mainFrame

local layout = Instance.new("UIListLayout")
layout.Parent = mainFrame
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.Padding = UDim.new(0, 10)

local topPadding = Instance.new("UIPadding")
topPadding.Parent = mainFrame
topPadding.PaddingTop = UDim.new(0, 20)

-- Inner Elements
local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(0.9, 0, 0, 40)
titleLabel.BackgroundTransparency = 1
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.Font = Enum.Font.GothamBlack
titleLabel.TextScaled = true
titleLabel.Parent = mainFrame

local rollBtn = Instance.new("TextButton")
rollBtn.Size = UDim2.new(0.9, 0, 0, 60)
rollBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 200) 
rollBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
rollBtn.Font = Enum.Font.GothamBlack
rollBtn.TextScaled = true
rollBtn.Text = "ROLL PET (1 CRYSTAL)"
rollBtn.Parent = mainFrame

local rollCorner = Instance.new("UICorner")
rollCorner.CornerRadius = UDim.new(0, 8)
rollCorner.Parent = rollBtn

local resultLabel = Instance.new("TextLabel")
resultLabel.Size = UDim2.new(0.9, 0, 0, 30)
resultLabel.BackgroundTransparency = 1
resultLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
resultLabel.Font = Enum.Font.GothamBold
resultLabel.TextScaled = true
resultLabel.Text = "..."
resultLabel.Parent = mainFrame

local inventoryFrame = Instance.new("ScrollingFrame")
inventoryFrame.Size = UDim2.new(0.9, 0, 0, 330)
inventoryFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
inventoryFrame.BorderSizePixel = 0
inventoryFrame.ScrollBarThickness = 6
inventoryFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
inventoryFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
inventoryFrame.Parent = mainFrame

local invCorner = Instance.new("UICorner")
invCorner.CornerRadius = UDim.new(0, 8)
invCorner.Parent = inventoryFrame

local grid = Instance.new("UIGridLayout")
grid.Parent = inventoryFrame
grid.CellSize = UDim2.new(0, 100, 0, 100) 
grid.CellPadding = UDim2.new(0, 10, 0, 10)
grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
grid.SortOrder = Enum.SortOrder.Name


-- // 2. CORE LOGIC \\ --

local function refreshUI()
	local success, data = petAction:InvokeServer("GetData")
	if success and data then
		titleLabel.Text = "VOID CRYSTALS: " .. data.Crystals
        
		for _, child in ipairs(inventoryFrame:GetChildren()) do
			if child:IsA("TextButton") then child:Destroy() end
		end
        
		for petId, _ in pairs(data.Unlocked) do
			local isEquipped = table.find(data.Equipped, petId) ~= nil
            
			-- Dynamically parse out components (e.g., "Pad_1_Epic" -> padPart = "Pad_1", rarityPart = "Epic")
			local padPart, rarityPart = string.match(petId, "(Pad_%d+)_(%a+)")
			local visualLabel = petId
			
			if padPart and rarityPart then
				local cleanName = PAD_DISPLAY_NAMES[padPart] or "Unknown Tier"
				visualLabel = cleanName .. "\n" .. rarityPart
			end
            
			local petBtn = Instance.new("TextButton")
			petBtn.Name = petId
			petBtn.Text = visualLabel
			petBtn.Font = Enum.Font.GothamBold
			petBtn.TextScaled = true
			petBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
            
			local pCorner = Instance.new("UICorner")
			pCorner.CornerRadius = UDim.new(0, 8)
			pCorner.Parent = petBtn
            
			if isEquipped then
				petBtn.BackgroundColor3 = Color3.fromRGB(80, 200, 80)
				
				local stroke = Instance.new("UIStroke")
				stroke.Color = Color3.fromRGB(50, 255, 50)
				stroke.Thickness = 2
				stroke.Parent = petBtn
			else
				petBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
			end
			petBtn.Parent = inventoryFrame
            
			petBtn.Activated:Connect(function()
				if isEquipped then
					local s, msg = petAction:InvokeServer("Unequip", petId)
					if s then refreshUI() end
				else
					local s, msg = petAction:InvokeServer("Equip", petId)
					if s then 
						refreshUI() 
					else
						resultLabel.Text = msg 
						resultLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
					end
				end
			end)
		end
	else
		titleLabel.Text = "LOADING DATA..."
	end
end

-- // 3. EVENT CONNECTIONS \\ --

openBtn.Activated:Connect(function()
    mainFrame.Visible = not mainFrame.Visible
    if mainFrame.Visible then
        closeMenusEvent:Fire("Pets") 
        refreshUI()
        resultLabel.Text = "Equip up to 2 pets!"
        resultLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    end
end)

local isRolling = false

rollBtn.Activated:Connect(function()
	if isRolling then return end
	isRolling = true
    
	resultLabel.Text = "Rolling..."
	resultLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
    
	local success, result = petAction:InvokeServer("Roll")
    
	if success then
		resultLabel.Text = "You got: " .. result.DisplayName .. "!"
		if result.Rarity == "Epic" then
			resultLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
		elseif result.Rarity == "Rare" then
			resultLabel.TextColor3 = Color3.fromRGB(50, 150, 255)
		else
			resultLabel.TextColor3 = Color3.fromRGB(150, 255, 150)
		end
	else
		resultLabel.Text = result 
		resultLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
	end
    
	refreshUI() 
	task.wait(0.5) 
	isRolling = false
end)