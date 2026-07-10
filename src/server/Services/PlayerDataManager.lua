--[[
	================================================================================
	FILE: PlayerDataManager.lua
	DESCRIPTION: The central authoritative database for player profiles. 
	             Handles safe reading/writing of Tycoon progression, inventory 
	             management (Armor, Pets, Materials), and premium currency logic.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local ProfileService = require(script.Parent:WaitForChild("ProfileService"))
local PlotManager = require(script.Parent:WaitForChild("PlotManager"))

local PlayerDataManager = {}

-- Event dispatcher used to notify other systems (like EconomyManager) that 
-- a player's data is safely loaded and they are ready to be spawned into the game.
PlayerDataManager.OnDataLoaded = Instance.new("BindableEvent")


-- // DATABASE CONFIGURATION \\ --

-- The default schema applied to brand new players. 
local ProfileTemplate = {
	Cash = 0,
	Rebirths = 0,
	Race = "Human",
	VoidCrystals = 0,
	DailyStreak = 1,
	LastClaimTime = 0,
	QuestDay = 0, 
	DailyQuests = {},
	Materials = { 
		Coal = 0, Iron = 0, Gold = 0, Emerald = 0, Ruby = 0, Sapphire = 0, Diamond = 0,
		Refined_Coal = 0, Refined_Iron = 0, Refined_Gold = 0, Refined_Emerald = 0, 
		Refined_Ruby = 0, Refined_Sapphire = 0, Refined_Diamond = 0 
	}, 
	SwordLevel = 0,
    
	-- These are now dictionaries that will store tables of custom stats, not just true/false
	UnlockedArmor = {}, 
	UnlockedWeapons = {},
	
	-- Stores the Unique ID of the specific RNG item they equipped
	EquippedArmor = {
		Helmet = nil,     
		Chestplate = nil,
		Leggings = nil,
		Boots = nil
	},
	EquippedWeapon = nil,
	UnlockedWeapons = {},
    
	Achievements = {},
	UnlockedPads = {}, 
	OwnsPlot = false,
	UnlockedPets = {},
	EquippedPets = {} 
}

-- Initialize the ProfileStore. 
local ProfileStore = ProfileService.GetProfileStore("AbyssalVaultsData_v5", ProfileTemplate)
local Profiles = {}


-- // LEADERBOARD UI \\ --

--[[
	Constructs the standard Roblox player list interface.
]]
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

--[[
	Synchronizes the UI values with the authoritative database.
]]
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


-- // INVENTORY MANAGEMENT: ARMOR & MATERIALS \\ --

local HttpService = game:GetService("HttpService")

function PlayerDataManager.SaveForgedItem(player, itemData)
	local profile = Profiles[player] 
	if profile then
		local uniqueId = HttpService:GenerateGUID(false) 
		
		if not profile.Data.UnlockedWeapons then profile.Data.UnlockedWeapons = {} end
		if not profile.Data.UnlockedArmor then profile.Data.UnlockedArmor = {} end
		if type(profile.Data.EquippedArmor) ~= "table" then profile.Data.EquippedArmor = {} end
		
		-- SORTING LOGIC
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
		if pieceName == "Weapon" then
			if profile.Data.UnlockedWeapons[uniqueId] then
				profile.Data.EquippedWeapon = uniqueId
				return true, "Weapon Equipped!"
			end
		else
			if profile.Data.UnlockedArmor[uniqueId] then
				profile.Data.EquippedArmor[pieceName] = uniqueId
				return true, "Equipped!"
			end
		end
	end
	return false, "You don't own this!"
end

function PlayerDataManager.UnequipArmor(player, pieceName)
	local profile = Profiles[player]
	if profile then
		if pieceName == "Weapon" then
			if profile.Data.EquippedWeapon then
				profile.Data.EquippedWeapon = nil
				return true, "Weapon Unequipped!"
			end
		else
			if profile.Data.EquippedArmor[pieceName] then
				profile.Data.EquippedArmor[pieceName] = nil 
				return true, "Unequipped!"
			end
		end
	end
	return false, "Nothing to unequip!"
end

function PlayerDataManager.AddMaterial(player, materialName, amount)
	local profile = Profiles[player]
	if profile and profile.Data.Materials[materialName] ~= nil then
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

-- Safely deducts a dictionary of materials. 
-- Returns false if the player tries to exploit by forging with materials they don't have.
function PlayerDataManager.SpendMaterials(player, recipeTable)
	local profile = Profiles[player]
	if not profile then return false end
	
	-- 1. Security Check: Verify they have enough of EVERYTHING first
	for matName, costAmount in pairs(recipeTable) do
		local owned = profile.Data.Materials[matName] or 0
		if owned < costAmount then
			return false 
		end
	end
	
	-- 2. Transaction: Deduct the materials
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
    
	-- Validation Checks
	if not profile.Data.UnlockedPets[petId] then return false, "You do not own this pet!" end
	if table.find(profile.Data.EquippedPets, petId) then return false, "Already equipped!" end
	
	-- Strict Game Balancing: Limit active pets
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

-- Registers a purchased extractor pad to the save file
function PlayerDataManager.UnlockPad(player, padName)
	local profile = Profiles[player]
	if profile then
		-- Initializes the state table with default upgrade values
		profile.Data.UnlockedPads[padName] = { ValueLevel = 1, SpeedLevel = 1 }
	end
end

-- Writes specific upgrade stat modifications (like speed or value) to the database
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
	-- Validates funds before deducting to prevent negative balances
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
		-- Mathematical scaling: Base 1.0x + (0.5x per rebirth level)
		return 1 + (profile.Data.Rebirths * 0.5) 
	end
	return 1
end

function PlayerDataManager.AttemptRebirth(player, cost)
	local profile = Profiles[player]
    
	if profile and profile.Data.Cash >= cost then
		-- Calculate Premium Currency Yield BEFORE wiping the cash balance
		local conversionFactor = 1000000000 
		local earnedCrystals = math.floor(profile.Data.Cash / conversionFactor)
        
		-- Apply rewards
		profile.Data.VoidCrystals += earnedCrystals
		profile.Data.Rebirths += 1
		
		-- Wipe progression stats
		profile.Data.Cash = 0
		profile.Data.UnlockedPads = {} 
        
		updateLeaderstats(player, profile)
        
		-- Return success state and yield amount for UI display
		return true, earnedCrystals 
	end
    
	return false, 0
end


-- // LIFECYCLE & INITIALIZATION \\ --

-- Securely exposes profile data to other Server scripts (read-only)
function PlayerDataManager.GetProfile(player)
	return Profiles[player]
end

local function PlayerAdded(player)
	-- Request the data block from Roblox datastores
	local profile = ProfileStore:LoadProfileAsync("Player_" .. player.UserId)
    
	if profile ~= nil then
		profile:AddUserId(player.UserId) 
		
		-- CRITICAL: Reconcile compares the player's old save file with your new ProfileTemplate. 
		-- If you added new variables (like UnlockedPets), it silently injects them so the script doesn't crash!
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
				-- Alert all other systems that the player is ready to go
				PlayerDataManager.OnDataLoaded:Fire(player, assignedPlot)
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
		profile:Release() -- Safely commits the data to Roblox servers
	end
	PlotManager.ReturnPlot(player)
end

function PlayerDataManager.Init()
	Players.PlayerAdded:Connect(PlayerAdded)
	Players.PlayerRemoving:Connect(PlayerRemoving)
    
	-- Failsafe: Process any players who loaded into the server before this script finished booting
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(PlayerAdded, player)
	end
end

return PlayerDataManager