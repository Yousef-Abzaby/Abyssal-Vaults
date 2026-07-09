local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- 1. Wait for the server to create the event
local goldenOreAlert = ReplicatedStorage:WaitForChild("GoldenOreAlert")

-- 2. Create a hidden ScreenGui to hold our popups
local popupGui = Instance.new("ScreenGui")
popupGui.Name = "PopupGui"
popupGui.Parent = playerGui

-- 3. The function that runs when the server says "You clicked the ore!"
-- 3. The function that runs when the server says "You clicked the ore!"
local function showPopup(amount, oreType)
    -- Create the text label dynamically
    local alertText = Instance.new("TextLabel")
    alertText.Size = UDim2.new(0, 400, 0, 100)
    alertText.AnchorPoint = Vector2.new(0.5, 0.5)
    alertText.Position = UDim2.new(0.5, 0, 0.7, 0) -- Starts lower on the screen
    alertText.BackgroundTransparency = 1
    
    -- ==========================================
    -- NEW: Dynamic Text and Colors based on Ore Type
    -- ==========================================
    if oreType == "Gold" then
        alertText.Text = "+$" .. amount .. " (GOLDEN ORE!)"
        alertText.TextColor3 = Color3.fromRGB(255, 215, 0) -- Gold
    else
        -- Catch-all for our 7 unique materials
        alertText.Text = "+ " .. amount .. " " .. string.upper(oreType) .. "!"
        alertText.TextColor3 = Color3.fromRGB(150, 255, 255) -- Bright Cyan
    end
    
    alertText.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    alertText.TextStrokeTransparency = 0
    alertText.Font = Enum.Font.GothamBlack
    alertText.TextScaled = true
    alertText.Parent = popupGui
    
    -- 4. Animate it! (Float up and fade out)
    local moveInfo = TweenInfo.new(1.5, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
    local fadeInfo = TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    
    -- Float up to the middle of the screen
    local moveTween = TweenService:Create(alertText, moveInfo, {Position = UDim2.new(0.5, 0, 0.4, 0)})
    -- Fade out the text and the stroke
    local fadeTween = TweenService:Create(alertText, fadeInfo, {TextTransparency = 1, TextStrokeTransparency = 1})
    
    moveTween:Play()
    fadeTween:Play()
    
    -- Clean up the text label after the animation finishes
    moveTween.Completed:Wait()
    alertText:Destroy()
end

-- 5. Connect the function to the event
goldenOreAlert.OnClientEvent:Connect(showPopup)