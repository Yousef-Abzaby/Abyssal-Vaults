local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local rollAction = ReplicatedStorage:WaitForChild("RollRaceAction")
local closeMenusEvent = ReplicatedStorage:WaitForChild("CloseMenusEvent")
local RaceDictionary = require(ReplicatedStorage.Shared:WaitForChild("RaceDictionary"))

-- // THE BULLETPROOF CLEANUP \\ --
-- If an old version of this UI already exists, destroy it!
local oldUI = playerGui:FindFirstChild("RaceGui")
if oldUI then 
    oldUI:Destroy() 
end

-- // 1. CREATE THE SCREEN GUI \\ --
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "RaceGui"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

-- // 2. CREATE THE TOGGLE BUTTON \\ --
local openBtn = Instance.new("TextButton")
openBtn.Size = UDim2.new(0, 150, 0, 50)
openBtn.Position = UDim2.new(0, 20, 0.5, 0) 
openBtn.AnchorPoint = Vector2.new(0, 0.5)
openBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
openBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
openBtn.Font = Enum.Font.GothamBlack
openBtn.TextScaled = true
openBtn.Text = "RACES"
openBtn.Parent = screenGui


local btnCorner = Instance.new("UICorner")
btnCorner.CornerRadius = UDim.new(0, 8)
btnCorner.Parent = openBtn

-- // 3. CREATE THE MAIN MENU \\ --
local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 400, 0, 500)
mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
mainFrame.Visible = false
mainFrame.Parent = screenGui

closeMenusEvent.Event:Connect(function(openedMenu)
    if openedMenu ~= "Races" then mainFrame.Visible = false end
end)

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 12)
mainCorner.Parent = mainFrame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 60)
title.BackgroundTransparency = 1
title.Text = "GENETIC MUTATOR"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBlack
title.TextScaled = true
title.Parent = mainFrame

-- // 4. CURRENT RACE DISPLAY \\ --
local currentRaceLabel = Instance.new("TextLabel")
currentRaceLabel.Size = UDim2.new(0.9, 0, 0, 70) 
currentRaceLabel.Position = UDim2.new(0.05, 0, 0, 70)
currentRaceLabel.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
currentRaceLabel.Text = "Loading..."
currentRaceLabel.TextColor3 = Color3.fromRGB(200, 200, 200)

currentRaceLabel.Font = Enum.Font.GothamMedium 
currentRaceLabel.TextScaled = true
currentRaceLabel.Parent = mainFrame

local raceCorner = Instance.new("UICorner")
raceCorner.CornerRadius = UDim.new(0, 8)
raceCorner.Parent = currentRaceLabel

local uiStroke = Instance.new("UIStroke")
uiStroke.Color = Color3.fromRGB(0, 0, 0) 
uiStroke.Thickness = 1 
uiStroke.Parent = currentRaceLabel

-- // NEW: 4.5 STATS DISPLAY \\ --
local statsLabel = Instance.new("TextLabel")
statsLabel.Size = UDim2.new(0.9, 0, 0, 120)
statsLabel.Position = UDim2.new(0.05, 0, 0, 150) -- Positioned right underneath the Race Name
statsLabel.BackgroundTransparency = 1
statsLabel.Text = ""
statsLabel.TextColor3 = Color3.fromRGB(200, 255, 200)
statsLabel.Font = Enum.Font.GothamSemibold
statsLabel.TextScaled = true
statsLabel.Parent = mainFrame

-- // 5. THE ROLL BUTTON \\ --
local rollBtn = Instance.new("TextButton")
rollBtn.Size = UDim2.new(0.8, 0, 0, 60)
rollBtn.Position = UDim2.new(0.1, 0, 1, -80)
rollBtn.BackgroundColor3 = Color3.fromRGB(50, 150, 255)
rollBtn.Text = "ROLL RACE ($5000)"
rollBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
rollBtn.Font = Enum.Font.GothamBlack
rollBtn.TextScaled = true
rollBtn.Parent = mainFrame

local rollCorner = Instance.new("UICorner")
rollCorner.CornerRadius = UDim.new(0, 8)
rollCorner.Parent = rollBtn

-- // 6. LOGIC & ANIMATION \\ --
local isRolling = false

-- Math Helper: Converts 1.15 to "+15%" and 0.90 to "-10%"
local function formatStats(mults)
	local lines = {}
	for statName, value in pairs(mults) do
		-- We only want to show stats that actually change
		if value ~= 1.0 then 
			local percent = math.floor(math.abs(value - 1) * 100 + 0.5)
			
			if value > 1.0 then
				table.insert(lines, "<font color='#50FF50'>+" .. percent .. "% " .. statName .. "</font>")
			else
				table.insert(lines, "<font color='#FF5050'>-" .. percent .. "% " .. statName .. "</font>")
			end
		end
	end
	
	if #lines == 0 then return "No Stat Changes" end
	return table.concat(lines, "\n")
end

local function updateRaceDisplay(raceName)
	local raceData = RaceDictionary.Races[raceName]
	if raceData then
		local rarityData = RaceDictionary.Rarities[raceData.Rarity]
		
		-- Update the Title
		currentRaceLabel.Text = raceName .. "\n(" .. raceData.Rarity .. ")"
		currentRaceLabel.TextColor3 = rarityData.Color
		uiStroke.Color = rarityData.Color
		
		-- Update the Stats Breakdown using RichText for colors
		statsLabel.RichText = true
		statsLabel.Text = formatStats(raceData.Mults)
	end
end

openBtn.Activated:Connect(function()
    mainFrame.Visible = not mainFrame.Visible
    if mainFrame.Visible then
        closeMenusEvent:Fire("Races") -- Tells others to close!
        local currentRace = rollAction:InvokeServer("GetRace")
        if currentRace then
            updateRaceDisplay(currentRace)
        end
    end
end)

rollBtn.Activated:Connect(function()
	if isRolling then return end
	isRolling = true
	
	rollBtn.BackgroundColor3 = Color3.fromRGB(150, 150, 150)
	rollBtn.Text = "MUTATING..."
	
	-- Dramatic UI effect hides the stats while rolling
	statsLabel.Text = ""
	for i = 1, 10 do
		currentRaceLabel.Text = "???"
		currentRaceLabel.TextColor3 = Color3.fromRGB(math.random(100,255), math.random(100,255), math.random(100,255))
		task.wait(0.05)
	end
	
	local success, result, color = rollAction:InvokeServer("Roll")
	
	if success then
		rollBtn.BackgroundColor3 = Color3.fromRGB(50, 200, 50)
		rollBtn.Text = "SUCCESS!"
		updateRaceDisplay(result)
	else
		rollBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
		rollBtn.Text = result or "FAILED"
	end
	
	task.wait(1.5)
	rollBtn.BackgroundColor3 = Color3.fromRGB(50, 150, 255)
	rollBtn.Text = "ROLL RACE ($5000)"
	isRolling = false
end)