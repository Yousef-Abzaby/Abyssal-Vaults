local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local gui = playerGui:WaitForChild("CraftingGui")
local mainFrame = gui:WaitForChild("MainFrame")
local closeBtn = mainFrame:WaitForChild("CloseBtn")
local craftingList = mainFrame:WaitForChild("CraftingList")

local craftAction = ReplicatedStorage:WaitForChild("CraftAction")

-- Find the NPC in the workspace
local blacksmithNPC = Workspace:WaitForChild("BlacksmithNPC")
local prompt = blacksmithNPC:WaitForChild("ProximityPrompt", 10) -- Ensure the prompt is inside the NPC!

-- The exact costs we set in the server script
local ARMOR_COSTS = {
	Helmet = 5,
	Chestplate = 8,
	Leggings = 7,
	Boots = 4
}
-- The materials available to craft with
local MATERIALS = {"Coal", "Iron", "Gold", "Emerald", "Ruby", "Sapphire", "Diamond"}

-- ==========================================
-- AUTO-FORMATTING THE MENU
-- ==========================================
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

craftingList.CanvasSize = UDim2.new(0, 0, 0, 0) 
craftingList.AutomaticCanvasSize = Enum.AutomaticSize.Y

local listLayout = Instance.new("UIListLayout")
listLayout.Parent = craftingList
listLayout.Padding = UDim.new(0, 5)
listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center

-- ==========================================
-- POPULATE THE CRAFTING LIST
-- ==========================================
local function buildCraftingMenu()
	-- Clear out old buttons
	for _, child in ipairs(craftingList:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end

	-- Generate a button for every piece in every material
	for _, matName in ipairs(MATERIALS) do
		for pieceName, cost in pairs(ARMOR_COSTS) do

			local itemFrame = Instance.new("Frame")
			itemFrame.Size = UDim2.new(0.9, 0, 0, 60)
			itemFrame.BackgroundColor3 = Color3.fromRGB(50, 50, 60)

			local infoLabel = Instance.new("TextLabel")
			infoLabel.Size = UDim2.new(0.6, 0, 1, 0)
			infoLabel.BackgroundTransparency = 1
			infoLabel.Text = matName .. " " .. pieceName .. "\nCost: " .. cost .. " " .. matName
			infoLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
			infoLabel.Font = Enum.Font.GothamBold
			infoLabel.TextScaled = true
			infoLabel.Parent = itemFrame

			local craftBtn = Instance.new("TextButton")
			craftBtn.Size = UDim2.new(0.35, 0, 0.8, 0)
			craftBtn.Position = UDim2.new(0.6, 0, 0.1, 0)
			craftBtn.BackgroundColor3 = Color3.fromRGB(255, 150, 0) -- Forge Orange
			craftBtn.Text = "Craft"
			craftBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			craftBtn.Font = Enum.Font.GothamBlack
			craftBtn.TextScaled = true
			craftBtn.Parent = itemFrame

			itemFrame.Parent = craftingList

			-- When they click craft, send the request to the server!
			craftBtn.Activated:Connect(function()
				craftBtn.Text = "..."
				local success, msg = craftAction:InvokeServer("CraftArmor", matName, pieceName)

				if success then
					craftBtn.BackgroundColor3 = Color3.fromRGB(50, 200, 50) -- Green for success
					craftBtn.Text = "Crafted!"
				else
					craftBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50) -- Red for fail
					craftBtn.Text = msg -- Shows "Need 5 Coal!" or "Already owned!"
				end

				task.wait(1.5)
				craftBtn.BackgroundColor3 = Color3.fromRGB(255, 150, 0)
				craftBtn.Text = "Craft"
			end)

		end
	end
end

-- Build the menu once when the script loads
buildCraftingMenu()

-- ==========================================
-- OPEN/CLOSE LOGIC
-- ==========================================
if prompt then
	prompt.Triggered:Connect(function(triggeringPlayer)
		if triggeringPlayer == player then
			mainFrame.Visible = true
		end
	end)
end

closeBtn.Activated:Connect(function()
	mainFrame.Visible = false
end)