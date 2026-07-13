-- [[
-- 	================================================================================
-- 	FILE: TrialNpcController.client.lua
-- 	DESCRIPTION: Client interaction handler for the Class Trial NPC.
-- 	             Upgraded to procedurally build a scrolling list for ALL 5 classes!
-- 	================================================================================
-- ]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local arenaAction = ReplicatedStorage:WaitForChild("ArenaAction")
local closeMenusEvent = ReplicatedStorage:WaitForChild("CloseMenusEvent")

local oldUI = playerGui:FindFirstChild("TrialNpcGui")
if oldUI then oldUI:Destroy() end

-- // PROCEDURAL UI SETUP \\ --
local gui = Instance.new("ScreenGui")
gui.Name = "TrialNpcGui"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 380, 0, 420) -- Made the window taller to fit the list
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
mainFrame.Visible = false
mainFrame.Parent = gui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 12)
mainCorner.Parent = mainFrame

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(0.9, 0, 0, 50)
titleLabel.Position = UDim2.new(0.05, 0, 0, 10)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "CHOOSE YOUR TRIAL"
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.Font = Enum.Font.GothamBlack
titleLabel.TextScaled = true
titleLabel.Parent = mainFrame

local descriptionLabel = Instance.new("TextLabel")
descriptionLabel.Size = UDim2.new(0.9, 0, 0, 40)
descriptionLabel.Position = UDim2.new(0.05, 0, 0, 60)
descriptionLabel.BackgroundTransparency = 1
descriptionLabel.Text = "Defeat 5 arena bots using the class weapon to unlock permanent access."
descriptionLabel.TextColor3 = Color3.fromRGB(180, 180, 185)
descriptionLabel.Font = Enum.Font.GothamMedium
descriptionLabel.TextWrapped = true
descriptionLabel.Parent = mainFrame

-- // SCROLLING LIST FOR ALL CLASSES \\ --
local listFrame = Instance.new("ScrollingFrame")
listFrame.Size = UDim2.new(0.9, 0, 0, 240)
listFrame.Position = UDim2.new(0.05, 0, 0, 110)
listFrame.BackgroundTransparency = 1
listFrame.BorderSizePixel = 0
listFrame.ScrollBarThickness = 6
listFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
listFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
listFrame.Parent = mainFrame

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 10)
listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
listLayout.Parent = listFrame

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0.9, 0, 0, 40)
closeBtn.Position = UDim2.new(0.05, 0, 1, -50)
closeBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 55)
closeBtn.Text = "CANCEL"
closeBtn.TextColor3 = Color3.fromRGB(200, 200, 200)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextScaled = true
closeBtn.Parent = mainFrame
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

-- // INTERACTION WIREUP \\ --
closeMenusEvent.Event:Connect(function(openedMenu)
	if openedMenu ~= "TrialNPC" then mainFrame.Visible = false end
end)

local function handleTrialSelection(targetClass)
	mainFrame.Visible = false
	local success, message = arenaAction:InvokeServer("StartTrial", targetClass)
	if not success then
		warn("[TrialNPC] " .. message)
	end
end

-- Procedurally generate the 5 trial buttons with their own unique colors!
local trialClasses = {
	{Name = "Warrior", Color = Color3.fromRGB(200, 50, 50)},
	{Name = "Mage", Color = Color3.fromRGB(50, 150, 255)},
	{Name = "Paladin", Color = Color3.fromRGB(255, 180, 50)},
	{Name = "Archer", Color = Color3.fromRGB(50, 200, 100)},
	{Name = "Healer", Color = Color3.fromRGB(150, 50, 200)}
}

for _, classData in ipairs(trialClasses) do
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0.95, 0, 0, 50)
	btn.BackgroundColor3 = classData.Color
	btn.Text = string.upper(classData.Name) .. " TRIAL"
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.GothamBlack
	btn.TextScaled = true
	btn.Parent = listFrame
	
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
	
	btn.Activated:Connect(function()
		handleTrialSelection(classData.Name)
	end)
end

closeBtn.Activated:Connect(function() mainFrame.Visible = false end)

local trialNPC = Workspace:WaitForChild("TrialNPC")
local prompt = trialNPC:FindFirstChildWhichIsA("ProximityPrompt", true)

if prompt then
	prompt.Triggered:Connect(function(triggeringPlayer)
		if triggeringPlayer == player then
			closeMenusEvent:Fire("TrialNPC")
			mainFrame.Visible = true
		end
	end)
end