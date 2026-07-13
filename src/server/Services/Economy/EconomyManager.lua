--[[
	================================================================================
	FILE: EconomyManager.lua
	DESCRIPTION: Server-side authoritative controller for the Tycoon Economy.
	             Now utilizes Data Namespacing to isolate plot progression, 
	             ensuring players start fresh in new dimensions without losing 
	             their previous world bases.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local PlayerDataManager = require(Services:WaitForChild("Core"):WaitForChild("PlayerDataManager"))
local PetManager = require(Services:WaitForChild("Social_And_World"):WaitForChild("PetManager"))
local QuestManager =  require(Services:WaitForChild("Progression"):WaitForChild("QuestManager"))
local WorldConfig =  require(Services:WaitForChild("Core"):WaitForChild("WorldConfig"))

local EconomyManager = {}

-- // ASSETS & CONFIGURATION \\ --
local ExtractorTemplate = ServerStorage:WaitForChild("Assets"):WaitForChild("ExtractorTemplate")
local MIN_DROP_SPEED = 0.3
local MAX_VALUE_LEVEL = 10 

local MATERIAL_VISUALS = {
	Coal = { Color = BrickColor.new("Black"), Mat = Enum.Material.Slate, Light = Color3.fromRGB(50, 50, 50) },
	Iron = { Color = BrickColor.new("Dark stone grey"), Mat = Enum.Material.Metal, Light = Color3.fromRGB(150, 150, 150) },
	Gold = { Color = BrickColor.new("Bright yellow"), Mat = Enum.Material.Foil, Light = Color3.fromRGB(255, 215, 0) },
	Emerald = { Color = BrickColor.new("Bright green"), Mat = Enum.Material.Glass, Light = Color3.fromRGB(50, 255, 50) },
	Ruby = { Color = BrickColor.new("Bright red"), Mat = Enum.Material.Glass, Light = Color3.fromRGB(255, 50, 50) },
	Sapphire = { Color = BrickColor.new("Bright blue"), Mat = Enum.Material.Glass, Light = Color3.fromRGB(50, 50, 255) },
	Diamond = { Color = BrickColor.new("Cyan"), Mat = Enum.Material.Neon, Light = Color3.fromRGB(50, 255, 255) },
	Brimstone = { Color = BrickColor.new("Deep orange"), Mat = Enum.Material.Slate, Light = Color3.fromRGB(255, 100, 0) },
	Obsidian = { Color = BrickColor.new("Black"), Mat = Enum.Material.Glass, Light = Color3.fromRGB(30, 0, 50) },
	["Hellfire Alloy"] = { Color = BrickColor.new("Crimson"), Mat = Enum.Material.Metal, Light = Color3.fromRGB(255, 50, 0) },
	["Cursed Topaz"] = { Color = BrickColor.new("New Yeller"), Mat = Enum.Material.Neon, Light = Color3.fromRGB(200, 200, 0) },
	Bloodstone = { Color = BrickColor.new("Really red"), Mat = Enum.Material.Granite, Light = Color3.fromRGB(200, 0, 0) },
	["Soul Quartz"] = { Color = BrickColor.new("Ghost grey"), Mat = Enum.Material.Glass, Light = Color3.fromRGB(150, 200, 255) },
	["Infernal Core"] = { Color = BrickColor.new("Neon orange"), Mat = Enum.Material.Neon, Light = Color3.fromRGB(255, 150, 0) },
	["Meteor Scrap"] = { Color = BrickColor.new("Dark grey"), Mat = Enum.Material.CrackedLava, Light = Color3.fromRGB(100, 100, 100) },
	Titanium = { Color = BrickColor.new("Institutional white"), Mat = Enum.Material.Metal, Light = Color3.fromRGB(200, 200, 200) },
	["Dark Matter"] = { Color = BrickColor.new("Really black"), Mat = Enum.Material.Neon, Light = Color3.fromRGB(50, 0, 100) },
	["Plasma Emerald"] = { Color = BrickColor.new("Lime green"), Mat = Enum.Material.Neon, Light = Color3.fromRGB(0, 255, 100) },
	["Quantum Ruby"] = { Color = BrickColor.new("Hot pink"), Mat = Enum.Material.Neon, Light = Color3.fromRGB(255, 0, 150) },
	["Nebula Crystal"] = { Color = BrickColor.new("Magenta"), Mat = Enum.Material.Glass, Light = Color3.fromRGB(200, 0, 255) },
	["Nova Core"] = { Color = BrickColor.new("Cyan"), Mat = Enum.Material.Neon, Light = Color3.fromRGB(0, 255, 255) }
}


-- // CORE LOGIC: DROP GENERATION \\ --

local function StartDropLoop(extractor, player)
	task.spawn(function()
		while extractor.Parent do
			local baseSpeed = extractor:GetAttribute("DropSpeed")
			local isOverclocked = extractor:GetAttribute("IsOverclocked")
			local actualSpeed = isOverclocked and (baseSpeed / 2) or baseSpeed
            
			task.wait(actualSpeed)
            
			local drop = Instance.new("Part")
			drop.Size = Vector3.new(1, 1, 1)
			drop.Position = extractor.DropSpawn.Position
            
			local dropChance = math.random(1, 100)
            
			if dropChance <= 5 then
				drop.Name = "GoldenOre"
				drop.BrickColor = BrickColor.new("New Yeller")
				drop.Material = Enum.Material.Neon
                
				local light = Instance.new("PointLight")
				light.Color = Color3.fromRGB(255, 215, 0)
				light.Brightness = 2
				light.Range = 8
				light.Parent = drop
                
				local clickDetector = Instance.new("ClickDetector")
				clickDetector.MaxActivationDistance = 60
				clickDetector.Parent = drop
                
				clickDetector.MouseClick:Connect(function(clickingPlayer)
					if clickingPlayer == player then
						local baseValue = extractor:GetAttribute("CashValue")
						local padName = extractor:GetAttribute("PadName")
                        
						local globalMultiplier = PlayerDataManager.GetMultiplier(player)
						local petMultiplier = PetManager.GetPetMultiplier(player, padName)
                        
						local finalPayout = math.floor(baseValue * globalMultiplier * petMultiplier * 10)
						PlayerDataManager.AddCash(player, finalPayout)
                        
						ReplicatedStorage.GoldenOreAlert:FireClient(player, finalPayout, "Gold")
						QuestManager.AddProgress(player, "MineSpecialOres", 1)
						drop:Destroy()
					end
				end)

			elseif dropChance > 5 and dropChance <= 10 then
				local tierName = extractor:GetAttribute("TierName") 
				local visuals = MATERIAL_VISUALS[tierName] or MATERIAL_VISUALS["Coal"]
                
				drop.Name = "RareMaterial"
				drop.BrickColor = visuals.Color
				drop.Material = visuals.Mat
                
				local light = Instance.new("PointLight")
				light.Color = visuals.Light
				light.Brightness = 1.5
				light.Range = 6
				light.Parent = drop
                
				local clickDetector = Instance.new("ClickDetector")
				clickDetector.MaxActivationDistance = 60
				clickDetector.Parent = drop
                
				clickDetector.MouseClick:Connect(function(clickingPlayer)
					if clickingPlayer == player then
						PlayerDataManager.AddMaterial(player, tierName, 2)
						ReplicatedStorage.GoldenOreAlert:FireClient(player, 2, tierName)
						QuestManager.AddProgress(player, "MineSpecialOres", 1)
						drop:Destroy()
					end
				end)
				
			elseif isOverclocked then
				drop.Name = "Ore"
				drop.BrickColor = BrickColor.new("Bright yellow")
				drop.Material = Enum.Material.Neon
			else
				drop.Name = "Ore"
				drop.BrickColor = BrickColor.Random()
				drop.Material = Enum.Material.Plastic
			end
            
			drop.Parent = Workspace
			Debris:AddItem(drop, 5) 
		end
	end)
end


-- // CORE LOGIC: PURCHASING & UPGRADES \\ --

function EconomyManager.ProcessUpgrade(player, extractor, upgradeType)
	local padName = extractor:GetAttribute("PadName")
	local padKey = extractor:GetAttribute("PadKey") -- Retrieve the world-specific save key!
	
	local profile = PlayerDataManager.GetProfile(player)
	if not profile then return end
	
	local currentWorld = profile.Data.CurrentWorld or 1
	local tier = WorldConfig[currentWorld].Tiers[padName]
	if not tier then return end
    
	local plot = extractor.Parent.Parent
	if plot:GetAttribute("OwnerUserId") ~= player.UserId then return end 
    
	local upgradeBaseCost = math.max(tier.Cost, 100)
    
	if upgradeType == "Value" then
		local level = extractor:GetAttribute("ValueLevel")
		if level >= MAX_VALUE_LEVEL then return end
        
		local cost = upgradeBaseCost * level * 2
        
		if PlayerDataManager.SpendCash(player, cost) then
			extractor:SetAttribute("ValueLevel", level + 1)
			extractor:SetAttribute("CashValue", math.floor(extractor:GetAttribute("CashValue") * 1.5))
			-- Save using the unique key so it doesn't overwrite Earth pads!
			PlayerDataManager.SaveUpgrade(player, padKey, "ValueLevel", level + 1)
		end
        
	elseif upgradeType == "Speed" then
		local level = extractor:GetAttribute("SpeedLevel")
		local currentSpeed = extractor:GetAttribute("DropSpeed")
        
		if currentSpeed > MIN_DROP_SPEED then
			local cost = upgradeBaseCost * level * 2
            
			if PlayerDataManager.SpendCash(player, cost) then
				extractor:SetAttribute("SpeedLevel", level + 1)
				extractor:SetAttribute("DropSpeed", math.max(MIN_DROP_SPEED, currentSpeed - 0.2))
				PlayerDataManager.SaveUpgrade(player, padKey, "SpeedLevel", level + 1)
			end
		end
		
	elseif upgradeType == "Overclock" then
		if extractor:GetAttribute("IsOverclocked") then return end
        
		if PlayerDataManager.SpendVoidCrystals(player, 1) then
			extractor:SetAttribute("IsOverclocked", true)
			task.delay(60, function()
				if extractor and extractor.Parent then
					extractor:SetAttribute("IsOverclocked", false)
				end
			end)
		end
	end
end

-- We added padKey as an argument so the extractor remembers exactly which database entry it belongs to
function EconomyManager.SpawnExtractor(player, plot, padName, padKey)
	padKey = padKey or padName -- Failsafe
	
	local profile = PlayerDataManager.GetProfile(player)
	if not profile then return end
	
	local currentWorld = profile.Data.CurrentWorld or 1
	local tier = WorldConfig[currentWorld].Tiers[padName]
	
	local pad = plot.DropperPads:FindFirstChild(padName)
	if not pad or not tier then return end

	local savedData = profile.Data.UnlockedPads[padKey]
	local vLevel = savedData and savedData.ValueLevel or 1
	local sLevel = savedData and savedData.SpeedLevel or 1

	local extractor = ExtractorTemplate:Clone()
	extractor.Name = padName .. "_Extractor"
	
	local targetPosition = pad.CFrame + Vector3.new(0, 6, 0)
	local rotatedCFrame = targetPosition * CFrame.Angles(0, math.rad(180), 0)
	extractor:PivotTo(rotatedCFrame)
    
	local loadedCashValue = tier.BaseValue
	for i = 2, math.min(vLevel, MAX_VALUE_LEVEL) do
		loadedCashValue = math.floor(loadedCashValue * 1.5)
	end
	
	local loadedDropSpeed = math.max(MIN_DROP_SPEED, tier.BaseSpeed - (0.2 * (sLevel - 1)))
    
	extractor:SetAttribute("PadName", padName)
	extractor:SetAttribute("PadKey", padKey) -- We tag the 3D model so the upgrade function knows which save file to use!
	extractor:SetAttribute("TierName", tier.Name) 
	extractor:SetAttribute("BaseCost", math.max(tier.Cost, 100))
	extractor:SetAttribute("ValueLevel", vLevel)
	extractor:SetAttribute("SpeedLevel", sLevel)
	extractor:SetAttribute("CashValue", loadedCashValue)
	extractor:SetAttribute("DropSpeed", loadedDropSpeed)
    
	extractor.Parent = plot.PlacedDroppers
    
	extractor.Collector.Touched:Connect(function(hit)
		if hit.Name == "Ore" or hit.Name == "GoldenOre" then
			local baseValue = extractor:GetAttribute("CashValue")
			local extractedPadName = extractor:GetAttribute("PadName")
            
			local globalMultiplier = PlayerDataManager.GetMultiplier(player)
			local petMultiplier = PetManager.GetPetMultiplier(player, extractedPadName)
            
			local finalPayout = math.floor(baseValue * globalMultiplier * petMultiplier)
            
			PlayerDataManager.AddCash(player, finalPayout)
			hit:Destroy()
			
		elseif hit.Name == "RareMaterial" then
			local tierName = extractor:GetAttribute("TierName")
			PlayerDataManager.AddMaterial(player, tierName, 1)
			hit:Destroy()
		end
	end)
    
	if pad:FindFirstChild("BuyPrompt") then
		pad.BuyPrompt.Enabled = false
	end
    
	StartDropLoop(extractor, player)
end

function EconomyManager.AttemptPurchase(player, plot, pad)
	local profile = PlayerDataManager.GetProfile(player)
	if not profile then return end
    
	local currentWorld = profile.Data.CurrentWorld or 1
	local tier = WorldConfig[currentWorld].Tiers[pad.Name]
	if not tier then return end
    
	if plot:GetAttribute("OwnerUserId") ~= player.UserId then return end
    
	-- DATA NAMESPACING: If in World 1, keep it normal. If in World 2, tag it as Pad_1_W2.
	local padKey = currentWorld == 1 and pad.Name or (pad.Name .. "_W" .. currentWorld)
	
	if profile.Data.UnlockedPads[padKey] then return end 
    
	if PlayerDataManager.SpendCash(player, tier.Cost) then
		-- Sends the newly tagged name to the database!
		PlayerDataManager.UnlockPad(player, padKey)
		EconomyManager.SpawnExtractor(player, plot, pad.Name, padKey)
	else
		warn(player.Name .. " needs $" .. tier.Cost .. " for " .. tier.Name)
	end
end

function EconomyManager.LoadPlayerBase(player, plot)
	local profile = PlayerDataManager.GetProfile(player)
	if not profile then return end
	
	local currentWorld = profile.Data.CurrentWorld or 1
	
	local dropperPads = plot:FindFirstChild("DropperPads")
	if dropperPads then
		for _, pad in ipairs(dropperPads:GetChildren()) do
			local prompt = pad:FindFirstChild("BuyPrompt")
			local tier = WorldConfig[currentWorld].Tiers[pad.Name]
			
			if prompt and tier then
				prompt.ActionText = "Buy " .. tier.Name .. " ($" .. tier.Cost .. ")"
			end
		end
	end
    
	-- Filter the master list and only spawn extractors that belong in this dimension
	for savedKey, padData in pairs(profile.Data.UnlockedPads) do
		local padName = savedKey
		local belongsToCurrentWorld = false
		
		if currentWorld == 1 and not string.find(savedKey, "_W") then
			-- It is a legacy Earth pad (has no _W tag)
			belongsToCurrentWorld = true
		elseif string.find(savedKey, "_W" .. currentWorld) then
			-- It is an advanced dimension pad (has a tag matching our current world!)
			-- We strip the tag off so the game knows it belongs on physical Pad_1
			padName = string.split(savedKey, "_W")[1]
			belongsToCurrentWorld = true
		end
		
		if belongsToCurrentWorld then
			EconomyManager.SpawnExtractor(player, plot, padName, savedKey)
		end
	end
end


-- // INITIALIZATION & ROUTING \\ --

function EconomyManager.Init()
	local upgradeEvent = Instance.new("RemoteEvent")
	upgradeEvent.Name = "UpgradeExtractorEvent"
	upgradeEvent.Parent = ReplicatedStorage

	local goldenOreEvent = Instance.new("RemoteEvent")
	goldenOreEvent.Name = "GoldenOreAlert"
	goldenOreEvent.Parent = ReplicatedStorage
    
	upgradeEvent.OnServerEvent:Connect(function(player, extractor, upgradeType)
		EconomyManager.ProcessUpgrade(player, extractor, upgradeType)
	end)

	local inventoryAction = Instance.new("RemoteFunction")
	inventoryAction.Name = "InventoryAction"
	inventoryAction.Parent = ReplicatedStorage
    
	inventoryAction.OnServerInvoke = function(player, action)
		if action == "GetData" then
			local profile = PlayerDataManager.GetProfile(player)
			if profile then
				return {
					Materials = profile.Data.Materials,
					UnlockedArmor = profile.Data.UnlockedArmor,
					EquippedArmor = profile.Data.EquippedArmor,
					UnlockedWeapons = profile.Data.UnlockedWeapons,
					EquippedWeapon = profile.Data.EquippedWeapon
				}
			end
			return nil
		end
	end

	local plotsFolder = Workspace:WaitForChild("Plots")
    
	for _, worldFolder in ipairs(plotsFolder:GetChildren()) do
		for _, plot in ipairs(worldFolder:GetChildren()) do
			local dropperPads = plot:FindFirstChild("DropperPads")
			if dropperPads then
				for _, pad in ipairs(dropperPads:GetChildren()) do
					local prompt = pad:FindFirstChild("BuyPrompt")
					if prompt then
						prompt.Triggered:Connect(function(player)
							EconomyManager.AttemptPurchase(player, plot, pad)
						end)
					end
				end
			end
		end
	end
	
	print("[EconomyManager] Economy loops and shop initialized for Multi-World.")
end

return EconomyManager