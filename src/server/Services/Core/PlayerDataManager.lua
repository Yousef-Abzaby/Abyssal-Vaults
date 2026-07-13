--[[
	================================================================================
	FILE: PlayerDataManager.lua
	DESCRIPTION: The central authoritative database for player profiles. 
	             Upgraded to seamlessly manage weapons data routing alongside
	             armor, and handle expanded material lists across worlds.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local Players = game:GetService("Players")
local ProfileService = require(script.Parent:WaitForChild("ProfileService"))
local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local PlotManager = require(Services:WaitForChild("Social_And_World"):WaitForChild("PlotManager"))

local PlayerDataManager = {}

PlayerDataManager.OnDataLoaded = Instance.new("BindableEvent")


-- // DATABASE CONFIGURATION \\ --

local ProfileTemplate = {
	Cash = 0,
	Rebirths = 0,
	CurrentWorld = 1,
	MaxUnlockedWorld = 1,
	Race = "Human",
	CurrentClass = "None",
	ClassLevel = 1,
	UnlockedClasses = {
		Warrior = false, Mage = false, Paladin = false, Archer = false, Healer = false
	},
	ClassMastery = {
		Warrior = 0, Mage = 0, Paladin = 0, Archer = 0, Healer = 0
	},
	VoidCrystals = 0,
	DailyStreak = 1,
	LastClaimTime = 0,
	QuestDay = 0, 
	DailyQuests = {},
	
	-- Schema expanded to guarantee completely safe initialization of advanced items
	Materials = { 
		-- World 1
		Coal = 0, Iron = 0, Gold = 0, Emerald = 0, Ruby = 0, Sapphire = 0, Diamond = 0,
		Refined_Coal = 0, Refined_Iron = 0, Refined_Gold = 0, Refined_Emerald = 0, 
		Refined_Ruby = 0, Refined_Sapphire = 0, Refined_Diamond = 0,
		
		-- World 2
		Brimstone = 0, Obsidian = 0, ["Hellfire Alloy"] = 0, ["Cursed Topaz"] = 0, Bloodstone = 0, ["Soul Quartz"] = 0, ["Infernal Core"] = 0,
		Refined_Brimstone = 0, Refined_Obsidian = 0, ["Refined_Hellfire Alloy"] = 0, ["Refined_Cursed Topaz"] = 0, Refined_Bloodstone = 0, ["Refined_Soul Quartz"] = 0, ["Refined_Infernal Core"] = 0,
		
		-- World 3
		["Meteor Scrap"] = 0, Titanium = 0, ["Dark Matter"] = 0, ["Plasma Emerald"] = 0, ["Quantum Ruby"] = 0, ["Nebula Crystal"] = 0, ["Nova Core"] = 0,
		["Refined_Meteor Scrap"] = 0, Refined_Titanium = 0, ["Refined_Dark Matter"] = 0, ["Refined_Plasma Emerald"] = 0, ["Refined_Quantum Ruby"] = 0, ["Refined_Nebula Crystal"] = 0, ["Refined_Nova Core"] = 0,
	}, 
	SwordLevel = 0,
    
	UnlockedArmor = {}, 
	UnlockedWeapons = {},
	
	EquippedArmor = {
		Helmet = nil,     
		Chestplate = nil,
		Leggings = nil,
		Boots = nil
	},
	EquippedWeapon = nil,
    
	Achievements = {},
	UnlockedPads = {}, 
	OwnsPlot = false,
	UnlockedPets = {},
	EquippedPets = {} 
}

local ProfileStore = ProfileService.GetProfileStore("AbyssalVaultsData_v5", ProfileTemplate)
local Profiles = {}


-- // LEADERBOARD UI \\ --

local function createLeaderstats(player, profile)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	local cash = Instance.new("NumberValue")
	cash.Name = "Cash"
	cash.Value = profile.Data.Cash
	cash.Parent = leaderstats
    
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Value = profile.Data.Rebirths
	rebirths.Parent = leaderstats
    
	local crystals = Instance.new("IntValue")
	crystals.Name = "Void Crystals" 
	crystals.Value = profile.Data.VoidCrystals
	crystals.Parent = leaderstats
end

local function updateLeaderstats(player, profile)
	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		local cash = leaderstats:FindFirstChild("Cash")
		if cash then cash.Value = profile.Data.Cash end
        
		local rebirths = leaderstats:FindFirstChild("Rebirths")
		if rebirths then rebirths.Value = profile.Data.Rebirths end
        
		local crystals = leaderstats:FindFirstChild("Void Crystals")
		if crystals then crystals.Value = profile.Data.VoidCrystals end
	end
end


-- // INVENTORY MANAGEMENT: EQUIPMENT & MATERIALS \\ --

local HttpService = game:GetService("HttpService")

function PlayerDataManager.SaveForgedItem(player, itemData)
	local profile = Profiles[player] 
	if profile then
		local uniqueId = HttpService:GenerateGUID(false) 
		
		if not profile.Data.UnlockedWeapons then profile.Data.UnlockedWeapons = {} end
		if not profile.Data.UnlockedArmor then profile.Data.UnlockedArmor = {} end
		if type(profile.Data.EquippedArmor) ~= "table" then profile.Data.EquippedArmor = {} end
		
		if itemData.Category == "Weapon" then
			profile.Data.UnlockedWeapons[uniqueId] = itemData
		else
			profile.Data.UnlockedArmor[uniqueId] = itemData
		end
		
		return uniqueId
	end
	return nil
end

function PlayerDataManager.EquipArmor(player, uniqueId, pieceName)
	local profile = Profiles[player]
	if profile then
		if profile.Data.UnlockedArmor[uniqueId] then
			profile.Data.EquippedArmor[pieceName] = uniqueId
			return true, "Armor Equipped!"
		end
	end
	return false, "You don't own this armor piece!"
end

function PlayerDataManager.UnequipArmor(player, pieceName)
	local profile = Profiles[player]
	if profile then
		if profile.Data.EquippedArmor[pieceName] then
			profile.Data.EquippedArmor[pieceName] = nil 
			return true, "Armor Unequipped!"
		end
	end
	return false, "Nothing to unequip!"
end

-- NEW: Authoritative routing module for handling Weapon deployment mechanics
function PlayerDataManager.EquipWeapon(player, uniqueId)
	local profile = Profiles[player]
	if profile then
		if profile.Data.UnlockedWeapons[uniqueId] then
			profile.Data.EquippedWeapon = uniqueId
			return true, "Weapon Equipped!"
		end
	end
	return false, "You do not own this weapon!"
end

-- NEW: Safely handles clearing out weapon identifiers without breaking memory reference
function PlayerDataManager.UnequipWeapon(player)
	local profile = Profiles[player]
	if profile then
		if profile.Data.EquippedWeapon then
			profile.Data.EquippedWeapon = nil
			return true, "Weapon Unequipped!"
		end
	end
	return false, "No weapon currently equipped!"
end

function PlayerDataManager.AddMaterial(player, materialName, amount)
	local profile = Profiles[player]
	if profile then
		-- Failsafe: dynamically initialize any multi-world keys missing during active transitions
		if profile.Data.Materials[materialName] == nil then
			profile.Data.Materials[materialName] = 0
		end
		profile.Data.Materials[materialName] += amount
	end
end

function PlayerDataManager.GetMaterials(player)
	local profile = Profiles[player]
	if profile then
		return profile.Data.Materials
	end
	return nil
end

function PlayerDataManager.SpendMaterials(player, recipeTable)
	local profile = Profiles[player]
	if not profile then return false end
	
	for matName, costAmount in pairs(recipeTable) do
		local owned = profile.Data.Materials[matName] or 0
		if owned < costAmount then
			return false 
		end
	end
	
	for matName, costAmount in pairs(recipeTable) do
		profile.Data.Materials[matName] -= costAmount
	end
	
	return true
end


-- // INVENTORY MANAGEMENT: PETS \\ --

function PlayerDataManager.UnlockPet(player, petId)
	local profile = Profiles[player]
	if profile then
		profile.Data.UnlockedPets[petId] = true
	end
end

function PlayerDataManager.EquipPet(player, petId)
	local profile = Profiles[player]
	if not profile then return false, "Data not loaded" end
    
	if not profile.Data.UnlockedPets[petId] then return false, "You do not own this pet!" end
	if table.find(profile.Data.EquippedPets, petId) then return false, "Already equipped!" end
	
	if #profile.Data.EquippedPets >= 2 then return false, "Maximum of 2 pets equipped!" end
    
	table.insert(profile.Data.EquippedPets, petId)
	return true, "Equipped successfully!"
end

function PlayerDataManager.UnequipPet(player, petId)
	local profile = Profiles[player]
	if profile then
		local index = table.find(profile.Data.EquippedPets, petId)
		if index then 
			table.remove(profile.Data.EquippedPets, index) 
		end
	end
end


-- // TYCOON BASE MANAGEMENT \\ --

function PlayerDataManager.UnlockPad(player, padName)
	local profile = Profiles[player]
	if profile then
		profile.Data.UnlockedPads[padName] = { ValueLevel = 1, SpeedLevel = 1 }
	end
end

function PlayerDataManager.SaveUpgrade(player, padName, statName, newLevel)
	local profile = Profiles[player]
	if profile and profile.Data.UnlockedPads[padName] then
		profile.Data.UnlockedPads[padName][statName] = newLevel
	end
end


-- // ECONOMY & PROGRESSION LOGIC \\ --

function PlayerDataManager.AddCash(player, amount)
	local profile = Profiles[player]
	if profile then
		profile.Data.Cash += amount
		updateLeaderstats(player, profile)
	end
end

function PlayerDataManager.SpendCash(player, amount)
	local profile = Profiles[player]
	if profile and profile.Data.Cash >= amount then
		profile.Data.Cash -= amount
		updateLeaderstats(player, profile)
		return true
	end
	return false
end

function PlayerDataManager.SpendVoidCrystals(player, amount)
	local profile = Profiles[player]
	if profile and profile.Data.VoidCrystals >= amount then
		profile.Data.VoidCrystals -= amount
		updateLeaderstats(player, profile)
		return true
	end
	return false
end

function PlayerDataManager.GetMultiplier(player)
	local profile = Profiles[player]
	if profile then
		return 1 + (profile.Data.Rebirths * 0.5) 
	end
	return 1
end

function PlayerDataManager.AttemptRebirth(player, cost)
	local profile = Profiles[player]
    
	if profile and profile.Data.Cash >= cost then
		local conversionFactor = 1000000000 
		local earnedCrystals = math.floor(profile.Data.Cash / conversionFactor)
        
		profile.Data.VoidCrystals += earnedCrystals
		profile.Data.Rebirths += 1
		
		-- HARD RESET PURGE: Completely wipes currency, pads, materials, and locks worlds back to World 1
		profile.Data.Cash = 0
		profile.Data.UnlockedPads = {} 
		profile.Data.Materials = {}
		profile.Data.CurrentWorld = 1
		profile.Data.MaxUnlockedWorld = 1
        
		updateLeaderstats(player, profile)
        
		return true, earnedCrystals 
	end
    
	return false, 0
end

-- // CLASS PROGRESSION LOGIC \\ --
function PlayerDataManager.UnlockClass(player, className)
	local profile = Profiles[player]
	if profile then
		if profile.Data.UnlockedClasses[className] ~= nil then
			profile.Data.UnlockedClasses[className] = true
			return true
		end
	end
	return false
end

function PlayerDataManager.LevelUpMastery(player, className)
	local profile = Profiles[player]
	if profile and profile.Data.ClassMastery[className] ~= nil then
		profile.Data.ClassMastery[className] += 1
		return true, profile.Data.ClassMastery[className]
	end
	return false, 0
end


-- // LIFECYCLE & INITIALIZATION \\ --

function PlayerDataManager.GetProfile(player)
	return Profiles[player]
end

local function PlayerAdded(player)
	local profile = ProfileStore:LoadProfileAsync("Player_" .. player.UserId)
    
	if profile ~= nil then
		profile:AddUserId(player.UserId) 
		profile:Reconcile()
        
		profile:ListenToRelease(function()
			Profiles[player] = nil
			PlotManager.ReturnPlot(player)
			player:Kick("Your data was loaded on another server.")
		end)
        
		if player:IsDescendantOf(Players) then
			Profiles[player] = profile
			createLeaderstats(player, profile)
            
			local assignedPlot = PlotManager.AssignPlot(player)
			if assignedPlot then
				-- Fire the event so Main.server.lua can load the tycoon structures
				PlayerDataManager.OnDataLoaded:Fire(player, assignedPlot)
				
				-- ==========================================
				-- MULTIPLAYER SPAWNING LOGIC
				-- ==========================================
				local function teleportToPlot()
					local character = player.Character or player.CharacterAdded:Wait()
					local rootPart = character:WaitForChild("HumanoidRootPart")
					
					-- Look for a part named "SpawnLocation" inside the assigned plot
					local plotSpawn = assignedPlot:FindFirstChild("SpawnLocation") or assignedPlot:FindFirstChildOfClass("SpawnLocation")
					
					if plotSpawn then
						-- Teleport the player slightly above their plot's spawn pad
						rootPart.CFrame = plotSpawn.CFrame + Vector3.new(0, 3, 0)
					else
						warn("[PlayerDataManager] No SpawnLocation found inside " .. assignedPlot.Name)
					end
				end

				-- 1. Teleport them immediately upon joining the game
				task.spawn(teleportToPlot)
				
				-- 2. Teleport them automatically every time they respawn (after dying in the arena)
				player.CharacterAdded:Connect(function(character)
					teleportToPlot()
				end)
				-- ==========================================
			end
		else
			profile:Release()
		end
	else
		player:Kick("Failed to load data.")
	end
end

local function PlayerRemoving(player)
	local profile = Profiles[player]
	if profile ~= nil then
		profile:Release()
	end
	PlotManager.ReturnPlot(player)
end

function PlayerDataManager.Init()
	Players.PlayerAdded:Connect(PlayerAdded)
	Players.PlayerRemoving:Connect(PlayerRemoving)
    
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(PlayerAdded, player)
	end
end

return PlayerDataManager