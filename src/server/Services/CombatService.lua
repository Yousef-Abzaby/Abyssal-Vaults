local CombatService = {}

-- Bring in the AchievementManager at the top so it's ready!
local AchievementManager = require(script.Parent:WaitForChild("AchievementManager"))

function CombatService.BindSword(tool)
    local hitbox = tool:WaitForChild("Hitbox")

    local ServerFolder = game:GetService("ServerScriptService"):WaitForChild("Server")
    local AchievementManager = require(ServerFolder.Services:WaitForChild("AchievementManager"))

    -- ==========================================
    -- CREATE / FIND REMOTE EVENTS
    -- ==========================================
    -- This safely creates the events so neither script freezes waiting for them!
    local combatEvent = tool:FindFirstChild("CombatEvent") or Instance.new("RemoteEvent")
    combatEvent.Name = "CombatEvent"
    combatEvent.Parent = tool

    local blockEvent = tool:FindFirstChild("BlockEvent") or Instance.new("RemoteEvent")
    blockEvent.Name = "BlockEvent"
    blockEvent.Parent = tool


    local BASE_DAMAGE = 15
    local DAMAGE_PER_LEVEL = 10 
    local PARRY_WINDOW = 0.3 -- You have 0.3 seconds to get a perfect parry

    -- ==========================================
    -- BLOCK STATE MANAGER
    -- ==========================================
    blockEvent.OnServerEvent:Connect(function(player, isBlocking)
        if tool.Parent ~= player.Character then return end

        local character = player.Character
        if isBlocking then
            -- Stamp the character with the exact millisecond they raised their guard
            character:SetAttribute("IsBlocking", true)
            character:SetAttribute("BlockStartTime", os.clock())
        else
            character:SetAttribute("IsBlocking", false)
        end
    end)

    -- ==========================================
    -- HIT DETECTION & DAMAGE
    -- ==========================================
    combatEvent.OnServerEvent:Connect(function(player)
        if tool.Parent ~= player.Character then return end

        local character = player.Character
        local level = tool:GetAttribute("DamageLevel") or 0
        local finalDamage = BASE_DAMAGE + (level * DAMAGE_PER_LEVEL)

        local overlapParams = OverlapParams.new()
        overlapParams.FilterDescendantsInstances = {character}
        overlapParams.FilterType = Enum.RaycastFilterType.Exclude

        local partsInHitbox = workspace:GetPartsInPart(hitbox, overlapParams)
        local hitCharacters = {} 

        for _, part in ipairs(partsInHitbox) do
            local enemyModel = part:FindFirstAncestorOfClass("Model")

            if enemyModel and not hitCharacters[enemyModel] then
                local enemyHumanoid = enemyModel:FindFirstChild("Humanoid")

                if enemyHumanoid and enemyHumanoid.Health > 0 then
                    hitCharacters[enemyModel] = true

                    -- Check the enemy's block status
                    local isEnemyBlocking = enemyModel:GetAttribute("IsBlocking")
                    local blockStartTime = enemyModel:GetAttribute("BlockStartTime") or 0
                    local timeSinceBlock = os.clock() - blockStartTime

                    if isEnemyBlocking then
                        if timeSinceBlock <= PARRY_WINDOW then
                            -- PERFECT PARRY (0 Damage)
                            print("PERFECT PARRY!")

                            -- AWARD THE ACHIEVEMENT!
                            -- Look up the actual Player attached to the DEFENDER that just parried
                            local targetPlayer = game.Players:GetPlayerFromCharacter(enemyModel) 

                            -- If it found a real player (and not another dummy), give them the achievement!
                            if targetPlayer then
                                AchievementManager.Award(targetPlayer, "Untouchable")
                            end

                            -- Optional: Create a blue spark to show the parry
                            local spark = Instance.new("Part")
                            spark.Size = Vector3.new(2, 2, 2)
                            spark.Color = Color3.fromRGB(50, 200, 255)
                            spark.Material = Enum.Material.Neon
                            spark.Anchored = true
                            spark.CanCollide = false
                            spark.Position = part.Position
                            spark.Parent = workspace
                            task.delay(0.1, function() spark:Destroy() end)

                        else
                            -- NORMAL BLOCK (50% Damage)
                            print("BLOCKED!")
                            enemyHumanoid:TakeDamage(finalDamage * 0.5)

                            -- Optional: Create a yellow spark for a block
                            local spark = Instance.new("Part")
                            spark.Size = Vector3.new(1, 1, 1)
                            spark.Color = Color3.fromRGB(255, 215, 0)
                            spark.Material = Enum.Material.Neon
                            spark.Anchored = true
                            spark.CanCollide = false
                            spark.Position = part.Position
                            spark.Parent = workspace
                            task.delay(0.1, function() spark:Destroy() end)
                        end
                    else
                        -- CLEAN HIT (100% Damage)
                        -- Create a tag
                        local tag = Instance.new("ObjectValue")
                        tag.Name = "creator"
                        tag.Value = player
                        tag.Parent = enemyHumanoid
                        game.Debris:AddItem(tag, 2) -- Deletes the tag after 2 seconds to keep it clean

                        -- Deal the damage
                        enemyHumanoid:TakeDamage(finalDamage)

                        local impact = Instance.new("Part")
                        impact.Size = Vector3.new(1, 1, 1)
                        impact.Color = Color3.fromRGB(255, 50, 50)
                        impact.Material = Enum.Material.Neon
                        impact.Anchored = true
                        impact.CanCollide = false
                        impact.Position = part.Position
                        impact.Parent = workspace
                        task.delay(0.1, function() impact:Destroy() end)
                    end
                end
            end
        end
    end)
end

return CombatService