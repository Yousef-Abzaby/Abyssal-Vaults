--[[
	================================================================================
	FILE: DailyRewardsUI.client.lua
	DESCRIPTION: Procedurally generates the 7-Day login reward calendar. 
	             Players click the active day's card directly to claim it, with 
	             instant visual feedback built-in.
	================================================================================
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local rewardAction = ReplicatedStorage:WaitForChild("DailyRewardAction")
local closeMenusEvent = ReplicatedStorage:WaitForChild("CloseMenusEvent")

-- // THE BULLETPROOF CLEANUP \\ --
-- If an old version of this UI already exists, destroy it!
local oldUI = playerGui:FindFirstChild("DailyRewardsGui")
if oldUI then 
    oldUI:Destroy() 
end

-- // PROCEDURAL UI SETUP \\ --

local gui = Instance.new("ScreenGui")
gui.Name = "DailyRewardsGui"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local openBtn = Instance.new("TextButton")
openBtn.Size = UDim2.new(0, 150, 0, 50)
openBtn.Position = UDim2.new(0, 20, 0.5, 180) 
openBtn.AnchorPoint = Vector2.new(0, 0.5)
openBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
openBtn.TextColor3 = Color3.fromRGB(255, 215, 0)
openBtn.Font = Enum.Font.GothamBlack
openBtn.TextScaled = true
openBtn.Text = "REWARDS"
openBtn.Parent = gui

local btnCorner = Instance.new("UICorner")
btnCorner.CornerRadius = UDim.new(0, 8)
btnCorner.Parent = openBtn

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 600, 0, 450)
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
titleLabel.Text = "DAILY REWARDS"
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.Font = Enum.Font.GothamBlack
titleLabel.TextScaled = true
titleLabel.Parent = mainFrame

local gridFrame = Instance.new("Frame")
gridFrame.Size = UDim2.new(0.95, 0, 0.7, 0) 
gridFrame.Position = UDim2.new(0.025, 0, 0.15, 0)
gridFrame.BackgroundTransparency = 1
gridFrame.Parent = mainFrame

local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = UDim2.new(0, 130, 0, 120)
gridLayout.CellPadding = UDim2.new(0, 10, 0, 10)
gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
gridLayout.VerticalAlignment = Enum.VerticalAlignment.Center
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.Parent = gridFrame


-- // WALKIE-TALKIE SYNC \\ --
closeMenusEvent.Event:Connect(function(openedMenuName)
	if openedMenuName ~= "DailyRewards" then
		mainFrame.Visible = false
	end
end)


-- // CORE LOGIC \\ --

local function refreshUI()
	local success, data = rewardAction:InvokeServer("GetData")
	if not success or not data then return end
	
	-- Clear old cards to prevent overlap
	for _, child in ipairs(gridFrame:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
	
	-- Build the 7 Day Cards
	for day, reward in ipairs(data.Rewards) do
		local card = Instance.new("TextButton") 
		card.Text = "" 
		card.AutoButtonColor = false
		card.LayoutOrder = day
		card.Parent = gridFrame
		
		local cCorner = Instance.new("UICorner")
		cCorner.CornerRadius = UDim.new(0, 8)
		cCorner.Parent = card
		
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2
		stroke.Parent = card
		
		-- Child Labels
		local dayText = Instance.new("TextLabel")
		dayText.Size = UDim2.new(1, 0, 0.3, 0)
		dayText.BackgroundTransparency = 1
		dayText.Text = "DAY " .. day
		dayText.Font = Enum.Font.GothamBold
		dayText.TextScaled = true
		dayText.Parent = card
		
		local rewardText = Instance.new("TextLabel")
		rewardText.Size = UDim2.new(1, 0, 0.4, 0)
		rewardText.Position = UDim2.new(0, 0, 0.4, 0)
		rewardText.BackgroundTransparency = 1
		rewardText.Text = reward.Display
		rewardText.Font = Enum.Font.GothamBlack
		rewardText.TextScaled = true
		rewardText.Parent = card
		
		-- // STATE LOGIC & STYLING \\ --
		local isClaimable = (day == data.Streak) and data.CanClaim
		
		if day < data.Streak then
			-- ALREADY CLAIMED
			card.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
			stroke.Color = Color3.fromRGB(80, 80, 80)
			dayText.TextColor3 = Color3.fromRGB(100, 100, 100)
			rewardText.TextColor3 = Color3.fromRGB(100, 100, 100)
			card.Interactable = false 
			
		elseif isClaimable then
			-- ACTIVE & READY
			card.BackgroundColor3 = Color3.fromRGB(40, 160, 60)
			stroke.Color = Color3.fromRGB(50, 255, 50)
			dayText.TextColor3 = Color3.fromRGB(255, 215, 0)
			rewardText.TextColor3 = reward.IsEpic and Color3.fromRGB(150, 50, 255) or Color3.fromRGB(255, 255, 255)
			card.Interactable = true 
			
			-- BIND CLICK EVENT
			card.Activated:Connect(function()
				card.Interactable = false 
				
				-- Instant UI Feedback
				card.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
				stroke.Color = Color3.fromRGB(80, 80, 80)
				rewardText.Text = "CLAIMED!"
				rewardText.TextColor3 = Color3.fromRGB(50, 255, 50)
				
				-- Network Request
				local s, msg = rewardAction:InvokeServer("Claim")
				if s then
					task.wait(0.6)
					refreshUI()
				else
					card.Interactable = true
					refreshUI()
				end
			end)
			
		elseif day == data.Streak and not data.CanClaim then
			-- WAITING ON TIMER
			card.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
			stroke.Color = Color3.fromRGB(255, 215, 0) 
			dayText.TextColor3 = Color3.fromRGB(255, 215, 0)
			rewardText.TextColor3 = reward.IsEpic and Color3.fromRGB(150, 50, 255) or Color3.fromRGB(255, 255, 255)
			card.Interactable = false
			
		else
			-- FUTURE DAYS
			card.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
			stroke.Color = reward.IsEpic and Color3.fromRGB(150, 50, 255) or Color3.fromRGB(100, 100, 100)
			dayText.TextColor3 = Color3.fromRGB(200, 200, 200)
			rewardText.TextColor3 = reward.IsEpic and Color3.fromRGB(150, 50, 255) or Color3.fromRGB(255, 255, 255)
			card.Interactable = false
		end
	end
end

-- // EVENT CONNECTIONS \\ --
openBtn.Activated:Connect(function()
	mainFrame.Visible = not mainFrame.Visible
	if mainFrame.Visible then
		closeMenusEvent:Fire("DailyRewards")
		refreshUI()
	end
end)