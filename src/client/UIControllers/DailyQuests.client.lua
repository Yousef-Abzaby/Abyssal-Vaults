--[[
	================================================================================
	FILE: DailyQuestsUI.client.lua
	DESCRIPTION: Procedurally generates the Daily Quest board. Displays active 
	             quests, animates progress bars, and handles reward claiming.
	================================================================================
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local questAction = ReplicatedStorage:WaitForChild("QuestAction")
local closeMenusEvent = ReplicatedStorage:WaitForChild("CloseMenusEvent")

-- // THE BULLETPROOF CLEANUP \\ --
-- If an old version of this UI already exists, destroy it!
local oldUI = playerGui:FindFirstChild("DailyQuestsGui")
if oldUI then 
    oldUI:Destroy() 
end

-- // PROCEDURAL UI SETUP \\ --

local gui = Instance.new("ScreenGui")
gui.Name = "DailyQuestsGui"
gui.ResetOnSpawn = false
gui.Parent = playerGui

-- The Unified Sidebar Button (Positioned at Y = 60 to sit between Inventory and Rewards)
local openBtn = Instance.new("TextButton")
openBtn.Size = UDim2.new(0, 150, 0, 50)
openBtn.Position = UDim2.new(0, 20, 0.5, 60) 
openBtn.AnchorPoint = Vector2.new(0, 0.5)
openBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
openBtn.TextColor3 = Color3.fromRGB(150, 200, 255) -- Ice Blue to stand out
openBtn.Font = Enum.Font.GothamBlack
openBtn.TextScaled = true
openBtn.Text = "QUESTS"
openBtn.Parent = gui

local btnCorner = Instance.new("UICorner")
btnCorner.CornerRadius = UDim.new(0, 8)
btnCorner.Parent = openBtn

-- Main Frame
local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 500, 0, 550)
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
mainFrame.Visible = false
mainFrame.Parent = gui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 12)
mainCorner.Parent = mainFrame

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, 0, 0, 60)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "DAILY QUESTS"
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.Font = Enum.Font.GothamBlack
titleLabel.TextScaled = true
titleLabel.Parent = mainFrame

-- Scrolling List for the Quests
local listFrame = Instance.new("ScrollingFrame")
listFrame.Size = UDim2.new(0.9, 0, 1, -80) 
listFrame.Position = UDim2.new(0.05, 0, 0, 65)
listFrame.BackgroundTransparency = 1
listFrame.BorderSizePixel = 0
listFrame.ScrollBarThickness = 6
listFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
listFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
listFrame.Parent = mainFrame

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 15)
listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = listFrame


-- // WALKIE-TALKIE SYNC \\ --
closeMenusEvent.Event:Connect(function(openedMenuName)
	if openedMenuName ~= "Quests" then
		mainFrame.Visible = false
	end
end)


-- // PROCEDURAL BUILDERS \\ --

local refreshUI -- Forward declaration

local function createQuestCard(questId, data, order)
	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, -10, 0, 120)
	card.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
	card.LayoutOrder = order
	card.Parent = listFrame
	
	local cCorner = Instance.new("UICorner")
	cCorner.CornerRadius = UDim.new(0, 8)
	cCorner.Parent = card
	
	-- Title & Reward Info
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(0.7, 0, 0.3, 0)
	title.Position = UDim2.new(0.05, 0, 0.1, 0)
	title.BackgroundTransparency = 1
	title.Text = data.Title
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.Font = Enum.Font.GothamBold
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextScaled = true
	title.Parent = card
	
	local rewardText = Instance.new("TextLabel")
	rewardText.Size = UDim2.new(0.7, 0, 0.2, 0)
	rewardText.Position = UDim2.new(0.05, 0, 0.4, 0)
	rewardText.BackgroundTransparency = 1
	
	-- Format the reward text based on type
	if data.RewardType == "Cash" then
		rewardText.Text = "Reward: $" .. data.RewardAmount
		rewardText.TextColor3 = Color3.fromRGB(50, 255, 50)
	else
		rewardText.Text = "Reward: " .. data.RewardAmount .. " " .. data.RewardType
		rewardText.TextColor3 = Color3.fromRGB(200, 100, 255)
	end
	
	rewardText.Font = Enum.Font.GothamMedium
	rewardText.TextXAlignment = Enum.TextXAlignment.Left
	rewardText.TextScaled = true
	rewardText.Parent = card
	
	-- Action Button (Right Side)
	local actionBtn = Instance.new("TextButton")
	actionBtn.Size = UDim2.new(0.25, 0, 0.4, 0)
	actionBtn.Position = UDim2.new(0.7, 0, 0.1, 0)
	actionBtn.Font = Enum.Font.GothamBlack
	actionBtn.TextScaled = true
	actionBtn.Parent = card
	
	local btnCorner = Instance.new("UICorner")
	btnCorner.CornerRadius = UDim.new(0, 6)
	btnCorner.Parent = actionBtn
	
	-- Progress Bar (Bottom)
	local barBg = Instance.new("Frame")
	barBg.Size = UDim2.new(0.9, 0, 0.2, 0)
	barBg.Position = UDim2.new(0.05, 0, 0.7, 0)
	barBg.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
	barBg.Parent = card
	
	local bgCorner = Instance.new("UICorner")
	bgCorner.CornerRadius = UDim.new(0.4, 0)
	bgCorner.Parent = barBg
	
	local barFill = Instance.new("Frame")
	barFill.Size = UDim2.new(0, 0, 1, 0) -- Starts at 0
	barFill.BackgroundColor3 = Color3.fromRGB(50, 150, 255)
	barFill.Parent = barBg
	
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0.4, 0)
	fillCorner.Parent = barFill
	
	local progressText = Instance.new("TextLabel")
	progressText.Size = UDim2.new(1, 0, 1, 0)
	progressText.BackgroundTransparency = 1
	progressText.Text = data.Progress .. " / " .. data.Goal
	progressText.TextColor3 = Color3.fromRGB(255, 255, 255)
	progressText.Font = Enum.Font.GothamBold
	progressText.TextScaled = true
	progressText.Parent = barBg
	
	-- // STATE LOGIC // --
	local percentage = math.clamp(data.Progress / data.Goal, 0, 1)
	barFill.Size = UDim2.new(percentage, 0, 1, 0)
	
	if data.Claimed then
		-- COMPLETED & CLAIMED
		card.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
		barFill.BackgroundColor3 = Color3.fromRGB(100, 100, 100)
		actionBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
		actionBtn.TextColor3 = Color3.fromRGB(150, 150, 150)
		actionBtn.Text = "CLAIMED"
		actionBtn.Interactable = false
		title.TextColor3 = Color3.fromRGB(150, 150, 150)
		
	elseif data.Progress >= data.Goal then
		-- COMPLETED BUT NOT CLAIMED YET
		barFill.BackgroundColor3 = Color3.fromRGB(50, 255, 50)
		actionBtn.BackgroundColor3 = Color3.fromRGB(255, 215, 0) -- Gold
		actionBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		actionBtn.Text = "CLAIM"
		
		-- Add subtle glow effect for uncompleted quests
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(255, 215, 0)
		stroke.Thickness = 2
		stroke.Parent = card
		
		actionBtn.Activated:Connect(function()
			actionBtn.Interactable = false
			actionBtn.Text = "..."
			local success, msg = questAction:InvokeServer("Claim", questId)
			if success then
				refreshUI()
			else
				actionBtn.Interactable = true
				actionBtn.Text = "CLAIM"
			end
		end)
	else
		-- IN PROGRESS
		actionBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
		actionBtn.TextColor3 = Color3.fromRGB(200, 200, 200)
		actionBtn.Text = math.floor(percentage * 100) .. "%"
		actionBtn.Interactable = false
	end
end


-- // CORE LOGIC \\ --

function refreshUI()
	local success, compiledData = questAction:InvokeServer("GetData")
	if not success or not compiledData then return end
	
	-- Clear old quests
	for _, child in ipairs(listFrame:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	
	-- Rebuild the cards
	local order = 1
	for questId, data in pairs(compiledData) do
		createQuestCard(questId, data, order)
		order += 1
	end
end

-- // EVENT CONNECTIONS \\ --
openBtn.Activated:Connect(function()
	mainFrame.Visible = not mainFrame.Visible
	if mainFrame.Visible then
		closeMenusEvent:Fire("Quests")
		refreshUI()
	end
end)