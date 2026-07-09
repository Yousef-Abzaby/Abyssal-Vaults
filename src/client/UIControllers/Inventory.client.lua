local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local inventoryAction = ReplicatedStorage:WaitForChild("InventoryAction")
local craftAction = ReplicatedStorage:WaitForChild("CraftAction")

local inventoryGui = playerGui:WaitForChild("InventoryGui")
local openBtn = inventoryGui:WaitForChild("OpenInvBtn")
local mainFrame = inventoryGui:WaitForChild("MainFrame")
local titleLabel = mainFrame:WaitForChild("TitleLabel")
local gridFrame = mainFrame:WaitForChild("MaterialGrid")

-- Tab Variables
local tabContainer = mainFrame:WaitForChild("TabContainer")
local materialsTab = tabContainer:WaitForChild("MaterialsTab")
local armorTab = tabContainer:WaitForChild("ArmorTab")

-- ==========================================
-- AUTO-FORMATTING UI (Fixes the raw buttons!)
-- ==========================================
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

-- Grid Formatting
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

-- ==========================================
-- UI LOGIC
-- ==========================================
local currentTab = "Materials"
local TIER_ORDER = {"Coal", "Iron", "Gold", "Emerald", "Ruby", "Sapphire", "Diamond"}

local function refreshUI()
    local data = inventoryAction:InvokeServer("GetData")
    if not data then return end
    
    -- Clear the grid
    for _, child in ipairs(gridFrame:GetChildren()) do
        if child:IsA("Frame") or child:IsA("TextButton") then child:Destroy() end
    end
    
    if currentTab == "Materials" then
        materialsTab.BackgroundColor3 = Color3.fromRGB(50, 150, 255)
        armorTab.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
        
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
        armorTab.BackgroundColor3 = Color3.fromRGB(50, 150, 255)
        materialsTab.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
        
        for armorId, _ in pairs(data.UnlockedArmor) do
            local materialName, pieceName = string.match(armorId, "(%a+)_(%a+)")
            local isEquipped = (data.EquippedArmor[pieceName] == materialName)
            
            local equipBtn = Instance.new("TextButton")
            equipBtn.Text = materialName .. "\n" .. pieceName
            equipBtn.Font = Enum.Font.GothamBold
            equipBtn.TextScaled = true
            equipBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
            
            if isEquipped then
                equipBtn.BackgroundColor3 = Color3.fromRGB(80, 200, 80)
                equipBtn.Text = equipBtn.Text .. "\n(EQUIPPED)"
            else
                equipBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
            end
            equipBtn.Parent = gridFrame
            
			equipBtn.Activated:Connect(function()
				if not isEquipped then
					-- If it's not equipped, put it on
					local s, msg = craftAction:InvokeServer("EquipArmor", materialName, pieceName)
					if s then refreshUI() end
				else
					-- NEW: If it IS equipped, take it off
					local s, msg = craftAction:InvokeServer("UnequipArmor", materialName, pieceName)
					if s then refreshUI() end
				end
			end)
        end
    end
end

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