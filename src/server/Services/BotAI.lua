-- [[
-- 	================================================================================
-- 	FILE: BotAI.lua
-- 	DESCRIPTION: Server-side runtime controller for spawning and managing pathfinding 
-- 	             or basic line-of-sight target acquisition tracking for Trial Arena bots.
-- 	================================================================================
-- ]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BotAI = {}

-- Added a 'combatStats' table so the ArenaManager can dictate their strength!
function BotAI.SpawnBot(spawnLocationCFrame, targetPlayer, combatStats, onDeathCallback)
	local templateFolder = ReplicatedStorage:FindFirstChild("Templates")
	local botTemplate = templateFolder and templateFolder:FindFirstChild("TrialBot")
	
	if not botTemplate then
		warn("[BotAI] Missing 'TrialBot' template!")
		return nil
	end
	
	local botClone = botTemplate:Clone()
	botClone.Parent = Workspace
	botClone:SetPrimaryPartCFrame(spawnLocationCFrame)
	
	local humanoid = botClone:FindFirstChildOfClass("Humanoid")
	local rootPart = botClone:FindFirstChild("HumanoidRootPart")
	
	if humanoid and rootPart then
		-- Apply the dynamically injected stats!
		humanoid.MaxHealth = combatStats.Health or 80
		humanoid.Health = humanoid.MaxHealth
		humanoid.WalkSpeed = combatStats.Speed or 12
		
		local aiConnection
		aiConnection = game:GetService("RunService").Heartbeat:Connect(function()
			if not botClone or not botClone.Parent or humanoid.Health <= 0 then
				aiConnection:Disconnect()
				return
			end
			
			local targetChar = targetPlayer.Character
			local targetRoot = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
			
			if targetRoot then
				humanoid:MoveTo(targetRoot.Position)
				
				if (rootPart.Position - targetRoot.Position).Magnitude < 4 then
					local targetHumanoid = targetChar:FindFirstChildOfClass("Humanoid")
					if targetHumanoid and targetHumanoid.Health > 0 then
						-- Deal dynamic damage!
						local damageOutput = combatStats.Damage or 5
						local isBlocking = targetChar:GetAttribute("IsBlocking")

						if isBlocking then
							-- The Paladin successfully blocked the hit! 
							print("Block successful! 0 Damage taken.")
						else
							-- Deal normal damage
							local damageOutput = combatStats.Damage or 5
							targetHumanoid:TakeDamage(damageOutput * game:GetService("RunService").Heartbeat:Wait())
						end
					end
				end
			end
		end)
		
		humanoid.Died:Connect(function()
			if aiConnection then aiConnection:Disconnect() end
			task.wait(1)
			botClone:Destroy()
			onDeathCallback()
		end)
	end
	
	return botClone
end

return BotAI