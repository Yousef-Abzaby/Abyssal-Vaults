--[[
	================================================================================
	FILE: DashController.client.lua
	DESCRIPTION: Handles client-side omnidirectional dash mechanics. Features a 
	             dynamic stamina drain that only activates when the player is 
	             flagged as being in combat. Zero cooldown outside of combat!
	================================================================================
]]

-- // DEPENDENCIES \\ --
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

-- // ENVIRONMENT VARIABLES \\ --
local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")
local rootPart = character:WaitForChild("HumanoidRootPart")

-- Re-bind character variables upon respawn
player.CharacterAdded:Connect(function(newCharacter)
	character = newCharacter
	humanoid = character:WaitForChild("Humanoid")
	rootPart = character:WaitForChild("HumanoidRootPart")
end)

-- // DASH CONFIGURATION \\ --
local DASH_KEY = Enum.KeyCode.Q
local DASH_SPEED = 75           -- How fast the player moves
local DASH_DURATION = 0.25      -- How long the physical force lasts
local STAMINA_COST = 20         -- How much stamina it costs (if in combat)

-- State Tracking
local isDashing = false


-- // CORE LOGIC \\ --

--[[
	Executes the physical dash.
	Checks the player's combat state and stamina pool before allowing the move.
]]
local function performDash()
	-- Prevent double-firing while currently flying through the air
	if isDashing or humanoid.Health <= 0 then return end
	
	-- 1. COMBAT & STAMINA CHECKS
	-- We look for custom attributes on the character model. 
	-- If they don't exist yet, we assume False/100 to prevent the script from breaking.
	local inCombat = character:GetAttribute("InCombat") or false
	local currentStamina = character:GetAttribute("Stamina") or 100
	
	if inCombat then
		if currentStamina < STAMINA_COST then
			-- Optional: Play a "tired" sound effect or flash the stamina bar red here!
			return 
		end
		
		-- Deduct the stamina
		character:SetAttribute("Stamina", currentStamina - STAMINA_COST)
	end
	
	-- Lock the dash state so they can't spam it 100 times a second
	isDashing = true

	-- 2. DETERMINE DIRECTION
	local moveDirection = humanoid.MoveDirection
	if moveDirection.Magnitude == 0 then
		moveDirection = -rootPart.CFrame.LookVector 
	end

	-- 3. APPLY I-FRAMES
	character:SetAttribute("IsDashing", true)

	-- 4. PHYSICS CONSTRUCTION
	local attachment = Instance.new("Attachment")
	attachment.Parent = rootPart

	local linearVelocity = Instance.new("LinearVelocity")
	linearVelocity.Attachment0 = attachment
	linearVelocity.MaxForce = 100000 
	
	-- Force the velocity to only apply horizontally, completely ignoring ramps!
	linearVelocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	linearVelocity.PrimaryTangentAxis = Vector3.new(1, 0, 0)
	linearVelocity.SecondaryTangentAxis = Vector3.new(0, 0, 1)
	
	-- We use a Vector2 here because we deleted the Y-axis from the math
	linearVelocity.PlaneVelocity = Vector2.new(moveDirection.X * DASH_SPEED, moveDirection.Z * DASH_SPEED)
	linearVelocity.Parent = rootPart

	-- 5. CLEANUP & UNLOCK
	-- This releases the physics and immediately allows the player to dash again!
	task.delay(DASH_DURATION, function()
		if linearVelocity then linearVelocity:Destroy() end
		if attachment then attachment:Destroy() end
		
		if character then
			character:SetAttribute("IsDashing", false)
		end
		
		-- Unlike the old script, there is no wait() here. 
		-- The moment the dash ends, they are free to dash again!
		isDashing = false
	end)
end


-- // EVENT CONNECTIONS \\ --

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end

	if input.KeyCode == DASH_KEY then
		performDash()
	end
end)