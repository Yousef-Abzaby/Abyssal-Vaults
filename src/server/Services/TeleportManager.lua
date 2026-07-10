local Workspace = game:GetService("Workspace")

local TeleportManager = {}

-- Declare these variables at the module level so our new functions can see them
local portalToLobby = nil
local promptToLobby = nil

function TeleportManager.Init()
	local teleportNodes = Workspace:WaitForChild("TeleportNodes")
	local arenaSpawn = teleportNodes:WaitForChild("ArenaSpawnLocation")
	local lobbySpawn = teleportNodes:WaitForChild("LobbySpawnLocation")

	local portalToArena = Workspace:WaitForChild("PortalToArena")
	portalToLobby = Workspace:WaitForChild("PortalToLobby")

	local promptToArena = portalToArena:WaitForChild("ProximityPrompt")
	promptToLobby = portalToLobby:WaitForChild("ProximityPrompt")

	-- Configure the Prompts
	promptToArena.ActionText = "Enter Arena"
	promptToArena.ObjectText = "Titan Boss Encounter"

	promptToLobby.ActionText = "Return to Tycoon"
	promptToLobby.ObjectText = "Safe Zone"

	-- Immediately hide the exit portal when the server starts
	TeleportManager.HideExitPortal()

	-- Teleport Helper
	local function TeleportPlayer(player, targetPart)
		local character = player.Character
		if character and character:FindFirstChild("HumanoidRootPart") then
			local destination = targetPart.CFrame * CFrame.new(0, 3, 0)
			character:PivotTo(destination)
		end
	end

	-- Bind the Events
	promptToArena.Triggered:Connect(function(player)
		TeleportPlayer(player, arenaSpawn)
	end)

	promptToLobby.Triggered:Connect(function(player)
		TeleportPlayer(player, lobbySpawn)
	end)

	print("[TeleportManager] Portal network online.")
end

-- // PUBLIC PORTAL CONTROLS \\ --

function TeleportManager.HideExitPortal()
	if portalToLobby and promptToLobby then
		portalToLobby.Transparency = 1       -- Make it invisible
		portalToLobby.CanCollide = false     -- Remove physics
		promptToLobby.Enabled = false        -- Turn off the interaction
	end
end

function TeleportManager.ShowExitPortal()
	if portalToLobby and promptToLobby then
		portalToLobby.Transparency = 0       -- Make it visible (change to 0.5 if using Neon)
		portalToLobby.CanCollide = true      -- Restore physics
		promptToLobby.Enabled = true         -- Turn the interaction back on
		print("[TeleportManager] The Boss is dead. Exit portal opened!")
	end
end

return TeleportManager