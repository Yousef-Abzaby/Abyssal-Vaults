-- TitanBossAI.lua
local TitanBossAI = {}

-- We pass the physical 3D boss into the brain
function TitanBossAI.StartBrain(boss)
    
    -- Cleanly assign the variables using the 'boss' parameter
    local humanoid = boss:WaitForChild("Humanoid")
    local rootPart = boss:WaitForChild("HumanoidRootPart")
    
    -- Updated relative path to find the AchievementManager in the same Services folder!
    local AchievementManager = require(script.Parent:WaitForChild("AchievementManager"))

    local BASE_DAMAGE = 40
    local ATTACK_RANGE = 12
    local ATTACK_COOLDOWN = 2.5
    local PARRY_WINDOW = 0.3

    -- ==========================================
    -- THE AGGRO (THREAT) SYSTEM
    -- ==========================================
    local threatTable = {}

    humanoid.HealthChanged:Connect(function(newHealth)
        local tag = humanoid:FindFirstChild("creator")
        if tag and tag.Value then
            local attacker = tag.Value
            local damageTaken = humanoid.MaxHealth - newHealth 

            if not threatTable[attacker] then
                threatTable[attacker] = 0
            end
            threatTable[attacker] += 10 
        end
    end)

    local function getHighestThreatTarget()
        local highestThreat = 0
        local bestTarget = nil

        for player, threat in pairs(threatTable) do
            if player and player.Character and player.Character:FindFirstChild("Humanoid") then
                local targetHum = player.Character.Humanoid
                if targetHum.Health > 0 then
                    if threat > highestThreat then
                        highestThreat = threat
                        bestTarget = player.Character
                    end
                else
                    threatTable[player] = nil 
                end
            end
        end

        return bestTarget
    end

    -- ==========================================
    -- BOSS COMBAT LOOP
    -- ==========================================
    while task.wait(0.5) do
        if humanoid.Health <= 0 then break end

        local target = getHighestThreatTarget()

        if not target then
            local closestDist = math.huge
            for _, player in ipairs(game.Players:GetPlayers()) do
                local char = player.Character
                if char and char:FindFirstChild("HumanoidRootPart") and char:FindFirstChild("Humanoid").Health > 0 then
                    local dist = (char.HumanoidRootPart.Position - rootPart.Position).Magnitude
                    if dist < closestDist and dist < 100 then 
                        closestDist = dist
                        target = char
                    end
                end
            end
        end

        if target then
            humanoid:MoveTo(target.HumanoidRootPart.Position)
            local dist = (target.HumanoidRootPart.Position - rootPart.Position).Magnitude

            if dist <= ATTACK_RANGE then
                for _, part in ipairs(boss:GetChildren()) do
                    if part:IsA("BasePart") then part.Color = Color3.fromRGB(255, 50, 50) end
                end

                task.wait(0.5) 

                local newDist = (target.HumanoidRootPart.Position - rootPart.Position).Magnitude
                if newDist <= ATTACK_RANGE and humanoid.Health > 0 then
                    local targetHumanoid = target:FindFirstChild("Humanoid")
                    local isBlocking = target:GetAttribute("IsBlocking")
                    local blockStartTime = target:GetAttribute("BlockStartTime") or 0
                    local timeSinceBlock = os.clock() - blockStartTime

                    if isBlocking then
                        if timeSinceBlock <= PARRY_WINDOW then
                            print("BOSS PARRIED BY", target.Name)
                            humanoid:TakeDamage(BASE_DAMAGE * 0.5)

                            local targetPlayer = game.Players:GetPlayerFromCharacter(target)
                            if targetPlayer then
                                AchievementManager.Award(targetPlayer, "Untouchable")
                            end

                            task.wait(2) 
                        else
                            targetHumanoid:TakeDamage(BASE_DAMAGE * 0.5)
                        end
                    else
                        targetHumanoid:TakeDamage(BASE_DAMAGE)
                    end
                end

                for _, part in ipairs(boss:GetChildren()) do
                    if part:IsA("BasePart") then part.Color = Color3.fromRGB(163, 162, 165) end
                end

                task.wait(ATTACK_COOLDOWN)
            end
        end
    end

    -- ==========================================
    -- BOSS DEATH
    -- ==========================================
    print("BOSS DEFEATED!")
    for player, threat in pairs(threatTable) do
        if player then
            print(player.Name .. " helped kill the boss! Giving them rewards...")
        end
    end
    task.wait(3)
    boss:Destroy()
end

return TitanBossAI