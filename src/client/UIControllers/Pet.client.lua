--[[
	================================================================================
	FILE: PetUIController.client.lua
	DESCRIPTION: Manages the Pet and Gacha system interface. Handles procedural 
	             UI generation, inventory grid formatting, equipping/unequipping 
	             logic, and the client-side display of the "Roll" mechanics.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- // ENVIRONMENT VARIABLES \\ --
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- // NETWORKING \\ --
-- Uses InvokeServer so the client can securely wait for the server's Gacha 
-- math to finish before playing the roll animation or showing the result.
local petAction = ReplicatedStorage:WaitForChild("PetAction")

-- // UI REFERENCES \\ --
local petGui = playerGui:WaitForChild("PetGui")
local openBtn = petGui:WaitForChild("OpenBtn")
local mainFrame = petGui:WaitForChild("MainFrame")

local titleLabel = mainFrame:WaitForChild("TitleLabel")
local rollBtn = mainFrame:WaitForChild("RollBtn")
local resultLabel = mainFrame:WaitForChild("ResultLabel")
local inventoryFrame = mainFrame:WaitForChild("InventoryFrame")


-- // UI INITIALIZATION & FORMATTING \\ --

--[[
	Auto-formats the core UI components dynamically.
	Defining this via script ensures that the UI scales perfectly and the Z-Index / 
	LayoutOrders remain strict, preventing broken interfaces across different devices.
]]
openBtn.Size = UDim2.new(0, 100, 0, 50)
openBtn.Position = UDim2.new(0, 20, 0.5, 0)
openBtn.Text = "Pets"
openBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 200) -- Gacha Purple Theme
openBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
openBtn.Font = Enum.Font.GothamBold
openBtn.TextScaled = true

-- Main Frame Constraints
mainFrame.Size = UDim2.new(0, 380, 0, 500) 
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
mainFrame.BorderSizePixel = 2

-- Vertical constraints to stack the title, roll button, and inventory neatly
local layout = mainFrame:FindFirstChild("UIListLayout") or Instance.new("UIListLayout")
layout.Parent = mainFrame
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.Padding = UDim.new(0, 10)

local topPadding = Instance.new("UIPadding")
topPadding.Parent = mainFrame
topPadding.PaddingTop = UDim.new(0, 15)

-- Configuration table for procedural element generation
local elements = {
	{ UI = titleLabel,     Order = 1, Height = 30,  Color = Color3.fromRGB(35, 35, 40) },
	{ UI = rollBtn,        Order = 2, Height = 60,  Color = Color3.fromRGB(150, 50, 200), Text = "Roll Pet (1 Crystal)" },
	{ UI = resultLabel,    Order = 3, Height = 30,  Color = Color3.fromRGB(35, 35, 40), Text = "..." },
	{ UI = inventoryFrame, Order = 4, Height = 320, Color = Color3.fromRGB(25, 25, 30) },
}

-- Apply properties from the configuration table
for _, data in ipairs(elements) do
	local el = data.UI
	el.LayoutOrder = data.Order
	el.Size = UDim2.new(0.9, 0, 0, data.Height)
	el.BackgroundColor3 = data.Color
	if el:IsA("TextLabel") or el:IsA("TextButton") then
		el.TextColor3 = Color3.fromRGB(255, 255, 255)
		el.TextScaled = true
		el.Font = Enum.Font.GothamBold
		if data.Text then el.Text = data.Text end
	end
end

-- Inventory Grid Constraints
inventoryFrame.CanvasSize = UDim2.new(0, 0, 2, 0)
inventoryFrame.ScrollBarThickness = 6
local grid = inventoryFrame:FindFirstChild("UIGridLayout") or Instance.new("UIGridLayout")
grid.Parent = inventoryFrame
grid.CellSize = UDim2.new(0, 100, 0, 100) 
grid.CellPadding = UDim2.new(0, 10, 0, 10)
grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
grid.SortOrder = Enum.SortOrder.Name


-- // CORE LOGIC \\ --

--[[
	Synchronizes the local UI with the server's authoritative data.
	Called whenever the menu opens, or immediately after a successful roll/equip action.
]]
local function refreshUI()
	local success, data = petAction:InvokeServer("GetData")
	if success and data then
		-- Update currency display
		titleLabel.Text = "Void Crystals: " .. data.Crystals
        
		-- 1. Memory Cleanup: Wipe existing buttons to prevent stacking duplicates
		for _, child in ipairs(inventoryFrame:GetChildren()) do
			if child:IsA("TextButton") then child:Destroy() end
		end
        
		-- 2. Procedural Inventory Generation
		for petId, _ in pairs(data.Unlocked) do
			local isEquipped = table.find(data.Equipped, petId) ~= nil
            
			local petBtn = Instance.new("TextButton")
			petBtn.Name = petId
			
			-- String formatting: Converts raw data (e.g., "Dragon_Epic") into 
			-- a clean, multi-line display ("Dragon \n Epic") for the UI button.
			petBtn.Text = string.gsub(petId, "_", "\n") 
			petBtn.Font = Enum.Font.GothamBold
			petBtn.TextScaled = true
			petBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
            
			-- Apply styling based on active equipment state
			if isEquipped then
				petBtn.BackgroundColor3 = Color3.fromRGB(80, 200, 80)
				petBtn.BorderSizePixel = 3
			else
				petBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
				petBtn.BorderSizePixel = 0
			end
			petBtn.Parent = inventoryFrame
            
			-- 3. Bind interaction logic
			petBtn.Activated:Connect(function()
				if isEquipped then
					local s, msg = petAction:InvokeServer("Unequip", petId)
					if s then refreshUI() end
				else
					local s, msg = petAction:InvokeServer("Equip", petId)
					if s then 
						refreshUI() 
					else
						-- Handles server-side rejection (e.g., trying to equip 3 pets)
						resultLabel.Text = msg 
						resultLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
					end
				end
			end)
		end
	else
		-- Fallback if the server data is delayed or fails to replicate
		titleLabel.Text = "Loading data..."
	end
end


-- // EVENT CONNECTIONS \\ --

-- Toggle Menu Visibility
openBtn.Activated:Connect(function()
	mainFrame.Visible = not mainFrame.Visible
	
	-- Only request data from the server when the menu is actively opened
	if mainFrame.Visible then
		refreshUI()
		resultLabel.Text = "Equip up to 2 pets!"
		resultLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	end
end)

-- DEBOUNCE: Prevents players from spamming the roll button and overloading the server
local isRolling = false

rollBtn.Activated:Connect(function()
	if isRolling then return end
	isRolling = true
    
	-- Immediate local feedback
	resultLabel.Text = "Rolling..."
	resultLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
    
	-- Wait for the server to perform the Gacha RNG math
	local success, result = petAction:InvokeServer("Roll")
    
	if success then
		resultLabel.Text = "You got: " .. result.DisplayName .. "!"
        
		-- Dynamic rarity coloring
		if result.Rarity == "Epic" then
			resultLabel.TextColor3 = Color3.fromRGB(255, 215, 0) -- Gold
		elseif result.Rarity == "Rare" then
			resultLabel.TextColor3 = Color3.fromRGB(50, 150, 255) -- Blue
		else
			resultLabel.TextColor3 = Color3.fromRGB(150, 255, 150) -- Green
		end
	else
		-- Handle failure (e.g., "Not enough Void Crystals!")
		resultLabel.Text = result 
		resultLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
	end
    
	-- Rebuild the inventory to visually include the new pet
	refreshUI() 
	
	-- Cooldown before allowing the next roll
	task.wait(0.5) 
	isRolling = false
end)