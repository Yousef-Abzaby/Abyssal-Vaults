--[[
	================================================================================
	FILE: BlacksmithController.client.lua
	DESCRIPTION: Manages the client-side interactions for the Blacksmith Forge.
	             Handles proximity prompt detection, procedural UI generation for 
	             craftable items, and two-way communication with the server to 
	             verify crafting transactions.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

-- // ENVIRONMENT VARIABLES \\ --
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- // UI REFERENCES \\ --
local gui = playerGui:WaitForChild("CraftingGui")
local mainFrame = gui:WaitForChild("MainFrame")
local closeBtn = mainFrame:WaitForChild("CloseBtn")
local craftingList = mainFrame:WaitForChild("CraftingList")

-- // WORLD REFERENCES \\ --
-- Grabs the physical NPC from the workspace to bind the interaction prompt
local blacksmithNPC = Workspace:WaitForChild("BlacksmithNPC")
local prompt = blacksmithNPC:WaitForChild("ProximityPrompt", 10) 

-- // NETWORKING \\ --
-- We use a RemoteFunction (InvokeServer) instead of a RemoteEvent because the client 
-- needs to wait for the server to calculate if the player actually has enough 
-- materials before updating the UI button to green or red.
local craftAction = ReplicatedStorage:WaitForChild("CraftAction")

-- // CONSTANTS & ECONOMY DATA \\ --
-- These must perfectly mirror the server's economy data to ensure the UI displays 
-- the correct costs before the player attempts to buy them.
local ARMOR_COSTS = {
	Helmet = 5,
	Chestplate = 8,
	Leggings = 7,
	Boots = 4
}
local MATERIALS = {"Coal", "Iron", "Gold", "Emerald", "Ruby", "Sapphire", "Diamond"}


-- // UI INITIALIZATION & FORMATTING \\ --

--[[
	Auto-formats the core UI constraints upon script load. 
	This guarantees the menu will always render perfectly centered and sized, 
	even if you accidentally dragged it off-screen or resized it while working in Studio.
]]
mainFrame.Size = UDim2.new(0, 400, 0, 500)
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(35, 35, 40)

closeBtn.Size = UDim2.new(1, 0, 0, 40)
closeBtn.Text = "Close Forge"
closeBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBold

craftingList.Size = UDim2.new(1, 0, 1, -40)
craftingList.Position = UDim2.new(0, 0, 0, 40)
craftingList.BackgroundTransparency = 1

-- AutomaticSize allows the ScrollingFrame to infinitely expand downwards 
-- based on how many items we procedurally inject into it.
craftingList.CanvasSize = UDim2.new(0, 0, 0, 0) 
craftingList.AutomaticCanvasSize = Enum.AutomaticSize.Y

local listLayout = Instance.new("UIListLayout")
listLayout.Parent = craftingList
listLayout.Padding = UDim.new(0, 5)
listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center


-- // CORE LOGIC \\ --

--[[
	Procedurally generates the entire shop inventory.
	Instead of manually creating 28 different buttons (4 armor pieces * 7 materials),
	this loop mathematically builds them all at runtime and wires up their events.
]]
local function buildCraftingMenu()
	-- 1. Flush old data to prevent duplication
	for _, child in ipairs(craftingList:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end

	-- 2. Matrix Iteration (Materials x Armor Types)
	for _, matName in ipairs(MATERIALS) do
		for pieceName, cost in pairs(ARMOR_COSTS) do

			-- Construct the backing frame
			local itemFrame = Instance.new("Frame")
			itemFrame.Size = UDim2.new(0.9, 0, 0, 60)
			itemFrame.BackgroundColor3 = Color3.fromRGB(50, 50, 60)

			-- Construct the data label
			local infoLabel = Instance.new("TextLabel")
			infoLabel.Size = UDim2.new(0.6, 0, 1, 0)
			infoLabel.BackgroundTransparency = 1
			infoLabel.Text = matName .. " " .. pieceName .. "\nCost: " .. cost .. " " .. matName
			infoLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
			infoLabel.Font = Enum.Font.GothamBold
			infoLabel.TextScaled = true
			infoLabel.Parent = itemFrame

			-- Construct the interactable button
			local craftBtn = Instance.new("TextButton")
			craftBtn.Size = UDim2.new(0.35, 0, 0.8, 0)
			craftBtn.Position = UDim2.new(0.6, 0, 0.1, 0)
			craftBtn.BackgroundColor3 = Color3.fromRGB(255, 150, 0) -- Forge Orange Theme
			craftBtn.Text = "Craft"
			craftBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			craftBtn.Font = Enum.Font.GothamBlack
			craftBtn.TextScaled = true
			craftBtn.Parent = itemFrame

			itemFrame.Parent = craftingList

			-- 3. Bind the local button logic
			craftBtn.Activated:Connect(function()
				-- Provide immediate visual feedback that the request is processing
				craftBtn.Text = "..."
				
				-- Yield and wait for the server's economy validation
				local success, msg = craftAction:InvokeServer("CraftArmor", matName, pieceName)

				if success then
					craftBtn.BackgroundColor3 = Color3.fromRGB(50, 200, 50) -- Success Green
					craftBtn.Text = "Crafted!"
				else
					craftBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50) -- Error Red
					craftBtn.Text = msg -- Displays specific failure reason (e.g., "Need 5 Coal!")
				end

				-- Reset the button state after a brief delay
				task.wait(1.5)
				craftBtn.BackgroundColor3 = Color3.fromRGB(255, 150, 0)
				craftBtn.Text = "Craft"
			end)

		end
	end
end

-- Execute the build sequence once when the player joins
buildCraftingMenu()


-- // EVENT CONNECTIONS \\ --

-- Bind world interaction (NPC ProximityPrompt) to UI visibility
if prompt then
	prompt.Triggered:Connect(function(triggeringPlayer)
		-- Safety check: Ensure the prompt was triggered by THIS specific local player
		if triggeringPlayer == player then
			mainFrame.Visible = true
		end
	end)
end

-- Bind UI dismissal
closeBtn.Activated:Connect(function()
	mainFrame.Visible = false
end)