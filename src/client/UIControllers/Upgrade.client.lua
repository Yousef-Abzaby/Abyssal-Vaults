local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- UI Elements
local upgradeMenu = playerGui:WaitForChild("UpgradeMenu")
local mainFrame = upgradeMenu:WaitForChild("MainFrame")
local closeBtn = mainFrame:WaitForChild("CloseBtn")

local valueTitle = mainFrame:WaitForChild("ValueTitle")
local valueStats = mainFrame:WaitForChild("ValueStats")
local valueBtn = mainFrame:WaitForChild("ValueBtn")

local speedTitle = mainFrame:WaitForChild("SpeedTitle")
local speedStats = mainFrame:WaitForChild("SpeedStats")
local speedBtn = mainFrame:WaitForChild("SpeedBtn")

local overclockBtn = mainFrame:FindFirstChild("OverclockBtn") or Instance.new("TextButton")
overclockBtn.Name = "OverclockBtn"
overclockBtn.Parent = mainFrame

-- ==========================================
-- AUTO-FORMATTING UI (Run once on startup)
-- ==========================================

-- 1. Center the Main Frame and make it look like a menu
mainFrame.Size = UDim2.new(0, 300, 0, 440)
mainFrame.Position = UDim2.new(0.5, -150, 0.5, -190)
mainFrame.BackgroundColor3 = Color3.fromRGB(35, 35, 40) -- Dark gray
mainFrame.BorderSizePixel = 2

-- 2. Create the Automatic Layout Spacer
local layout = mainFrame:FindFirstChild("UIListLayout") or Instance.new("UIListLayout")
layout.Parent = mainFrame
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 10) -- 10 pixels of gap between every item

-- 3. Add a tiny invisible spacer at the top so it's not touching the edge
local topPadding = Instance.new("UIPadding")
topPadding.Parent = mainFrame
topPadding.PaddingTop = UDim.new(0, 10)

-- 4. Define the exact order and size of every element
local elements = {
    { UI = closeBtn, Order = 1, Height = 35, Color = Color3.fromRGB(200, 60, 60), Text = "Close X" },
    
    { UI = valueTitle, Order = 2, Height = 25, Color = Color3.fromRGB(35, 35, 40) },
    { UI = valueStats, Order = 3, Height = 25, Color = Color3.fromRGB(35, 35, 40) },
    { UI = valueBtn,   Order = 4, Height = 45, Color = Color3.fromRGB(60, 160, 80) },
    
    { UI = speedTitle, Order = 5, Height = 25, Color = Color3.fromRGB(35, 35, 40) },
    { UI = speedStats, Order = 6, Height = 25, Color = Color3.fromRGB(35, 35, 40) },
    { UI = speedBtn,   Order = 7, Height = 45, Color = Color3.fromRGB(60, 160, 80) },

    { UI = overclockBtn, Order = 8, Height = 45, Color = Color3.fromRGB(150, 50, 200) },
}

-- 5. Loop through and apply the styles
for _, data in ipairs(elements) do
    local el = data.UI
    el.LayoutOrder = data.Order
    el.Size = UDim2.new(0.9, 0, 0, data.Height) -- 90% width of the frame
    el.BackgroundColor3 = data.Color
    el.TextColor3 = Color3.fromRGB(255, 255, 255)
    el.TextScaled = true
    el.Font = Enum.Font.GothamBold
    if data.Text then el.Text = data.Text end
end
-- ==========================================

-- Wait for the server to create the communication bridge
local upgradeEvent = ReplicatedStorage:WaitForChild("UpgradeExtractorEvent")

local currentExtractor = nil
local attributeConnection = nil

local MIN_DROP_SPEED = 0.3
local MAX_VALUE_LEVEL = 10

local function updateMenu()
    if not currentExtractor then return end
    
    local baseCost = currentExtractor:GetAttribute("BaseCost")
    local isOverclocked = currentExtractor:GetAttribute("IsOverclocked")
    
    -- ==========================================
    -- VALUE UI MATH
    -- ==========================================
    local vLevel = currentExtractor:GetAttribute("ValueLevel")
    local cValue = currentExtractor:GetAttribute("CashValue")
    
    valueTitle.Text = "Cash Value (Lv. " .. vLevel .. ")"
    
    if vLevel >= MAX_VALUE_LEVEL then
        valueStats.Text = "Current: $" .. cValue .. " (MAXED)"
        valueBtn.Text = "Max Level"
    else
        local vCost = baseCost * vLevel * 2
        local nextValue = math.floor(cValue * 1.5)
        valueStats.Text = "Current: $" .. cValue .. " -> Next: $" .. nextValue
        valueBtn.Text = "Upgrade ($" .. vCost .. ")"
    end
    
    -- ==========================================
    -- SPEED UI MATH & OVERCLOCK VISUALS
    -- ==========================================
    local sLevel = currentExtractor:GetAttribute("SpeedLevel")
    local cSpeed = currentExtractor:GetAttribute("DropSpeed")
    
    speedTitle.Text = "Drop Speed (Lv. " .. sLevel .. ")"
    
    -- Calculate what the speed actually is right now
    local displaySpeed = isOverclocked and (cSpeed / 2) or cSpeed
    
    if cSpeed <= MIN_DROP_SPEED then
        if isOverclocked then
            speedStats.Text = string.format("Current: %.2fs (BOOSTED!)", displaySpeed)
            speedStats.TextColor3 = Color3.fromRGB(255, 215, 0) -- Gold text
        else
            speedStats.Text = "Current: " .. MIN_DROP_SPEED .. "s (MAXED)"
            speedStats.TextColor3 = Color3.fromRGB(255, 255, 255)
        end
        speedBtn.Text = "Max Level"
    else
        local sCost = baseCost * sLevel * 2
        local nextSpeed = math.max(MIN_DROP_SPEED, cSpeed - 0.2)
        
        -- If boosted, show the super-speed! Otherwise, show normal progression.
        if isOverclocked then
            speedStats.Text = string.format("Current: %.2fs (BOOSTED!) -> Normal: %.1fs", displaySpeed, cSpeed)
            speedStats.TextColor3 = Color3.fromRGB(255, 215, 0) -- Gold text
        else
            speedStats.Text = string.format("Current: %.1fs -> Next: %.1fs", displaySpeed, nextSpeed)
            speedStats.TextColor3 = Color3.fromRGB(255, 255, 255)
        end
        
        speedBtn.Text = "Upgrade ($" .. sCost .. ")"
    end
    
    -- ==========================================
    -- OVERCLOCK BUTTON VISUALS
    -- ==========================================
    if isOverclocked then
        overclockBtn.Text = "ACTIVE (2x Speed!)"
        overclockBtn.BackgroundColor3 = Color3.fromRGB(100, 100, 100) -- Grayed out
    else
        overclockBtn.Text = "Overclock: 2x Speed (1 Crystal)"
        overclockBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 200) -- Purple
    end
end

overclockBtn.MouseButton1Click:Connect(function()
    if currentExtractor and not currentExtractor:GetAttribute("IsOverclocked") then
        upgradeEvent:FireServer(currentExtractor, "Overclock")
    end
end)

local function openMenu(extractor)
    currentExtractor = extractor
    
    -- Disconnect old listeners if they open a different extractor
    if attributeConnection then
        attributeConnection:Disconnect()
    end
    
    -- Listen for live changes so the UI updates the moment a purchase goes through
    attributeConnection = currentExtractor.AttributeChanged:Connect(function()
        if mainFrame.Visible then
            updateMenu()
        end
    end)
    
    updateMenu()
    mainFrame.Visible = true
end

-- Intercept the ProximityPrompt
ProximityPromptService.PromptTriggered:Connect(function(prompt, triggeringPlayer)
    if triggeringPlayer == player and prompt.Name == "MenuPrompt" then
        -- CRITICAL FIX: Grab the entire parent Model, not just the Part the prompt is inside
        local extractorModel = prompt:FindFirstAncestorOfClass("Model")
        
        if extractorModel then
            openMenu(extractorModel)
        end
    end
end)

-- Button Listeners
closeBtn.MouseButton1Click:Connect(function()
    mainFrame.Visible = false
    currentExtractor = nil
    if attributeConnection then
        attributeConnection:Disconnect()
    end
end)

valueBtn.MouseButton1Click:Connect(function()
    if currentExtractor then
        upgradeEvent:FireServer(currentExtractor, "Value")
    end
end)

speedBtn.MouseButton1Click:Connect(function()
    if currentExtractor then
        upgradeEvent:FireServer(currentExtractor, "Speed")
    end
end)