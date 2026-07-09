local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local ProfileService = require(script.Parent.ProfileService)
local PlotManager = require(script.Parent.PlotManager)

local PlayerDataManager = {}

PlayerDataManager.OnDataLoaded = Instance.new("BindableEvent")

local ProfileTemplate = {
    Cash = 0,
    Rebirths = 0,
    VoidCrystals = 0,
    Materials = { Coal = 0, Iron = 0, Gold = 0, Emerald = 0, Ruby = 0, Sapphire = 0, Diamond = 0 }, 
    SwordLevel = 0,
    
    -- NEW: Armor Tracking
    UnlockedArmor = {}, -- Tracks what they own (e.g., ["Coal_Helmet"] = true)
    EquippedArmor = {
        Helmet = nil,     -- Will store strings like "Coal", "Iron", etc.
        Chestplate = nil,
        Leggings = nil,
        Boots = nil
    },
    
    Achievements = {},
    UnlockedPads = {}, 
    OwnsPlot = false,
    UnlockedPets = {},
    EquippedPets = {} 
}

local ProfileStore = ProfileService.GetProfileStore("AbyssalVaultsData_v3", ProfileTemplate)
local Profiles = {}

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
    
    -- NEW: Add Void Crystals to Leaderboard
    local crystals = Instance.new("IntValue")
    crystals.Name = "Void Crystals" -- This is the display name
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
        
        -- NEW: Update Void Crystals on screen
        local crystals = leaderstats:FindFirstChild("Void Crystals")
        if crystals then crystals.Value = profile.Data.VoidCrystals end
    end
end

function PlayerDataManager.UnlockArmor(player, materialName, pieceName)
    local profile = Profiles[player]
    if profile then
        local armorId = materialName .. "_" .. pieceName
        profile.Data.UnlockedArmor[armorId] = true
    end
end

function PlayerDataManager.EquipArmor(player, materialName, pieceName)
    local profile = Profiles[player]
    if profile then
        local armorId = materialName .. "_" .. pieceName
        -- Make sure they actually own it before equipping!
        if profile.Data.UnlockedArmor[armorId] then
            profile.Data.EquippedArmor[pieceName] = materialName
            return true, "Equipped!"
        end
    end
    return false, "You don't own this!"
end

function PlayerDataManager.UnequipArmor(player, pieceName)
    local profile = Profiles[player]
    if profile then
        if profile.Data.EquippedArmor[pieceName] then
            profile.Data.EquippedArmor[pieceName] = nil -- Clears the slot
            return true, "Unequipped!"
        end
    end
    return false, "Nothing to unequip!"
end

-- Secure Economy Functions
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

function PlayerDataManager.GetMultiplier(player)
    local profile = Profiles[player]
    if profile then
        -- 1 Rebirth = 1.5x cash, 2 Rebirths = 2.0x cash, etc.
        return 1 + (profile.Data.Rebirths * 0.5) 
    end
    return 1
end

function PlayerDataManager.AttemptRebirth(player, cost)
    local profile = Profiles[player]
    
    if profile and profile.Data.Cash >= cost then
        -- NEW: Calculate the Void Crystals BEFORE wiping the cash
        local conversionFactor = 1000000000 
        local earnedCrystals = math.floor(profile.Data.Cash / conversionFactor)
        
        -- Apply the rewards and wipe the base
        profile.Data.VoidCrystals += earnedCrystals
        profile.Data.Cash = 0
        profile.Data.Rebirths += 1
        profile.Data.UnlockedPads = {} 
        
        updateLeaderstats(player, profile)
        
        -- Return true, plus the amount they earned so we can print it
        return true, earnedCrystals 
    end
    
    return false, 0
end

-- NEW: Spend Premium Currency
function PlayerDataManager.SpendVoidCrystals(player, amount)
    local profile = Profiles[player]
    if profile and profile.Data.VoidCrystals >= amount then
        profile.Data.VoidCrystals -= amount
        updateLeaderstats(player, profile)
        return true
    end
    return false
end

-- NEW: Pet Inventory Management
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


function PlayerDataManager.AddVoidite(player, amount)
    local profile = Profiles[player]
    if profile then
        profile.Data.Voidite += amount
        -- Optional: Update a leaderstat here if you want it on the player list
    end
end

-- Add this right below your SpendVoidCrystals function
function PlayerDataManager.AddMaterial(player, materialName, amount)
    local profile = Profiles[player]
    if profile and profile.Data.Materials[materialName] ~= nil then
        profile.Data.Materials[materialName] += amount
    end
end

-- Used by the UI to read the inventory
function PlayerDataManager.GetMaterials(player)
    local profile = Profiles[player]
    if profile then
        return profile.Data.Materials
    end
    return nil
end

-- NEW: Safe function to register a new pad
function PlayerDataManager.UnlockPad(player, padName)
    local profile = Profiles[player]
    if profile then
        -- Initialize the dictionary with default levels
        profile.Data.UnlockedPads[padName] = { ValueLevel = 1, SpeedLevel = 1 }
    end
end

-- NEW: Safe function to save an upgrade
function PlayerDataManager.SaveUpgrade(player, padName, statName, newLevel)
    local profile = Profiles[player]
    if profile and profile.Data.UnlockedPads[padName] then
        profile.Data.UnlockedPads[padName][statName] = newLevel
    end
end

function PlayerDataManager.GetProfile(player)
    return Profiles[player]
end

-- Lifecycle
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
            
            -- NEW: Build the leaderboard immediately after data loads
            createLeaderstats(player, profile)
            
            local assignedPlot = PlotManager.AssignPlot(player)
            if assignedPlot then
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