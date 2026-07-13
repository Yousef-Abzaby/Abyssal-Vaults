-- [[
-- 	================================================================================
-- 	FILE: WeaponDamageService.lua
-- 	DESCRIPTION: Authoritative server manager for class tool impact calculations.
-- 	             Enforces class rules, status effects, and range updates.
-- 	================================================================================
-- ]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WeaponDamageService = {}

function WeaponDamageService.ProcessHit(player, targetHumanoid, hitWeapon)
	-- 1. Validate the attacker and the target
	local character = player.Character
	if not character or not targetHumanoid or targetHumanoid.Health <= 0 then return end
	
	-- 2. Fetch base stats and attributes
	local playerClass = character:GetAttribute("PlayerClass") or "None"
	local baseWeaponDamage = hitWeapon:GetAttribute("DamageLevel") or 10
	local classDamageMult = character:GetAttribute("ClassDamageMultiplier") or 1.0
	
	-- 3. Calculate initial baseline damage
	local finalDamage = baseWeaponDamage * classDamageMult
	
	-- 4. Apply class-specific combat mechanics
	if playerClass == "Warrior" then
		-- Warriors have a 20% chance to stun targets
		if math.random() <= 0.20 then
			print("[Combat] " .. targetHumanoid.Parent.Name .. " STUNNED by Warrior!")
			-- TODO: Apply actual stun status effect here (e.g., lower WalkSpeed to 0)
		end
		
	elseif playerClass == "Mage" then
		-- Mages receive a flat 10% bonus to their damage output for elemental splash
		finalDamage *= 1.1 
		
	elseif playerClass == "Healer" then
		-- Healers siphon 20% of their damage dealt as health
		local healPower = character:GetAttribute("HealPower") or 1.0
		local healingYield = (finalDamage * 0.20) * healPower
		print("[Combat] Healer generated " .. math.floor(healingYield) .. " HP in lifesteal.")
		-- TODO: Script the logic to apply this healingYield to the lowest squad member
	end
	
	-- 5. Authoritatively deal the final damage
	targetHumanoid:TakeDamage(finalDamage)
end

function WeaponDamageService.Init()
	-- Prevent duplicate RemoteEvents if Init() runs more than once
	local damageAction = ReplicatedStorage:FindFirstChild("DamageAction")
	if not damageAction then
		damageAction = Instance.new("RemoteEvent")
		damageAction.Name = "DamageAction"
		damageAction.Parent = ReplicatedStorage
	end
	
	damageAction.OnServerEvent:Connect(function(player, targetHumanoid, toolUsed)
		-- Security Check: Ensure the player actually exists, the tool exists, 
		-- and the player is currently holding that exact tool in their character.
		if player.Character and toolUsed and toolUsed.Parent == player.Character then
			WeaponDamageService.ProcessHit(player, targetHumanoid, toolUsed)
		end
	end)
end

return WeaponDamageService