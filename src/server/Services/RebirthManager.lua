local Workspace = game:GetService("Workspace")
local ServerScriptService = game:GetService("ServerScriptService")

local PlayerDataManager = require(script.Parent.PlayerDataManager)
local PlotManager = require(script.Parent.PlotManager)
local EconomyManager = require(script.Parent.EconomyManager)

local RebirthManager = {}

local BASE_REBIRTH_COST = 5 -- $500k. Change this to balance your game!

function RebirthManager.Init()
    local npc = Workspace:WaitForChild("RebirthNPC")
    local prompt = npc:WaitForChild("ProximityPrompt")

    prompt.ActionText = "Rebirth"
    prompt.ObjectText = "Reset Base for Multiplier"

    prompt.Triggered:Connect(function(player)
        local profile = PlayerDataManager.GetProfile(player)
        if not profile then return end
        
        local cost = BASE_REBIRTH_COST * (profile.Data.Rebirths + 1)
        
        -- NEW: Capture the returned crystal amount
        local success, earnedCrystals = PlayerDataManager.AttemptRebirth(player, cost)
        
        if success then
            print(player.Name .. " rebirthed and earned " .. earnedCrystals .. " Void Crystals!")
            
            PlotManager.ReturnPlot(player)
            
            local newPlot = PlotManager.AssignPlot(player)
            if newPlot then
                EconomyManager.LoadPlayerBase(player, newPlot)
            end
        else
            warn(player.Name .. " needs $" .. cost .. " to rebirth!")
        end
    end)
end

return RebirthManager