local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local petAction = ReplicatedStorage:WaitForChild("PetAction")

-- UI Elements
local petGui = playerGui:WaitForChild("PetGui")
local openBtn = petGui:WaitForChild("OpenBtn")
local mainFrame = petGui:WaitForChild("MainFrame")

local titleLabel = mainFrame:WaitForChild("TitleLabel")
local rollBtn = mainFrame:WaitForChild("RollBtn")
local resultLabel = mainFrame:WaitForChild("ResultLabel")
local inventoryFrame = mainFrame:WaitForChild("InventoryFrame") -- NEW

-- ==========================================
-- AUTO-FORMATTING UI
-- ==========================================
openBtn.Size = UDim2.new(0, 100, 0, 50)
openBtn.Position = UDim2.new(0, 20, 0.5, 0)
openBtn.Text = "Pets"
openBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 200)
openBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
openBtn.Font = Enum.Font.GothamBold
openBtn.TextScaled = true

-- Made the menu taller to fit the inventory
mainFrame.Size = UDim2.new(0, 380, 0, 500) 
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
mainFrame.BorderSizePixel = 2

local layout = mainFrame:FindFirstChild("UIListLayout") or Instance.new("UIListLayout")
layout.Parent = mainFrame
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.Padding = UDim.new(0, 10)

local topPadding = Instance.new("UIPadding")
topPadding.Parent = mainFrame
topPadding.PaddingTop = UDim.new(0, 15)

-- Format the layout order
local elements = {
    { UI = titleLabel,     Order = 1, Height = 30,  Color = Color3.fromRGB(35, 35, 40) },
    { UI = rollBtn,        Order = 2, Height = 60,  Color = Color3.fromRGB(150, 50, 200), Text = "Roll Pet (1 Crystal)" },
    { UI = resultLabel,    Order = 3, Height = 30,  Color = Color3.fromRGB(35, 35, 40), Text = "..." },
    { UI = inventoryFrame, Order = 4, Height = 320, Color = Color3.fromRGB(25, 25, 30) }, -- The new inventory area
}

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

-- Set up the Grid inside the Scrolling Frame
inventoryFrame.CanvasSize = UDim2.new(0, 0, 2, 0)
inventoryFrame.ScrollBarThickness = 6
local grid = inventoryFrame:FindFirstChild("UIGridLayout") or Instance.new("UIGridLayout")
grid.Parent = inventoryFrame
grid.CellSize = UDim2.new(0, 100, 0, 100) -- Size of each pet button
grid.CellPadding = UDim2.new(0, 10, 0, 10)
grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
grid.SortOrder = Enum.SortOrder.Name
-- ==========================================

-- Function to refresh the UI text and build the inventory grid
local function refreshUI()
    local success, data = petAction:InvokeServer("GetData")
    if success and data then
        titleLabel.Text = "Void Crystals: " .. data.Crystals
        
        -- 1. Wipe the old inventory buttons so they don't duplicate
        for _, child in ipairs(inventoryFrame:GetChildren()) do
            if child:IsA("TextButton") then child:Destroy() end
        end
        
        -- 2. Build the new inventory buttons
        for petId, _ in pairs(data.Unlocked) do
            local isEquipped = table.find(data.Equipped, petId) ~= nil
            
            local petBtn = Instance.new("TextButton")
            petBtn.Name = petId
            -- Replaces the underscore with a new line (e.g., "Coal\nCommon")
            petBtn.Text = string.gsub(petId, "_", "\n") 
            petBtn.Font = Enum.Font.GothamBold
            petBtn.TextScaled = true
            petBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
            
            -- Color it green if equipped, dark gray if not
            if isEquipped then
                petBtn.BackgroundColor3 = Color3.fromRGB(80, 200, 80)
                petBtn.BorderSizePixel = 3
            else
                petBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
                petBtn.BorderSizePixel = 0
            end
            petBtn.Parent = inventoryFrame
            
            -- 3. Add the equip/unequip click event to the pet button
            petBtn.Activated:Connect(function()
                if isEquipped then
                    local s, msg = petAction:InvokeServer("Unequip", petId)
                    if s then refreshUI() end
                else
                    local s, msg = petAction:InvokeServer("Equip", petId)
                    if s then 
                        refreshUI() 
                    else
                        -- If they try to equip a 3rd pet, show the error!
                        resultLabel.Text = msg 
                        resultLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
                    end
                end
            end)
        end
    else
        titleLabel.Text = "Loading data..."
    end
end

-- Open/Close Menu
openBtn.Activated:Connect(function()
    mainFrame.Visible = not mainFrame.Visible
    if mainFrame.Visible then
        refreshUI()
        resultLabel.Text = "Equip up to 2 pets!"
        resultLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    end
end)

-- Roll Button Logic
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
    
    refreshUI() -- Refreshes the inventory to show the new pet!
    task.wait(0.5) 
    isRolling = false
end)