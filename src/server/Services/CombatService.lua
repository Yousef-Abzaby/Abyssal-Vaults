--[[
	================================================================================
	FILE: CombatService.lua
	DESCRIPTION: Manages server-side melee combat logic. Binds dynamic hitboxes, 
	             validates block/parry timing, processes damage calculation, and 
	             awards achievements for precise defensive maneuvers.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local Debris = game:GetService("Debris")

-- Loads the manager once at the module level so it's globally available
local AchievementManager = require(script.Parent:WaitForChild("AchievementManager"))

local CombatService = {}

-- // CONSTANTS & BALANCING \\ --
local BASE_DAMAGE = 15
local DAMAGE_PER_LEVEL = 10 
local PARRY_WINDOW = 0.3 -- The strict 300ms window required to trigger a Perfect Parry


-- // CORE LOGIC \\ --

--[[
	Injects server-side combat logic into a physical tool.
	@param tool (Tool) - The weapon being bound to this service.
]]
function CombatService.BindSword(tool)
	local hitbox = tool:WaitForChild("Hitbox")

	-- ==========================================
	-- NETWORK EVENT INITIALIZATION
	-- ==========================================
	-- We use FindFirstChild or Instance.new to safely create these events. 
	-- This ensures we never accidentally create duplicates if the sword is dropped and picked up again.
	local combatEvent = tool:FindFirstChild("CombatEvent") or Instance.new("RemoteEvent")
	combatEvent.Name = "CombatEvent"
	combatEvent.Parent = tool

	local blockEvent = tool:FindFirstChild("BlockEvent") or Instance.new("RemoteEvent")
	blockEvent.Name = "BlockEvent"
	blockEvent.Parent = tool


	-- ==========================================
	-- BLOCK STATE MANAGEMENT
	-- ==========================================
	blockEvent.OnServerEvent:Connect(function(player, isBlocking)
		-- Security check: Ensure the player firing the event is actually holding the weapon
		if tool.Parent ~= player.Character then return end

		local character = player.Character
		if isBlocking then
			-- os.clock() provides microsecond-perfect server time. 
			-- We stamp this onto the character so we can mathematically verify parries later.
			character:SetAttribute("IsBlocking", true)
			character:SetAttribute("BlockStartTime", os.clock())
		else
			character:SetAttribute("IsBlocking", false)
		end
	end)


	-- ==========================================
	-- HIT DETECTION & DAMAGE RESOLUTION
	-- ==========================================
	combatEvent.OnServerEvent:Connect(function(player)
		if tool.Parent ~= player.Character then return end

		local character = player.Character
		
		-- Calculate total damage based on Blacksmith upgrades
		local level = tool:GetAttribute("DamageLevel") or 0
		local finalDamage = BASE_DAMAGE + (level * DAMAGE_PER_LEVEL)

		-- Spatial Query setup. This is vastly superior to the laggy ".Touched" event.
		-- We exclude the attacker's own body so they can't accidentally hit themselves.
		local overlapParams = OverlapParams.new()
		overlapParams.FilterDescendantsInstances = {character}
		overlapParams.FilterType = Enum.RaycastFilterType.Exclude

		-- Perform the 3D spatial check
		local partsInHitbox = workspace:GetPartsInPart(hitbox, overlapParams)
		local hitCharacters = {} 

		for _, part in ipairs(partsInHitbox) do
			local enemyModel = part:FindFirstAncestorOfClass("Model")

			-- Ensure we hit a valid enemy, and that we haven't already hit them in this exact swing
			if enemyModel and not hitCharacters[enemyModel] then
				local enemyHumanoid = enemyModel:FindFirstChild("Humanoid")

				if enemyHumanoid and enemyHumanoid.Health > 0 then
					-- Register the hit to prevent double-damage
					hitCharacters[enemyModel] = true

					-- Read the defender's current defensive state
					local isEnemyBlocking = enemyModel:GetAttribute("IsBlocking")
					local blockStartTime = enemyModel:GetAttribute("BlockStartTime") or 0
					
					-- Calculate exactly how long their shield has been raised
					local timeSinceBlock = os.clock() - blockStartTime

					if isEnemyBlocking then
						if timeSinceBlock <= PARRY_WINDOW then
							-- STATE: PERFECT PARRY (0 Damage)
							print("PERFECT PARRY!")

							-- Cross-reference the hit model to see if it belongs to a real player
							local targetPlayer = game.Players:GetPlayerFromCharacter(enemyModel) 

							-- If the defender was a real player (not an NPC), grant the achievement
							if targetPlayer then
								AchievementManager.Award(targetPlayer, "Untouchable")
							end

							-- Visual Feedback: Blue Spark
							local spark = Instance.new("Part")
							spark.Size = Vector3.new(2, 2, 2)
							spark.Color = Color3.fromRGB(50, 200, 255)
							spark.Material = Enum.Material.Neon
							spark.Anchored = true
							spark.CanCollide = false
							spark.Position = part.Position
							spark.Parent = workspace
							
							Debris:AddItem(spark, 0.1)

						else
							-- STATE: NORMAL BLOCK (50% Damage Mitigation)
							print("BLOCKED!")
							enemyHumanoid:TakeDamage(finalDamage * 0.5)

							-- Visual Feedback: Yellow Spark
							local spark = Instance.new("Part")
							spark.Size = Vector3.new(1, 1, 1)
							spark.Color = Color3.fromRGB(255, 215, 0)
							spark.Material = Enum.Material.Neon
							spark.Anchored = true
							spark.CanCollide = false
							spark.Position = part.Position
							spark.Parent = workspace
							
							Debris:AddItem(spark, 0.1)
						end
					else
						-- STATE: CLEAN HIT (100% Damage)
						
						-- Assign a standard Roblox "creator" tag. 
						-- This ensures the player is credited for the kill if the enemy dies from this strike.
						local tag = Instance.new("ObjectValue")
						tag.Name = "creator"
						tag.Value = player
						tag.Parent = enemyHumanoid
						
						Debris:AddItem(tag, 2) 

						-- Apply health reduction
						enemyHumanoid:TakeDamage(finalDamage)

						-- Visual Feedback: Red Blood/Impact
						local impact = Instance.new("Part")
						impact.Size = Vector3.new(1, 1, 1)
						impact.Color = Color3.fromRGB(255, 50, 50)
						impact.Material = Enum.Material.Neon
						impact.Anchored = true
						impact.CanCollide = false
						impact.Position = part.Position
						impact.Parent = workspace
						
						Debris:AddItem(impact, 0.1)
					end
				end
			end
		end
	end)
end

return CombatService