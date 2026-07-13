--[[
	================================================================================
	FILE: OreAlertController.client.lua
	DESCRIPTION: Handles dynamic, floating UI popups when a player mines 
	             special ores (like Golden Ore or standard materials). 
	             Procedurally generates text objects and cleans them up 
	             post-animation to prevent memory leaks.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

-- // ENVIRONMENT VARIABLES \\ --
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- // NETWORKING \\ --
-- RemoteEvent is used here because the server just needs to "fire and forget" 
-- the visual alert. The client doesn't need to send any data back.
local goldenOreAlert = ReplicatedStorage:WaitForChild("GoldenOreAlert")

-- // THE BULLETPROOF CLEANUP \\ --
-- If an old version of this UI already exists, destroy it!
local oldUI = playerGui:FindFirstChild("PopupGui")
if oldUI then 
    oldUI:Destroy() 
end

-- // UI INITIALIZATION \\ --
-- Instead of relying on a pre-built GUI in StarterGui, we generate a hidden 
-- container dynamically. This keeps the player's screen hierarchy clean.
local popupGui = Instance.new("ScreenGui")
popupGui.Name = "PopupGui"
popupGui.Parent = playerGui

-- // CONSTANTS & THEMES \\ --
local COLOR_GOLD = Color3.fromRGB(255, 215, 0)
local COLOR_STANDARD = Color3.fromRGB(150, 255, 255)
local COLOR_STROKE = Color3.fromRGB(0, 0, 0)

-- Animation positional constraints
local START_POS = UDim2.new(0.5, 0, 0.7, 0)
local END_POS = UDim2.new(0.5, 0, 0.4, 0)

-- Easing styles chosen to make the text "pop" up quickly then slowly fade away
local TWEEN_MOVE_INFO = TweenInfo.new(1.5, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
local TWEEN_FADE_INFO = TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In)


-- // CORE LOGIC \\ --

--[[
	Dynamically constructs a text label, animates it, and destroys it.
	@param amount (number) - The quantity of the material mined.
	@param oreType (string) - The specific material identifier (e.g., "Gold", "Iron").
]]
local function showPopup(amount, oreType)
	-- 1. Object Construction
	local alertText = Instance.new("TextLabel")
	alertText.Size = UDim2.new(0, 400, 0, 100)
	alertText.AnchorPoint = Vector2.new(0.5, 0.5)
	alertText.Position = START_POS
	alertText.BackgroundTransparency = 1
    
	-- 2. State Formatting
	if oreType == "Gold" then
		alertText.Text = "+$" .. amount .. " (GOLDEN ORE!)"
		alertText.TextColor3 = COLOR_GOLD
	else
		-- string.upper ensures uniform capitalization (e.g., "IRON" instead of "Iron")
		alertText.Text = "+ " .. amount .. " " .. string.upper(oreType) .. "!"
		alertText.TextColor3 = COLOR_STANDARD
	end
    
	alertText.TextStrokeColor3 = COLOR_STROKE
	alertText.TextStrokeTransparency = 0
	alertText.Font = Enum.Font.GothamBlack
	alertText.TextScaled = true
	alertText.Parent = popupGui
    
	-- 3. Visual Animation
	-- We split the movement and the fade into two separate tweens so they 
	-- can play simultaneously with different easing styles.
	local moveTween = TweenService:Create(alertText, TWEEN_MOVE_INFO, {Position = END_POS})
	local fadeTween = TweenService:Create(alertText, TWEEN_FADE_INFO, {
		TextTransparency = 1, 
		TextStrokeTransparency = 1
	})
    
	moveTween:Play()
	fadeTween:Play()
    
	-- 4. Memory Management
	-- Crucial step: Yield until the animation finishes, then destroy the label.
	-- Without this, the UI would accumulate thousands of invisible labels over time,
	-- causing extreme client lag.
	moveTween.Completed:Wait()
	alertText:Destroy()
end


-- // EVENT CONNECTIONS \\ --
goldenOreAlert.OnClientEvent:Connect(showPopup)