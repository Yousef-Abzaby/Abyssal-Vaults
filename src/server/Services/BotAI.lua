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

function BotAI.SpawnBot(spawnLocationCFrame, targetPlayer, onDeathCallback)
	local templateFolder = ReplicatedStorage:FindFirstChild("Templates")
	local botTemplate = templateFolder and templateFolder:FindFirstChild("TrialBot")
	
	if not botTemplate then
		warn("[BotAI] Missing 'TrialBot' template inside ReplicatedStorage.Templates!")
		return nil
	end
	
	local botClone = botTemplate:Clone()
	botClone.Parent = Workspace
	botClone:SetPrimaryPartCFrame(spawnLocationCFrame)
	
	local humanoid = botClone:FindFirstChildOfClass("Humanoid")
	local rootPart = botClone:FindFirstChild("HumanoidRootPart")
	
	if humanoid and rootPart then
		-- Set reasonable trial difficulty values
		humanoid.MaxHealth = 80
		humanoid.Health = humanoid.MaxHealth
		humanoid.WalkSpeed = 12
		
		-- Simple authoritative tracking routine loop
		local aiConnection
		aiConnection = game:GetService("RunService").Heartbeat:Connect(function()
			if not botClone or not botClone.Parent or humanoid.Health <= 0 then
				aiConnection:Disconnect()
				return
			end
			
			local targetChar = targetPlayer.Character
			local targetRoot = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
			
			if targetRoot then
				-- Direct look-at alignment vectors
				humanoid:MoveTo(targetRoot.Position)
				
				-- Deal simple touch contact damage if close enough
				if (rootPart.Position - targetRoot.Position).Magnitude < 4 then
					local targetHumanoid = targetChar:FindFirstChildOfClass("Humanoid")
					if targetHumanoid and targetHumanoid.Health > 0 then
						targetHumanoid:TakeDamage(5 * game:GetService("RunService").Heartbeat:Wait())
					end
				end
			end
		end)
		
		-- Listen for weapon elimination events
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