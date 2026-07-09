local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage") 
local ServerScriptService = game:GetService("ServerScriptService")

local PlayerDataManager = require(script.Parent.PlayerDataManager)
local PetManager = require(script.Parent.PetManager)

local EconomyManager = {}

local ExtractorTemplate = ServerStorage:WaitForChild("Assets"):WaitForChild("ExtractorTemplate")

-- NEW: Global Limits to prevent game-breaking stats
local MIN_DROP_SPEED = 0.3
local MAX_VALUE_LEVEL = 10 

-- NEW: All BaseSpeeds set to 5.0
local TIERS = {
    Pad_1 = { Name = "Coal", Cost = 0, BaseValue = 5, BaseSpeed = 5.0 },
    Pad_2 = { Name = "Iron", Cost = 500, BaseValue = 25, BaseSpeed = 5.0 },
    Pad_3 = { Name = "Gold", Cost = 2500, BaseValue = 150, BaseSpeed = 5.0 },
    Pad_4 = { Name = "Emerald", Cost = 12000, BaseValue = 800, BaseSpeed = 5.0 },
    Pad_5 = { Name = "Ruby", Cost = 65000, BaseValue = 4000, BaseSpeed = 5.0 },
    Pad_6 = { Name = "Sapphire", Cost = 300000, BaseValue = 25000, BaseSpeed = 5.0 },
    Pad_7 = { Name = "Diamond", Cost = 1500000, BaseValue = 100000, BaseSpeed = 5.0 },
}

local MATERIAL_VISUALS = {
    Coal = { Color = BrickColor.new("Black"), Mat = Enum.Material.Slate, Light = Color3.fromRGB(50, 50, 50) },
    Iron = { Color = BrickColor.new("Dark stone grey"), Mat = Enum.Material.Metal, Light = Color3.fromRGB(150, 150, 150) },
    Gold = { Color = BrickColor.new("Bright yellow"), Mat = Enum.Material.Foil, Light = Color3.fromRGB(255, 215, 0) },
    Emerald = { Color = BrickColor.new("Bright green"), Mat = Enum.Material.Glass, Light = Color3.fromRGB(50, 255, 50) },
    Ruby = { Color = BrickColor.new("Bright red"), Mat = Enum.Material.Glass, Light = Color3.fromRGB(255, 50, 50) },
    Sapphire = { Color = BrickColor.new("Bright blue"), Mat = Enum.Material.Glass, Light = Color3.fromRGB(50, 50, 255) },
    Diamond = { Color = BrickColor.new("Cyan"), Mat = Enum.Material.Neon, Light = Color3.fromRGB(50, 255, 255) }
}

local upgradeEvent 

local function StartDropLoop(extractor, player)
    task.spawn(function()
        while extractor.Parent do
            local baseSpeed = extractor:GetAttribute("DropSpeed")
            local isOverclocked = extractor:GetAttribute("IsOverclocked")
            
            -- If overclocked, cut the wait time in half
            local actualSpeed = isOverclocked and (baseSpeed / 2) or baseSpeed
            
            task.wait(actualSpeed)
            
            local drop = Instance.new("Part")
            drop.Size = Vector3.new(1, 1, 1)
            drop.Position = extractor.DropSpawn.Position
            
            -- ==========================================
            -- NEW: GOLDEN ORE MECHANIC (5% Chance)
            -- ==========================================
            local dropChance = math.random(1, 100)
            
            if dropChance <= 5 then
                drop.Name = "GoldenOre"
                drop.BrickColor = BrickColor.new("New Yeller")
                drop.Material = Enum.Material.Neon
                
                -- Add a light so it immediately catches the player's eye
                local light = Instance.new("PointLight")
                light.Color = Color3.fromRGB(255, 215, 0)
                light.Brightness = 2
                light.Range = 8
                light.Parent = drop
                
                -- Make it clickable
                local clickDetector = Instance.new("ClickDetector")
                clickDetector.MaxActivationDistance = 60 -- Ensures they can click from a reasonable distance
                clickDetector.Parent = drop
                
                clickDetector.MouseClick:Connect(function(clickingPlayer)
                    if clickingPlayer == player then
                        local baseValue = extractor:GetAttribute("CashValue")
                        local padName = extractor:GetAttribute("PadName")
                        
                        local globalMultiplier = PlayerDataManager.GetMultiplier(player)
                        local petMultiplier = PetManager.GetPetMultiplier(player, padName)
                        
                        local finalPayout = math.floor(baseValue * globalMultiplier * petMultiplier * 10)
                        PlayerDataManager.AddCash(player, finalPayout)
                        
                        -- NEW: Tell the client to show the popup, and pass the payout amount!
                        ReplicatedStorage.GoldenOreAlert:FireClient(player, finalPayout, "Gold")
                        
                        drop:Destroy()
                    end
                end)

            elseif dropChance > 5 and dropChance <= 10 then
                -- 1. Identify which tier this extractor is
                local padName = extractor:GetAttribute("PadName")
                local tierName = TIERS[padName].Name
                local visuals = MATERIAL_VISUALS[tierName]
                
                -- 2. Format the rare ore based on the tier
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
                        PlayerDataManager.AddMaterial(player, tierName, 1)
                        -- Tell the UI what we grabbed (e.g., "Diamond")
                        ReplicatedStorage.GoldenOreAlert:FireClient(player, 1, tierName)
                        drop:Destroy()
                    end
                end)
            elseif isOverclocked then
                -- Normal Overclocked Visuals
                drop.Name = "Ore"
                drop.BrickColor = BrickColor.new("Bright yellow")
                drop.Material = Enum.Material.Neon
            else
                -- Standard Ore Visuals
                drop.Name = "Ore"
                drop.BrickColor = BrickColor.Random()
                drop.Material = Enum.Material.Plastic
            end
            
            drop.Parent = Workspace
            Debris:AddItem(drop, 5) 
        end
    end)
end

function EconomyManager.ProcessUpgrade(player, extractor, upgradeType)
    local padName = extractor:GetAttribute("PadName")
    local tier = TIERS[padName]
    if not tier then return end
    
    local plot = extractor.Parent.Parent
    if plot:GetAttribute("OwnerUserId") ~= player.UserId then return end 
    
    local upgradeBaseCost = math.max(tier.Cost, 100)
    
    if upgradeType == "Value" then
        local level = extractor:GetAttribute("ValueLevel")
        
        -- NEW: Block the purchase if they are at the max level
        if level >= MAX_VALUE_LEVEL then return end
        
        local cost = upgradeBaseCost * level * 2
        
        if PlayerDataManager.SpendCash(player, cost) then
            extractor:SetAttribute("ValueLevel", level + 1)
            extractor:SetAttribute("CashValue", math.floor(extractor:GetAttribute("CashValue") * 1.5))
            PlayerDataManager.SaveUpgrade(player, padName, "ValueLevel", level + 1)
        end
        
    elseif upgradeType == "Speed" then
        local level = extractor:GetAttribute("SpeedLevel")
        local currentSpeed = extractor:GetAttribute("DropSpeed")
        
        -- NEW: Check against the new 0.3 minimum
        if currentSpeed > MIN_DROP_SPEED then
            local cost = upgradeBaseCost * level * 2
            
            if PlayerDataManager.SpendCash(player, cost) then
                extractor:SetAttribute("SpeedLevel", level + 1)
                extractor:SetAttribute("DropSpeed", math.max(MIN_DROP_SPEED, currentSpeed - 0.2))
                PlayerDataManager.SaveUpgrade(player, padName, "SpeedLevel", level + 1)
            end
        end
    elseif upgradeType == "Overclock" then
        -- Prevent double-purchasing
        if extractor:GetAttribute("IsOverclocked") then return end
        
        -- Charge 1 Void Crystal
        if PlayerDataManager.SpendVoidCrystals(player, 1) then
            -- Activate the boost
            extractor:SetAttribute("IsOverclocked", true)
            
            -- Revert the boost after 60 seconds
            task.delay(60, function()
                if extractor and extractor.Parent then
                    extractor:SetAttribute("IsOverclocked", false)
                end
            end)
        end
    end
end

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
    -- 1. Get the target position (6 studs above the pad)
    local targetPosition = pad.CFrame + Vector3.new(0, 6, 0)
    
    -- 2. Apply a 180-degree rotation on the Y-axis (math.rad converts degrees to radians)
    local rotatedCFrame = targetPosition * CFrame.Angles(0, math.rad(180), 0)
    
    -- 3. Pivot the model to the new rotated position
    extractor:PivotTo(rotatedCFrame)
    
    local loadedCashValue = tier.BaseValue
    -- Safely calculate loaded values without exceeding caps
    for i = 2, math.min(vLevel, MAX_VALUE_LEVEL) do
        loadedCashValue = math.floor(loadedCashValue * 1.5)
    end
    local loadedDropSpeed = math.max(MIN_DROP_SPEED, tier.BaseSpeed - (0.2 * (sLevel - 1)))
    
    extractor:SetAttribute("PadName", padName)
    extractor:SetAttribute("BaseCost", math.max(tier.Cost, 100))
    extractor:SetAttribute("ValueLevel", vLevel)
    extractor:SetAttribute("SpeedLevel", sLevel)
    extractor:SetAttribute("CashValue", loadedCashValue)
    extractor:SetAttribute("DropSpeed", loadedDropSpeed)
    
    extractor.Parent = plot.PlacedDroppers
    
    extractor.Collector.Touched:Connect(function(hit)
        if hit.Name == "Ore" or hit.Name == "GoldenOre" then
            local baseValue = extractor:GetAttribute("CashValue")
            local padName = extractor:GetAttribute("PadName")
            
            local globalMultiplier = PlayerDataManager.GetMultiplier(player)
            
            -- NEW: Ask the PetManager if they have an active pet for this specific extractor
            local petMultiplier = PetManager.GetPetMultiplier(player, padName)
            
            -- Apply all multipliers
            local finalPayout = math.floor(baseValue * globalMultiplier * petMultiplier)
            
            PlayerDataManager.AddCash(player, finalPayout)
            hit:Destroy()
        elseif hit.Name == "RareMaterial" then
            local padName = extractor:GetAttribute("PadName")
            local tierName = TIERS[padName].Name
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
    local tier = TIERS[pad.Name]
    if not tier then return end
    
    if plot:GetAttribute("OwnerUserId") ~= player.UserId then return end
    
    local profile = PlayerDataManager.GetProfile(player)
    if not profile then return end
    
    if profile.Data.UnlockedPads[pad.Name] then return end 
    
    if PlayerDataManager.SpendCash(player, tier.Cost) then
        PlayerDataManager.UnlockPad(player, pad.Name)
        EconomyManager.SpawnExtractor(player, plot, pad.Name)
    else
        warn(player.Name .. " needs $" .. tier.Cost .. " for " .. tier.Name)
    end
end

function EconomyManager.LoadPlayerBase(player, plot)
    local profile = PlayerDataManager.GetProfile(player)
    if not profile then return end
    
    for padName, padData in pairs(profile.Data.UnlockedPads) do
        EconomyManager.SpawnExtractor(player, plot, padName)
    end
end

function EconomyManager.Init()
    upgradeEvent = Instance.new("RemoteEvent")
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
                -- Return a neat package containing everything the inventory UI needs
                return {
                    Materials = profile.Data.Materials,
                    UnlockedArmor = profile.Data.UnlockedArmor,
                    EquippedArmor = profile.Data.EquippedArmor
                }
            end
            return nil
        end
    end

    local plotsFolder = Workspace:WaitForChild("Plots")
    
    for _, plot in ipairs(plotsFolder:GetChildren()) do
        local dropperPads = plot:FindFirstChild("DropperPads")
        if dropperPads then
            for _, pad in ipairs(dropperPads:GetChildren()) do
                local prompt = pad:FindFirstChild("BuyPrompt")
                local tier = TIERS[pad.Name]
                
                if prompt and tier then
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