--[[
	================================================================================
	FILE: TradeController.client.lua
	DESCRIPTION: Client-side UI handler for the Trading System. Procedurally generates
	             all UI elements (Player List, Request Popup, Trade Window) and handles 
	             incoming/outgoing trade requests.
	================================================================================
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local tradeActionEvent = ReplicatedStorage:WaitForChild("TradeActionEvent")
local closeMenusEvent = ReplicatedStorage:FindFirstChild("CloseMenusEvent") -- Optional integration

-- // BULLETPROOF CLEANUP \\ --
local oldUI = playerGui:FindFirstChild("TradeGui")
if oldUI then 
	oldUI:Destroy() 
end

-- // ========================================== \\ --
-- // 1. PROCEDURAL UI SETUP
-- // ========================================== \\ --

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "TradeGui"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

-- -- SIDEBAR BUTTON -- --
local openBtn = Instance.new("TextButton")
openBtn.Size = UDim2.new(0, 150, 0, 50)
openBtn.Position = UDim2.new(0, 20, 0.5, 240)
openBtn.AnchorPoint = Vector2.new(0, 0.5)
openBtn.BackgroundColor3 = Color3.fromRGB(45, 100, 150)
openBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
openBtn.Font = Enum.Font.GothamBlack
openBtn.TextScaled = true
openBtn.Text = "TRADE"
openBtn.Parent = screenGui

local btnCorner = Instance.new("UICorner")
btnCorner.CornerRadius = UDim.new(0, 8)
btnCorner.Parent = openBtn

-- -- PLAYER LIST FRAME -- --
local playerListFrame = Instance.new("Frame")
playerListFrame.Size = UDim2.new(0, 300, 0, 400)
playerListFrame.AnchorPoint = Vector2.new(0.5, 0.5)
playerListFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
playerListFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
playerListFrame.Visible = false
playerListFrame.Parent = screenGui

local listCorner = Instance.new("UICorner")
listCorner.CornerRadius = UDim.new(0, 12)
listCorner.Parent = playerListFrame

local listTitle = Instance.new("TextLabel")
listTitle.Size = UDim2.new(1, 0, 0, 40)
listTitle.BackgroundTransparency = 1
listTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
listTitle.Font = Enum.Font.GothamBlack
listTitle.TextScaled = true
listTitle.Text = "SELECT PLAYER"
listTitle.Parent = playerListFrame

local listScroll = Instance.new("ScrollingFrame")
listScroll.Size = UDim2.new(1, -20, 1, -60)
listScroll.Position = UDim2.new(0, 10, 0, 50)
listScroll.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
listScroll.BorderSizePixel = 0
listScroll.ScrollBarThickness = 6
listScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
listScroll.Parent = playerListFrame

local listLayout = Instance.new("UIListLayout")
listLayout.Parent = listScroll
listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
listLayout.Padding = UDim.new(0, 5)

-- -- REQUEST POPUP -- --
local requestPopup = Instance.new("Frame")
requestPopup.Size = UDim2.new(0, 300, 0, 150)
requestPopup.AnchorPoint = Vector2.new(0.5, 0)
requestPopup.Position = UDim2.new(0.5, 0, 0, 20) -- Drops down from the top
requestPopup.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
requestPopup.Visible = false
requestPopup.Parent = screenGui

local popupCorner = Instance.new("UICorner")
popupCorner.CornerRadius = UDim.new(0, 12)
popupCorner.Parent = requestPopup

local requestMessage = Instance.new("TextLabel")
requestMessage.Size = UDim2.new(1, 0, 0, 80)
requestMessage.BackgroundTransparency = 1
requestMessage.TextColor3 = Color3.fromRGB(255, 255, 255)
requestMessage.Font = Enum.Font.GothamBold
requestMessage.TextScaled = true
requestMessage.Text = "Someone wants to trade!"
requestMessage.Parent = requestPopup

local acceptBtn = Instance.new("TextButton")
acceptBtn.Size = UDim2.new(0.4, 0, 0, 40)
acceptBtn.Position = UDim2.new(0.05, 0, 1, -50)
acceptBtn.BackgroundColor3 = Color3.fromRGB(80, 200, 80)
acceptBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
acceptBtn.Font = Enum.Font.GothamBold
acceptBtn.TextScaled = true
acceptBtn.Text = "ACCEPT"
acceptBtn.Parent = requestPopup
Instance.new("UICorner", acceptBtn).CornerRadius = UDim.new(0, 8)

local declineBtn = Instance.new("TextButton")
declineBtn.Size = UDim2.new(0.4, 0, 0, 40)
declineBtn.Position = UDim2.new(0.55, 0, 1, -50)
declineBtn.BackgroundColor3 = Color3.fromRGB(200, 80, 80)
declineBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
declineBtn.Font = Enum.Font.GothamBold
declineBtn.TextScaled = true
declineBtn.Text = "DECLINE"
declineBtn.Parent = requestPopup
Instance.new("UICorner", declineBtn).CornerRadius = UDim.new(0, 8)

-- -- SECURE TRADE WINDOW (3-PANEL) -- --
local tradeWindow = Instance.new("Frame")
tradeWindow.Size = UDim2.new(0, 850, 0, 500) -- Made wider to fit 3 columns
tradeWindow.AnchorPoint = Vector2.new(0.5, 0.5)
tradeWindow.Position = UDim2.new(0.5, 0, 0.5, 0)
tradeWindow.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
tradeWindow.Visible = false
tradeWindow.Parent = screenGui
Instance.new("UICorner", tradeWindow).CornerRadius = UDim.new(0, 12)

local tradeTitle = Instance.new("TextLabel")
tradeTitle.Size = UDim2.new(1, 0, 0, 40)
tradeTitle.BackgroundTransparency = 1
tradeTitle.TextColor3 = Color3.fromRGB(255, 215, 0)
tradeTitle.Font = Enum.Font.GothamBlack
tradeTitle.TextScaled = true
tradeTitle.Text = "SECURE TRADE"
tradeTitle.Parent = tradeWindow

local cancelTradeBtn = Instance.new("TextButton")
cancelTradeBtn.Size = UDim2.new(0, 100, 0, 30)
cancelTradeBtn.Position = UDim2.new(1, -110, 0, 5)
cancelTradeBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
cancelTradeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
cancelTradeBtn.Font = Enum.Font.GothamBold
cancelTradeBtn.Text = "CANCEL"
cancelTradeBtn.Parent = tradeWindow
Instance.new("UICorner", cancelTradeBtn).CornerRadius = UDim.new(0, 6)

-- Helper function to generate a panel
local function createPanel(titleText, xPosition, color)
	local panel = Instance.new("Frame")
	panel.Size = UDim2.new(0.3, 0, 0.7, 0)
	panel.Position = UDim2.new(xPosition, 0, 0.15, 0)
	panel.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
	panel.Parent = tradeWindow
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 8)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 30)
	title.BackgroundTransparency = 1
	title.TextColor3 = color
	title.Font = Enum.Font.GothamBold
	title.Text = titleText
	title.Parent = panel

	local list = Instance.new("ScrollingFrame")
	list.Size = UDim2.new(1, -10, 1, -40)
	list.Position = UDim2.new(0, 5, 0, 35)
	list.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 4
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Parent = list
	layout.Padding = UDim.new(0, 5)
	
	return list
end

-- Create the 3 columns
local inventoryList = createPanel("YOUR INVENTORY", 0.02, Color3.fromRGB(200, 200, 200))
local p1OfferList = createPanel("YOUR OFFER", 0.35, Color3.fromRGB(150, 200, 255))
local p2OfferList = createPanel("THEIR OFFER", 0.68, Color3.fromRGB(255, 150, 150))

-- // Confirm Button \\ --
local confirmTradeBtn = Instance.new("TextButton")
confirmTradeBtn.Size = UDim2.new(0.5, 0, 0, 40)
confirmTradeBtn.Position = UDim2.new(0.25, 0, 0.88, 0)
confirmTradeBtn.BackgroundColor3 = Color3.fromRGB(80, 200, 80)
confirmTradeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
confirmTradeBtn.Font = Enum.Font.GothamBlack
confirmTradeBtn.TextScaled = true
confirmTradeBtn.Text = "LOCK IN TRADE"
confirmTradeBtn.Parent = tradeWindow
Instance.new("UICorner", confirmTradeBtn).CornerRadius = UDim.new(0, 8)

-- // ========================================== \\ --
-- // 2. CORE LOGIC & EVENT CONNECTIONS
-- // ========================================== \\ --

local pendingRequester = nil

-- Toggles the Player List
openBtn.Activated:Connect(function()
	playerListFrame.Visible = not playerListFrame.Visible
	if playerListFrame.Visible and closeMenusEvent then
		closeMenusEvent:Fire("Trade")
	end
end)

if closeMenusEvent then
	closeMenusEvent.Event:Connect(function(openedMenu)
		if openedMenu ~= "Trade" then playerListFrame.Visible = false end
	end)
end

-- Populates the Player List dynamically
local function updatePlayerList()
	for _, child in ipairs(listScroll:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
	
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= localPlayer then
			local btn = Instance.new("TextButton")
			btn.Name = player.Name
			btn.Text = "Request: " .. player.Name
			btn.Size = UDim2.new(0.9, 0, 0, 40)
			btn.BackgroundColor3 = Color3.fromRGB(50, 50, 55)
			btn.TextColor3 = Color3.fromRGB(255, 255, 255)
			btn.Font = Enum.Font.GothamBold
			btn.TextScaled = true
			Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
			
			btn.Activated:Connect(function()
				btn.Text = "Sent!"
				btn.BackgroundColor3 = Color3.fromRGB(100, 100, 100)
				tradeActionEvent:FireServer("SendRequest", player)
				task.wait(2)
				if btn.Parent then
					btn.Text = "Request: " .. player.Name
					btn.BackgroundColor3 = Color3.fromRGB(50, 50, 55)
				end
			end)
			
			btn.Parent = listScroll
		end
	end
end

Players.PlayerAdded:Connect(updatePlayerList)
Players.PlayerRemoving:Connect(updatePlayerList)
updatePlayerList()

-- Handle Incoming Server Events
tradeActionEvent.OnClientEvent:Connect(function(action, data)
	if action == "ReceiveRequest" then
		pendingRequester = data
		requestMessage.Text = data .. " wants to trade!"
		requestPopup.Visible = true
		
	elseif action == "OpenTradeWindow" then
		requestPopup.Visible = false
		playerListFrame.Visible = false
		tradeWindow.Visible = true
		
		-- Data is now a table: {TargetName = "Player2", Inventory = {Iron = 10, Gold = 5}}
		tradeTitle.Text = "TRADING WITH: " .. string.upper(data.TargetName)
		
		-- Clear old inventory items
		for _, child in ipairs(inventoryList:GetChildren()) do
			if child:IsA("TextButton") then child:Destroy() end
		end
		
		-- Populate your real inventory!
		if data.Inventory then
			for matName, amount in pairs(data.Inventory) do
				if amount > 0 then
					local itemBtn = Instance.new("TextButton")
					itemBtn.Size = UDim2.new(1, 0, 0, 30)
					itemBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 55)
					itemBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
					itemBtn.Font = Enum.Font.GothamBold
					itemBtn.Text = matName .. " (x" .. amount .. ")"
					Instance.new("UICorner", itemBtn).CornerRadius = UDim.new(0, 4)
					itemBtn.Parent = inventoryList
					
					-- Clicking this will tell the server to add it to the offer
					itemBtn.Activated:Connect(function()
						tradeActionEvent:FireServer("AddItem", "Material", matName, 1)
					end)
				end
			end
		end
	elseif action == "UpdateOffers" then
		-- Clear the old offer lists
		for _, child in ipairs(p1OfferList:GetChildren()) do
			if child:IsA("TextButton") then child:Destroy() end
		end
		for _, child in ipairs(p2OfferList:GetChildren()) do
			if child:IsA("TextButton") then child:Destroy() end
		end
		
		-- Figure out which offer and readiness state is "Yours" and "Theirs" safely
		local myOffer, theirOffer
		local myReady, theirReady
		
		if data.IsPlayer1 then
			myOffer = data.P1_Offer
			theirOffer = data.P2_Offer
			myReady = data.P1_Ready
			theirReady = data.P2_Ready
		else
			myOffer = data.P2_Offer
			theirOffer = data.P1_Offer
			myReady = data.P2_Ready
			theirReady = data.P1_Ready
		end

		-- Update the Confirm button visually
		if myReady then
			confirmTradeBtn.BackgroundColor3 = Color3.fromRGB(150, 150, 150)
			confirmTradeBtn.Text = "WAITING FOR OTHER PLAYER..."
		else
			confirmTradeBtn.BackgroundColor3 = Color3.fromRGB(80, 200, 80)
			confirmTradeBtn.Text = "LOCK IN TRADE"
		end
		
		-- Draw Your Offer (Middle Column) - NOW CLICKABLE!
		for matName, amount in pairs(myOffer.Materials) do
			local itemBtn = Instance.new("TextButton")
			itemBtn.Size = UDim2.new(1, 0, 0, 30)
			itemBtn.BackgroundColor3 = myReady and Color3.fromRGB(80, 150, 80) or Color3.fromRGB(45, 100, 150)
			itemBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			itemBtn.Font = Enum.Font.GothamBold
			itemBtn.Text = matName .. " (x" .. amount .. ")"
			Instance.new("UICorner", itemBtn).CornerRadius = UDim.new(0, 4)
			itemBtn.Parent = p1OfferList
			
			-- Click to remove!
			itemBtn.Activated:Connect(function()
				if not myReady then -- Prevent editing if you already locked in
					tradeActionEvent:FireServer("RemoveItem", "Material", matName, 1)
				end
			end)
		end
		
		-- Draw Their Offer (Right Column)
		for matName, amount in pairs(theirOffer.Materials) do
			local itemBtn = Instance.new("TextButton")
			itemBtn.Size = UDim2.new(1, 0, 0, 30)
			-- Turn their items green if they have locked in
			itemBtn.BackgroundColor3 = theirReady and Color3.fromRGB(80, 150, 80) or Color3.fromRGB(150, 50, 50)
			itemBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			itemBtn.Font = Enum.Font.GothamBold
			itemBtn.Text = matName .. " (x" .. amount .. ")"
			Instance.new("UICorner", itemBtn).CornerRadius = UDim.new(0, 4)
			itemBtn.Parent = p2OfferList
		end
		
	elseif action == "CloseTradeWindow" then
		tradeWindow.Visible = false
	end
end)

-- Popup Button Logic
acceptBtn.Activated:Connect(function()
	if pendingRequester then
		local targetPlayer = Players:FindFirstChild(pendingRequester)
		if targetPlayer then
			tradeActionEvent:FireServer("AcceptRequest", targetPlayer)
		end
		requestPopup.Visible = false
		pendingRequester = nil
	end
end)

declineBtn.Activated:Connect(function()
	if pendingRequester then
		local targetPlayer = Players:FindFirstChild(pendingRequester)
		if targetPlayer then
			tradeActionEvent:FireServer("DeclineRequest", targetPlayer)
		end
		requestPopup.Visible = false
		pendingRequester = nil
	end
end)

confirmTradeBtn.Activated:Connect(function()
	tradeActionEvent:FireServer("ConfirmTrade")
end)

cancelTradeBtn.Activated:Connect(function()
	tradeActionEvent:FireServer("CancelTrade")
end)