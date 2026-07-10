--[[
	================================================================================
	FILE: EconomyManager.lua
	DESCRIPTION: Server-side authoritative controller for the Tycoon Economy.
	             Manages extractor spawning, ore drop loops, randomized material 
	             spawns (Golden/Rare ores), purchase validations, and upgrades.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage") 
local ServerScriptService = game:GetService("ServerScriptService")

-- Relative path requires to access other Server Services
local PlayerDataManager = require(script.Parent:WaitForChild("PlayerDataManager"))
local PetManager = require(script.Parent:WaitForChild("PetManager"))
local QuestManager = require(game.ServerScriptService.Server.Services:WaitForChild("QuestManager"))

local EconomyManager = {}

-- // ASSETS & CONFIGURATION \\ --
local ExtractorTemplate = ServerStorage:WaitForChild("Assets"):WaitForChild("ExtractorTemplate")

-- Global Limits: Prevents the game economy from breaking or math errors from infinite scaling
local MIN_DROP_SPEED = 0.3
local MAX_VALUE_LEVEL = 10 

-- Extractor Progression Dictionary
local TIERS = {
	Pad_1 = { Name = "Coal", Cost = 0, BaseValue = 5, BaseSpeed = 5.0 },
	Pad_2 = { Name = "Iron", Cost = 500, BaseValue = 25, BaseSpeed = 5.0 },
	Pad_3 = { Name = "Gold", Cost = 2500, BaseValue = 150, BaseSpeed = 5.0 },
	Pad_4 = { Name = "Emerald", Cost = 12000, BaseValue = 800, BaseSpeed = 5.0 },
	Pad_5 = { Name = "Ruby", Cost = 65000, BaseValue = 4000, BaseSpeed = 5.0 },
	Pad_6 = { Name = "Sapphire", Cost = 300000, BaseValue = 25000, BaseSpeed = 5.0 },
	Pad_7 = { Name = "Diamond", Cost = 1500000, BaseValue = 100000, BaseSpeed = 5.0 },
}

-- Visual mappings for spawned ores
local MATERIAL_VISUALS = {
	Coal = { Color = BrickColor.new("Black"), Mat = Enum.Material.Slate, Light = Color3.fromRGB(50, 50, 50) },
	Iron = { Color = BrickColor.new("Dark stone grey"), Mat = Enum.Material.Metal, Light = Color3.fromRGB(150, 150, 150) },
	Gold = { Color = BrickColor.new("Bright yellow"), Mat = Enum.Material.Foil, Light = Color3.fromRGB(255, 215, 0) },
	Emerald = { Color = BrickColor.new("Bright green"), Mat = Enum.Material.Glass, Light = Color3.fromRGB(50, 255, 50) },
	Ruby = { Color = BrickColor.new("Bright red"), Mat = Enum.Material.Glass, Light = Color3.fromRGB(255, 50, 50) },
	Sapphire = { Color = BrickColor.new("Bright blue"), Mat = Enum.Material.Glass, Light = Color3.fromRGB(50, 50, 255) },
	Diamond = { Color = BrickColor.new("Cyan"), Mat = Enum.Material.Neon, Light = Color3.fromRGB(50, 255, 255) }
}


-- // CORE LOGIC: DROP GENERATION \\ --

--[[
	Initiates the continuous ore-spawning loop for a specific extractor.
	Runs on a separate thread (task.spawn) to prevent yielding the main server.
]]
local function StartDropLoop(extractor, player)
	task.spawn(function()
		-- Loop strictly continues only as long as the extractor exists in the workspace
		while extractor.Parent do
			local baseSpeed = extractor:GetAttribute("DropSpeed")
			local isOverclocked = extractor:GetAttribute("IsOverclocked")
            
			-- Apply Overclock premium modifier mathematically
			local actualSpeed = isOverclocked and (baseSpeed / 2) or baseSpeed
            
			task.wait(actualSpeed)
            
			-- Instantiate the physical drop
			local drop = Instance.new("Part")
			drop.Size = Vector3.new(1, 1, 1)
			drop.Position = extractor.DropSpawn.Position
            
			-- ==========================================
			-- RANDOM NUMBER GENERATION (RNG)
			-- ==========================================
			local dropChance = math.random(1, 100)
            
			if dropChance <= 5 then
				-- STATE: GOLDEN ORE (5% Chance)
				drop.Name = "GoldenOre"
				drop.BrickColor = BrickColor.new("New Yeller")
				drop.Material = Enum.Material.Neon
                
				-- Visual Feedback
				local light = Instance.new("PointLight")
				light.Color = Color3.fromRGB(255, 215, 0)
				light.Brightness = 2
				light.Range = 8
				light.Parent = drop
                
				-- Interaction setup
				local clickDetector = Instance.new("ClickDetector")
				clickDetector.MaxActivationDistance = 60
				clickDetector.Parent = drop
                
				clickDetector.MouseClick:Connect(function(clickingPlayer)
					if clickingPlayer == player then
						local baseValue = extractor:GetAttribute("CashValue")
						local padName = extractor:GetAttribute("PadName")
                        
						local globalMultiplier = PlayerDataManager.GetMultiplier(player)
						local petMultiplier = PetManager.GetPetMultiplier(player, padName)
                        
						-- Massive 10x payout multiplier for securing a Golden Ore
						local finalPayout = math.floor(baseValue * globalMultiplier * petMultiplier * 10)
						PlayerDataManager.AddCash(player, finalPayout)
                        
						-- Dispatch visual UI alert to the client
						ReplicatedStorage.GoldenOreAlert:FireClient(player, finalPayout, "Gold")
                        -- Add 1 point to the mining quest
						QuestManager.AddProgress(player, "MineSpecialOres", 1)
						drop:Destroy()
					end
				end)

			elseif dropChance > 5 and dropChance <= 10 then
				-- STATE: RARE CRAFTING MATERIAL (5% Chance)
				
				-- Resolve dynamic material type based on the extractor tier
				local padName = extractor:GetAttribute("PadName")
				local tierName = TIERS[padName].Name
				local visuals = MATERIAL_VISUALS[tierName]
                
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
						-- Add 1 point to the mining quest
						QuestManager.AddProgress(player, "MineSpecialOres", 1)
						drop:Destroy()
					end
				end)
				
			elseif isOverclocked then
				-- STATE: NORMAL ORE (Overclocked Visuals)
				drop.Name = "Ore"
				drop.BrickColor = BrickColor.new("Bright yellow")
				drop.Material = Enum.Material.Neon
			else
				-- STATE: NORMAL ORE (Standard Visuals)
				drop.Name = "Ore"
				drop.BrickColor = BrickColor.Random()
				drop.Material = Enum.Material.Plastic
			end
            
			drop.Parent = Workspace
			-- Memory Management: Ensure standard drops don't pile up and lag the server
			Debris:AddItem(drop, 5) 
		end
	end)
end


-- // CORE LOGIC: PURCHASING & UPGRADES \\ --

--[[
	Validates and processes extractor stat upgrades and premium buffs.
]]
function EconomyManager.ProcessUpgrade(player, extractor, upgradeType)
	local padName = extractor:GetAttribute("PadName")
	local tier = TIERS[padName]
	if not tier then return end
    
	-- Security: Ensure the player attempting the upgrade actually owns the plot
	local plot = extractor.Parent.Parent
	if plot:GetAttribute("OwnerUserId") ~= player.UserId then return end 
    
	local upgradeBaseCost = math.max(tier.Cost, 100)
    
	if upgradeType == "Value" then
		local level = extractor:GetAttribute("ValueLevel")
        
		-- Enforce maximum hardcap
		if level >= MAX_VALUE_LEVEL then return end
        
		local cost = upgradeBaseCost * level * 2
        
		if PlayerDataManager.SpendCash(player, cost) then
			-- Calculate and apply new stats
			extractor:SetAttribute("ValueLevel", level + 1)
			extractor:SetAttribute("CashValue", math.floor(extractor:GetAttribute("CashValue") * 1.5))
			PlayerDataManager.SaveUpgrade(player, padName, "ValueLevel", level + 1)
		end
        
	elseif upgradeType == "Speed" then
		local level = extractor:GetAttribute("SpeedLevel")
		local currentSpeed = extractor:GetAttribute("DropSpeed")
        
		-- Enforce minimum hardcap to prevent server lag from infinite drop speeds
		if currentSpeed > MIN_DROP_SPEED then
			local cost = upgradeBaseCost * level * 2
            
			if PlayerDataManager.SpendCash(player, cost) then
				extractor:SetAttribute("SpeedLevel", level + 1)
				extractor:SetAttribute("DropSpeed", math.max(MIN_DROP_SPEED, currentSpeed - 0.2))
				PlayerDataManager.SaveUpgrade(player, padName, "SpeedLevel", level + 1)
			end
		end
		
	elseif upgradeType == "Overclock" then
		-- Security: Prevent double-purchasing an active buff
		if extractor:GetAttribute("IsOverclocked") then return end
        
		-- Attempt Premium Currency transaction
		if PlayerDataManager.SpendVoidCrystals(player, 1) then
			extractor:SetAttribute("IsOverclocked", true)
            
			-- Schedule automatic buff expiration
			task.delay(60, function()
				if extractor and extractor.Parent then
					extractor:SetAttribute("IsOverclocked", false)
				end
			end)
		end
	end
end

--[[
	Instantiates the physical 3D model of an extractor when purchased or loaded.
]]
function EconomyManager.SpawnExtractor(player, plot, padName)
	local tier = TIERS[padName]
	local pad = plot.DropperPads:FindFirstChild(padName)
	if not pad or not tier then return end

	local profile = PlayerDataManager.GetProfile(player)
	local savedData = profile.Data.UnlockedPads[padName]
	local vLevel = savedData and savedData.ValueLevel or 1
	local sLevel = savedData and savedData.SpeedLevel or 1

	local extractor = ExtractorTemplate:Clone()
	extractor.Name = padName .. "_Extractor"
	
	-- Spatial Math: Position the model exactly 6 studs above the purchase pad
	local targetPosition = pad.CFrame + Vector3.new(0, 6, 0)
    
	-- Spatial Math: Apply a 180-degree rotation on the Y-axis so the drop chute faces outward
	local rotatedCFrame = targetPosition * CFrame.Angles(0, math.rad(180), 0)
	extractor:PivotTo(rotatedCFrame)
    
	-- Re-calculate authoritative stats based on saved database levels
	local loadedCashValue = tier.BaseValue
	for i = 2, math.min(vLevel, MAX_VALUE_LEVEL) do
		loadedCashValue = math.floor(loadedCashValue * 1.5)
	end
	
	local loadedDropSpeed = math.max(MIN_DROP_SPEED, tier.BaseSpeed - (0.2 * (sLevel - 1)))
    
	-- Apply state to attributes for UI and logic reading
	extractor:SetAttribute("PadName", padName)
	extractor:SetAttribute("BaseCost", math.max(tier.Cost, 100))
	extractor:SetAttribute("ValueLevel", vLevel)
	extractor:SetAttribute("SpeedLevel", sLevel)
	extractor:SetAttribute("CashValue", loadedCashValue)
	extractor:SetAttribute("DropSpeed", loadedDropSpeed)
    
	extractor.Parent = plot.PlacedDroppers
    
	-- Setup localized collection logic (The physical conveyor belt part)
	extractor.Collector.Touched:Connect(function(hit)
		if hit.Name == "Ore" or hit.Name == "GoldenOre" then
			local baseValue = extractor:GetAttribute("CashValue")
			local extractedPadName = extractor:GetAttribute("PadName")
            
			local globalMultiplier = PlayerDataManager.GetMultiplier(player)
			local petMultiplier = PetManager.GetPetMultiplier(player, extractedPadName)
            
			-- Apply all multipliers for final calculation
			local finalPayout = math.floor(baseValue * globalMultiplier * petMultiplier)
            
			PlayerDataManager.AddCash(player, finalPayout)
			hit:Destroy()
			
		elseif hit.Name == "RareMaterial" then
			local extractedPadName = extractor:GetAttribute("PadName")
			local tierName = TIERS[extractedPadName].Name
			
			PlayerDataManager.AddMaterial(player, tierName, 1)
			hit:Destroy()
		end
	end)
    
	-- Disable the physical purchase prompt now that the spot is occupied
	if pad:FindFirstChild("BuyPrompt") then
		pad.BuyPrompt.Enabled = false
	end
    
	-- Engage the physics engine loop
	StartDropLoop(extractor, player)
end

--[[
	Validates a new pad purchase request from the client.
]]
function EconomyManager.AttemptPurchase(player, plot, pad)
	local tier = TIERS[pad.Name]
	if not tier then return end
    
	-- Security: Cannot buy pads on another player's base
	if plot:GetAttribute("OwnerUserId") ~= player.UserId then return end
    
	local profile = PlayerDataManager.GetProfile(player)
	if not profile then return end
    
	-- Security: Prevent duplicate purchasing
	if profile.Data.UnlockedPads[pad.Name] then return end 
    
	if PlayerDataManager.SpendCash(player, tier.Cost) then
		PlayerDataManager.UnlockPad(player, pad.Name)
		EconomyManager.SpawnExtractor(player, plot, pad.Name)
	else
		-- Insufficient Funds
		warn(player.Name .. " needs $" .. tier.Cost .. " for " .. tier.Name)
	end
end

--[[
	Loops through the database and regenerates a player's base upon joining.
]]
function EconomyManager.LoadPlayerBase(player, plot)
	local profile = PlayerDataManager.GetProfile(player)
	if not profile then return end
    
	for padName, padData in pairs(profile.Data.UnlockedPads) do
		EconomyManager.SpawnExtractor(player, plot, padName)
	end
end


-- // INITIALIZATION & ROUTING \\ --

--[[
	Boots the manager, creates necessary RemoteEvents, and binds all map prompts.
]]
function EconomyManager.Init()
	-- Instantiate RemoteEvents programmatically
	upgradeEvent = Instance.new("RemoteEvent")
	upgradeEvent.Name = "UpgradeExtractorEvent"
	upgradeEvent.Parent = ReplicatedStorage

	local goldenOreEvent = Instance.new("RemoteEvent")
	goldenOreEvent.Name = "GoldenOreAlert"
	goldenOreEvent.Parent = ReplicatedStorage
    
	-- Route Upgrade Requests
	upgradeEvent.OnServerEvent:Connect(function(player, extractor, upgradeType)
		EconomyManager.ProcessUpgrade(player, extractor, upgradeType)
	end)

	-- Route UI Inventory Data Requests
	local inventoryAction = Instance.new("RemoteFunction")
	inventoryAction.Name = "InventoryAction"
	inventoryAction.Parent = ReplicatedStorage
    
	inventoryAction.OnServerInvoke = function(player, action)
		if action == "GetData" then
			local profile = PlayerDataManager.GetProfile(player)
			if profile then
				-- Return a compiled package containing everything the client UI needs
				return {
					Materials = profile.Data.Materials,
					UnlockedArmor = profile.Data.UnlockedArmor,
					EquippedArmor = profile.Data.EquippedArmor,
					
					-- // ADDED THE WEAPONS TO THE DATA PACKAGE \\ --
					UnlockedWeapons = profile.Data.UnlockedWeapons,
					EquippedWeapon = profile.Data.EquippedWeapon
				}
			end
			return nil
		end
	end

	-- Bind all physical purchase prompts in the workspace
	local plotsFolder = Workspace:WaitForChild("Plots")
    
	for _, plot in ipairs(plotsFolder:GetChildren()) do
		local dropperPads = plot:FindFirstChild("DropperPads")
		
		if dropperPads then
			for _, pad in ipairs(dropperPads:GetChildren()) do
				local prompt = pad:FindFirstChild("BuyPrompt")
				local tier = TIERS[pad.Name]
                
				if prompt and tier then
					-- Dynamically inject the cost into the UI text of the ProximityPrompt
					prompt.ActionText = "Buy " .. tier.Name .. " ($" .. tier.Cost .. ")"
					
					prompt.Triggered:Connect(function(player)
						EconomyManager.AttemptPurchase(player, plot, pad)
					end)
				end
			end
		end
	end
	
	print("[EconomyManager] Economy loops and shop initialized.")
end

return EconomyManager