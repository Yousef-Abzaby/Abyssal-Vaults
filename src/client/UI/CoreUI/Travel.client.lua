local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local travelAction = ReplicatedStorage:WaitForChild("TravelWorldAction")

-- // THE BULLETPROOF CLEANUP \\ --
-- If an old version of this UI already exists, destroy it!
local oldUI = playerGui:FindFirstChild("TravelGui")
if oldUI then 
    oldUI:Destroy() 
end

-- // PROCEDURAL UI SETUP \\ --
local gui = Instance.new("ScreenGui")
gui.Name = "TravelGui"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 400, 0, 450)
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
titleLabel.Text = "DIMENSIONAL TRAVEL"
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.Font = Enum.Font.GothamBlack
titleLabel.TextScaled = true
titleLabel.Parent = mainFrame

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 35, 0, 35)
closeBtn.Position = UDim2.new(1, -45, 0, 12)
closeBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.Text = "X"
closeBtn.TextScaled = true
closeBtn.Parent = mainFrame

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 8)
closeCorner.Parent = closeBtn

local feedbackText = Instance.new("TextLabel")
feedbackText.Size = UDim2.new(1, 0, 0, 30)
feedbackText.Position = UDim2.new(0, 0, 1, 10)
feedbackText.BackgroundTransparency = 1
feedbackText.TextColor3 = Color3.fromRGB(255, 100, 100)
feedbackText.Font = Enum.Font.GothamBold
feedbackText.TextScaled = true
feedbackText.Text = ""
feedbackText.Parent = mainFrame

local listFrame = Instance.new("ScrollingFrame")
listFrame.Size = UDim2.new(0.9, 0, 1, -90) 
listFrame.Position = UDim2.new(0.05, 0, 0, 70)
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

-- Configuration matches the server requirements
local WORLDS_UI_DATA = {
	{ Id = 1, Name = "Earth", CostText = "Starter World" },
	{ Id = 2, Name = "The Underworld", CostText = "$5,000,000 to Unlock" },
	{ Id = 3, Name = "The Void Station", CostText = "$50,000,000 to Unlock" }
}

-- // CORE LOGIC \\ --

local function refreshCards(maxWorld)
	-- Clear old cards
	for _, child in ipairs(listFrame:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	
	for _, worldData in ipairs(WORLDS_UI_DATA) do
		local card = Instance.new("Frame")
		card.Size = UDim2.new(1, -10, 0, 90)
		card.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
		card.LayoutOrder = worldData.Id
		card.Parent = listFrame
		
		local cCorner = Instance.new("UICorner")
		cCorner.CornerRadius = UDim.new(0, 8)
		cCorner.Parent = card
		
		local wTitle = Instance.new("TextLabel")
		wTitle.Size = UDim2.new(0.6, 0, 0.45, 0)
		wTitle.Position = UDim2.new(0.05, 0, 0.1, 0)
		wTitle.BackgroundTransparency = 1
		wTitle.Text = "World " .. worldData.Id .. ": " .. worldData.Name
		wTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
		wTitle.Font = Enum.Font.GothamBold
		wTitle.TextXAlignment = Enum.TextXAlignment.Left
		wTitle.TextScaled = true
		wTitle.Parent = card
		
		local wReq = Instance.new("TextLabel")
		wReq.Size = UDim2.new(0.6, 0, 0.35, 0)
		wReq.Position = UDim2.new(0.05, 0, 0.55, 0)
		wReq.BackgroundTransparency = 1
		wReq.Text = worldData.CostText
		wReq.TextColor3 = Color3.fromRGB(150, 255, 150)
		wReq.Font = Enum.Font.GothamMedium
		wReq.TextXAlignment = Enum.TextXAlignment.Left
		wReq.TextScaled = true
		wReq.Parent = card
		
		local actionBtn = Instance.new("TextButton")
		actionBtn.Size = UDim2.new(0.25, 0, 0.6, 0)
		actionBtn.Position = UDim2.new(0.7, 0, 0.2, 0)
		actionBtn.Font = Enum.Font.GothamBlack
		actionBtn.TextScaled = true
		actionBtn.Parent = card
		
		local btnCorner = Instance.new("UICorner")
		btnCorner.CornerRadius = UDim.new(0, 8)
		btnCorner.Parent = actionBtn
		
		-- Dynamic Button States
		if worldData.Id <= maxWorld then
			-- STATE: ALREADY UNLOCKED (Ready to Travel)
			actionBtn.Text = "TRAVEL"
			actionBtn.BackgroundColor3 = Color3.fromRGB(50, 150, 255)
			actionBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			
			actionBtn.Activated:Connect(function()
				feedbackText.Text = "Teleporting..."
				feedbackText.TextColor3 = Color3.fromRGB(200, 200, 200)
				local success, msg = travelAction:InvokeServer("Travel", worldData.Id)
				feedbackText.Text = msg
				if success then
					task.wait(0.5)
					mainFrame.Visible = false
				else
					feedbackText.TextColor3 = Color3.fromRGB(255, 100, 100)
				end
			end)
			
		elseif worldData.Id == maxWorld + 1 then
			-- STATE: NEXT WORLD (Needs Unlocking)
			actionBtn.Text = "UNLOCK"
			actionBtn.BackgroundColor3 = Color3.fromRGB(255, 200, 50)
			actionBtn.TextColor3 = Color3.fromRGB(20, 20, 20)
			
			actionBtn.Activated:Connect(function()
				feedbackText.Text = "Attempting to unlock..."
				feedbackText.TextColor3 = Color3.fromRGB(200, 200, 200)
				
				local success, msg = travelAction:InvokeServer("Unlock", worldData.Id)
				feedbackText.Text = msg
				if success then
					feedbackText.TextColor3 = Color3.fromRGB(100, 255, 100)
					-- Instantly refresh the UI so the button turns into a Blue Travel button!
					local fetchSuccess, data = travelAction:InvokeServer("GetInfo")
					if fetchSuccess then refreshCards(data.MaxWorld) end
				else
					feedbackText.TextColor3 = Color3.fromRGB(255, 100, 100)
				end
			end)
			
		else
			-- STATE: LOCKED (Two or more worlds ahead)
			actionBtn.Text = "LOCKED"
			actionBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 55)
			actionBtn.TextColor3 = Color3.fromRGB(150, 150, 150)
			actionBtn.Interactable = false
		end
	end
end

closeBtn.Activated:Connect(function()
	mainFrame.Visible = false
end)

-- // LOOKUP LOGIC FOR MULTIPLE NPCs \\ --
task.spawn(function()
	-- Listen for whenever a ProximityPrompt is triggered anywhere in the Workspace
	game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt, promptPlayer)
		if promptPlayer == player and string.find(prompt.Parent.Name, "TravelNPC") then
			feedbackText.Text = "Loading network data..."
			mainFrame.Visible = true
			
			local success, data = travelAction:InvokeServer("GetInfo")
			if success then
				feedbackText.Text = ""
				refreshCards(data.MaxWorld)
			end
		end
	end)
end)