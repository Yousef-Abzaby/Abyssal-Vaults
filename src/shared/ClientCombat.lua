--[[
	================================================================================
	FILE: ClientCombat.lua
	DESCRIPTION: Manages local, client-side weapon mechanics.
	             Handles input buffering, animation combo tracking, dynamic movement 
	             penalties (slowdown while blocking), and forces a custom Shift-Lock 
	             camera view when the weapon is drawn.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local ClientCombat = {}

-- // CORE LOGIC \\ --

--[[
	Injects client-side combat logic into a physical tool.
	@param tool (Tool) - The weapon being bound to this service.
]]
function ClientCombat.BindSword(tool)
	local player = Players.LocalPlayer

	-- ==========================================
	-- STATE VARIABLES & CONFIGURATION
	-- ==========================================
	local isSwinging = false
	local isBlocking = false
	local queuedSwing = false -- Tracks if the player clicked during an active swing animation
	
	local SWING_COOLDOWN = 0.35 
	local COMBO_RESET_TIME = 1.2 

	-- Movement Modifiers
	local NORMAL_SPEED = 16
	local BLOCKING_SPEED = 8 -- Player is slowed by 50% while guarding

	-- ==========================================
	-- ANIMATION CONSTANTS
	-- ==========================================
	local comboIDs = {
		"rbxassetid://100922293610317", -- Strike 1
		"rbxassetid://130753926285861", -- Strike 2
		"rbxassetid://109827534061085", -- Strike 3
		"rbxassetid://107885689604240"  -- Strike 4
	}
	
	-- A static, looping pose that overrides walking animations for the arms
	local BLOCK_ANIM_ID = "rbxassetid://94430537518072" 

	local loadedTracks = {}
	local blockTrack = nil
	local currentCombo = 1
	local lastClickTime = 0
	
	local shiftLockConnection = nil

	-- ==========================================
	-- NETWORK REFERENCES
	-- ==========================================
	-- The server script must have created these before the client attempts to use the tool
	local combatEvent = tool:WaitForChild("CombatEvent")
	local blockEvent = tool:WaitForChild("BlockEvent")


	-- ==========================================
	-- EQUIP / UNEQUIP EVENT HANDLERS
	-- ==========================================
	tool.Equipped:Connect(function()
		local character = player.Character or player.CharacterAdded:Wait()
		local animator = character:WaitForChild("Humanoid"):WaitForChild("Animator")

		-- Pre-load combat animations into memory to prevent stuttering on the first click
		if #loadedTracks == 0 then
			for i, id in ipairs(comboIDs) do
				local anim = Instance.new("Animation")
				anim.AnimationId = id
				loadedTracks[i] = animator:LoadAnimation(anim)
			end
		end

		if not blockTrack then
			local bAnim = Instance.new("Animation")
			bAnim.AnimationId = BLOCK_ANIM_ID
			blockTrack = animator:LoadAnimation(bAnim)
		end
        
		-- Immersion: Hide the standard mouse cursor while the sword is drawn
		UserInputService.MouseIconEnabled = false

		-- ------------------------------------------
		-- CUSTOM SHIFT-LOCK IMPLEMENTATION
		-- ------------------------------------------
		shiftLockConnection = RunService.RenderStepped:Connect(function()
			-- Force the mouse into the center of the screen
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			
			if character and character:FindFirstChild("HumanoidRootPart") then
				local rootPart = character.HumanoidRootPart
				local camera = workspace.CurrentCamera
				local lookVector = camera.CFrame.LookVector
				
				-- Procedurally rotate the character's physical root part so they 
				-- are always facing the exact direction the camera is looking.
				rootPart.CFrame = CFrame.new(
					rootPart.Position, 
					rootPart.Position + Vector3.new(lookVector.X, 0, lookVector.Z)
				)
			end
		end)
	end)

	tool.Unequipped:Connect(function()
		-- 1. Dismantle custom camera logic
		if shiftLockConnection then
			shiftLockConnection:Disconnect()
			shiftLockConnection = nil
		end
		
		-- 2. Restore standard mouse functionality
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true

		-- 3. Failsafe: Ensure the player isn't permanently slowed if they unequip while blocking
		local character = player.Character
		if character and character:FindFirstChild("Humanoid") then
			character.Humanoid.WalkSpeed = NORMAL_SPEED
		end

		if isBlocking then
			isBlocking = false
			if blockTrack then blockTrack:Stop() end
			blockEvent:FireServer(false) 
		end
	end)


	-- ==========================================
	-- MELEE COMBAT LOGIC (ATTACKING)
	-- ==========================================
	local function performSwing()
		isSwinging = true
		queuedSwing = false

		-- Evaluate Combo State
		local currentTime = os.clock()
		if currentTime - lastClickTime > COMBO_RESET_TIME then
			currentCombo = 1 -- Reset to the first animation if they paused too long
		end

		local track = loadedTracks[currentCombo]
		if track then
			track.Looped = false
			track:Play(0) 
		end

		-- Alert the server to calculate damage
		combatEvent:FireServer()

		-- Advance the combo index
		currentCombo = currentCombo + 1
		if currentCombo > #loadedTracks then
			currentCombo = 1 
		end

		lastClickTime = os.clock()
		
		-- Yield the script to enforce the weapon's fire rate
		task.wait(SWING_COOLDOWN)
		isSwinging = false

		-- INPUT BUFFERING: If the player clicked again while the previous animation 
		-- was playing, immediately chain into the next attack without requiring a new click.
		if queuedSwing and not isBlocking then
			performSwing()
		end
	end

	-- Bind default left-click to the sword tool
	tool.Activated:Connect(function()
		if isBlocking then return end 

		if isSwinging then
			queuedSwing = true 
			return
		end
		
		performSwing()
	end)


	-- ==========================================
	-- MELEE DEFENSE LOGIC (BLOCKING)
	-- ==========================================
	
	-- Right-Click Pressed
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end
		
		if input.UserInputType == Enum.UserInputType.MouseButton2 and tool.Parent == player.Character then
			-- You cannot raise your shield if you are in the middle of a sword swing
			if not isSwinging and not isBlocking then
				isBlocking = true

				-- Apply movement penalty
				local character = player.Character
				if character and character:FindFirstChild("Humanoid") then
					character.Humanoid.WalkSpeed = BLOCKING_SPEED
				end

				if blockTrack then blockTrack:Play() end
				blockEvent:FireServer(true) 
			end
		end
	end)

	-- Right-Click Released
	UserInputService.InputEnded:Connect(function(input, gameProcessed)
		if input.UserInputType == Enum.UserInputType.MouseButton2 and isBlocking then
			isBlocking = false

			-- Restore base movement speed
			local character = player.Character
			if character and character:FindFirstChild("Humanoid") then
				character.Humanoid.WalkSpeed = NORMAL_SPEED
			end

			if blockTrack then blockTrack:Stop() end
			blockEvent:FireServer(false) 
		end
	end)
end

return ClientCombat