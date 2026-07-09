local ClientCombat = {}

function ClientCombat.BindSword(tool)
    local player = game.Players.LocalPlayer
    local character = player.Character or player.CharacterAdded:Wait()
    local humanoid = character:WaitForChild("Humanoid")
    
    local player = game.Players.LocalPlayer
    local UserInputService = game:GetService("UserInputService")
    local RunService = game:GetService("RunService")

    local isSwinging = false
    local isBlocking = false
    local queuedSwing = false 
    local SWING_COOLDOWN = 0.35 
    local COMBO_RESET_TIME = 1.2 

    local NORMAL_SPEED = 16
    local BLOCKING_SPEED = 8 -- Half speed while guarding

    -- ==========================================
    -- ANIMATION IDs
    -- ==========================================
    local comboIDs = {
        "rbxassetid://100922293610317", -- Swing 1
        "rbxassetid://130753926285861", -- Swing 2
        "rbxassetid://109827534061085", -- Swing 3
        "rbxassetid://107885689604240"  -- Swing 4
    }
    -- PASTE YOUR BLOCK ID HERE (A static pose holding the sword up):
    local BLOCK_ANIM_ID = "rbxassetid://94430537518072" 

    local loadedTracks = {}
    local blockTrack = nil
    local currentCombo = 1
    local lastClickTime = 0
    local shiftLockConnection = nil

    local combatEvent = tool:WaitForChild("CombatEvent")
    local blockEvent = tool:WaitForChild("BlockEvent")

    -- ==========================================
    -- EQUIP & UNEQUIP LOGIC
    -- ==========================================
    tool.Equipped:Connect(function()
        local character = player.Character or player.CharacterAdded:Wait()
        local animator = character:WaitForChild("Humanoid"):WaitForChild("Animator")

        -- Load swing animations
        if #loadedTracks == 0 then
            for i, id in ipairs(comboIDs) do
                local anim = Instance.new("Animation")
                anim.AnimationId = id
                loadedTracks[i] = animator:LoadAnimation(anim)
            end
        end

        -- Load block animation
        if not blockTrack then
            local bAnim = Instance.new("Animation")
            bAnim.AnimationId = BLOCK_ANIM_ID
            blockTrack = animator:LoadAnimation(bAnim)
        end
        
        -- Hide the cursor
        UserInputService.MouseIconEnabled = false

        -- ENABLE AUTO SHIFT-LOCK
        shiftLockConnection = RunService.RenderStepped:Connect(function()
            UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
            if character and character:FindFirstChild("HumanoidRootPart") then
                local rootPart = character.HumanoidRootPart
                local camera = workspace.CurrentCamera
                local lookVector = camera.CFrame.LookVector
                -- Force the character to rotate and face the camera's direction
                rootPart.CFrame = CFrame.new(rootPart.Position, rootPart.Position + Vector3.new(lookVector.X, 0, lookVector.Z))
            end
        end)
    end)

    tool.Unequipped:Connect(function()
        -- DISABLE AUTO SHIFT-LOCK
        if shiftLockConnection then
            shiftLockConnection:Disconnect()
            shiftLockConnection = nil
        end
        UserInputService.MouseBehavior = Enum.MouseBehavior.Default
        
        -- Bring the cursor
        UserInputService.MouseIconEnabled = true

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
    -- SWING LOGIC
    -- ==========================================
    local function performSwing()
        isSwinging = true
        queuedSwing = false

        local currentTime = os.clock()
        if currentTime - lastClickTime > COMBO_RESET_TIME then
            currentCombo = 1
        end

        local track = loadedTracks[currentCombo]
        if track then
            track.Looped = false
            track:Play(0) 
        end

        combatEvent:FireServer()

        currentCombo = currentCombo + 1
        if currentCombo > #loadedTracks then
            currentCombo = 1 
        end

        lastClickTime = os.clock()
        task.wait(SWING_COOLDOWN)
        isSwinging = false

        if queuedSwing and not isBlocking then
            performSwing()
        end
    end

    tool.Activated:Connect(function()
        if isBlocking then return end 

        if isSwinging then
            queuedSwing = true 
            return
        end
        performSwing()
    end)

    -- ==========================================
    -- BLOCKING LOGIC & SPEED REDUCTION
    -- ==========================================
    UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then return end
        if input.UserInputType == Enum.UserInputType.MouseButton2 and tool.Parent == player.Character then
            if not isSwinging and not isBlocking then
                isBlocking = true

                -- SLOW PLAYER DOWN
                local character = player.Character
                if character and character:FindFirstChild("Humanoid") then
                    character.Humanoid.WalkSpeed = BLOCKING_SPEED
                end

                if blockTrack then blockTrack:Play() end
                blockEvent:FireServer(true) 
            end
        end
    end)

    UserInputService.InputEnded:Connect(function(input, gameProcessed)
        if input.UserInputType == Enum.UserInputType.MouseButton2 and isBlocking then
            isBlocking = false

            -- RETURN PLAYER TO NORMAL SPEED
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