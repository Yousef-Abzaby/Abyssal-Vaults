--[[
	================================================================================
	FILE: TradeManager.lua
	DESCRIPTION: Authoritative server-side handler for player-to-player trading.
	             Prevents duplication glitches by validating all items in escrow.
	================================================================================
]]

local TradeManager = {}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local PlayerDataManager = require(Services:WaitForChild("Core"):WaitForChild("PlayerDataManager"))

-- Stores active trades in memory
-- Format: ActiveTrades[Player1] = TradeSessionData
local ActiveTrades = {}
local PendingRequests = {} -- Tracks who requested to trade with who

-- Generate RemoteEvents for Client-Server communication
local tradeActionEvent = Instance.new("RemoteEvent")
tradeActionEvent.Name = "TradeActionEvent"
tradeActionEvent.Parent = ReplicatedStorage

function TradeManager.Init()
	tradeActionEvent.OnServerEvent:Connect(function(player, action, ... )
		local args = {...}
		
		if action == "SendRequest" then
			TradeManager.SendTradeRequest(player, args[1]) -- args[1] = Target Player
		elseif action == "AcceptRequest" then
			TradeManager.StartTrade(player, args[1])
		elseif action == "DeclineRequest" then
			TradeManager.CancelRequest(player, args[1])
		elseif action == "AddItem" then
			local category = args[1] -- e.g., "Material"
			local itemName = args[2] -- e.g., "Iron"
			local amount = args[3] or 1
			
			local session = ActiveTrades[player]
			if not session then return end
			
			-- Figure out if the clicker is Player 1 or Player 2 in this session
			local isPlayer1 = (session.Player1 == player)
			local offer = isPlayer1 and session.P1_Offer or session.P2_Offer
			
			-- Fetch their secure inventory from the database
			local inventory = PlayerDataManager.GetMaterials(player) or {}
			
			if category == "Material" then
				local currentOffered = offer.Materials[itemName] or 0
				local totalOwned = inventory[itemName] or 0
				
				-- SECURITY CHECK: Do they actually own enough to add to the offer?
				if totalOwned >= (currentOffered + amount) then
					offer.Materials[itemName] = currentOffered + amount
					
					-- Un-ready both players if the trade changes (prevents scamming)
					session.P1_Confirmed = false
					session.P2_Confirmed = false
					
					-- Tell BOTH clients to update their screens (PATCHED: Now sends Readiness state)
					tradeActionEvent:FireClient(session.Player1, "UpdateOffers", {
						P1_Offer = session.P1_Offer, 
						P2_Offer = session.P2_Offer,
						IsPlayer1 = true,
						P1_Ready = session.P1_Confirmed,
						P2_Ready = session.P2_Confirmed
					})
					tradeActionEvent:FireClient(session.Player2, "UpdateOffers", {
						P1_Offer = session.P1_Offer, 
						P2_Offer = session.P2_Offer,
						IsPlayer1 = false,
						P1_Ready = session.P1_Confirmed,
						P2_Ready = session.P2_Confirmed
					})
				end
			end
		elseif action == "RemoveItem" then
			local category = args[1] 
			local itemName = args[2] 
			local amount = args[3] or 1
			
			local session = ActiveTrades[player]
			if not session then return end
			
			local isPlayer1 = (session.Player1 == player)
			local offer = isPlayer1 and session.P1_Offer or session.P2_Offer
			
			if category == "Material" then
				local currentOffered = offer.Materials[itemName] or 0
				
				if currentOffered > 0 then
					local newAmount = currentOffered - amount
					if newAmount <= 0 then
						offer.Materials[itemName] = nil -- Remove entirely
					else
						offer.Materials[itemName] = newAmount
					end
					
					-- Un-ready both players if the trade changes (scam prevention)
					session.P1_Confirmed = false
					session.P2_Confirmed = false
					
					tradeActionEvent:FireClient(session.Player1, "UpdateOffers", {
						P1_Offer = session.P1_Offer, P2_Offer = session.P2_Offer,
						IsPlayer1 = true, P1_Ready = session.P1_Confirmed, P2_Ready = session.P2_Confirmed
					})
					tradeActionEvent:FireClient(session.Player2, "UpdateOffers", {
						P1_Offer = session.P1_Offer, P2_Offer = session.P2_Offer,
						IsPlayer1 = false, P1_Ready = session.P1_Confirmed, P2_Ready = session.P2_Confirmed
					})
				end
			end
			
		elseif action == "ConfirmTrade" then
			local session = ActiveTrades[player]
			if not session then return end
			
			-- Toggle readiness
			local isPlayer1 = (session.Player1 == player)
			if isPlayer1 then
				session.P1_Confirmed = not session.P1_Confirmed
			else
				session.P2_Confirmed = not session.P2_Confirmed
			end
			
			-- Broadcast the readiness state to update the UI buttons
			tradeActionEvent:FireClient(session.Player1, "UpdateOffers", {
				P1_Offer = session.P1_Offer, P2_Offer = session.P2_Offer,
				IsPlayer1 = true, P1_Ready = session.P1_Confirmed, P2_Ready = session.P2_Confirmed
			})
			tradeActionEvent:FireClient(session.Player2, "UpdateOffers", {
				P1_Offer = session.P1_Offer, P2_Offer = session.P2_Offer,
				IsPlayer1 = false, P1_Ready = session.P1_Confirmed, P2_Ready = session.P2_Confirmed
			})
			
			-- IF BOTH PLAYERS CONFIRMED: EXECUTE THE TRADE
			if session.P1_Confirmed and session.P2_Confirmed then
				
				-- SECURITY PASS: Verify they still have the items right before swapping
				local function checkInventory(plr, offerMats)
					local inv = PlayerDataManager.GetMaterials(plr) or {}
					for k, v in pairs(offerMats) do
						if (inv[k] or 0) < v then return false end
					end
					return true
				end
				
				if checkInventory(session.Player1, session.P1_Offer.Materials) and checkInventory(session.Player2, session.P2_Offer.Materials) then
					-- 1. Deduct items
					PlayerDataManager.SpendMaterials(session.Player1, session.P1_Offer.Materials)
					PlayerDataManager.SpendMaterials(session.Player2, session.P2_Offer.Materials)
					
					-- 2. Grant items to the opposite player
					for mat, amt in pairs(session.P1_Offer.Materials) do
						PlayerDataManager.AddMaterial(session.Player2, mat, amt)
					end
					for mat, amt in pairs(session.P2_Offer.Materials) do
						PlayerDataManager.AddMaterial(session.Player1, mat, amt)
					end
					
					-- 3. Close the session successfully
					ActiveTrades[session.Player1] = nil
					ActiveTrades[session.Player2] = nil
					tradeActionEvent:FireClient(session.Player1, "CloseTradeWindow", "Trade Successful!")
					tradeActionEvent:FireClient(session.Player2, "CloseTradeWindow", "Trade Successful!")
				else
					-- Someone doesn't have the items! Cancel immediately.
					TradeManager.CancelActiveTrade(player)
				end
			end
		elseif action == "CancelTrade" then
			TradeManager.CancelActiveTrade(player)
		end
	end)
	
	print("[TradeManager] Secure Trading System initialized.")
end

function TradeManager.SendTradeRequest(sender, targetPlayer)
	if sender == targetPlayer then return end
	if ActiveTrades[sender] or ActiveTrades[targetPlayer] then return end -- Someone is already trading
	
	PendingRequests[targetPlayer] = sender
	-- Tell the target player's UI that a request came in
	tradeActionEvent:FireClient(targetPlayer, "ReceiveRequest", sender.Name)
end

function TradeManager.StartTrade(player2, player1)
	-- Validate that the request actually existed
	if PendingRequests[player2] ~= player1 then return end
	PendingRequests[player2] = nil
	
	-- Create the secure Trade Session in memory
	local session = {
		Player1 = player1,
		Player2 = player2,
		P1_Offer = { Materials = {}, Weapons = {}, Armor = {} },
		P2_Offer = { Materials = {}, Weapons = {}, Armor = {} },
		P1_Confirmed = false,
		P2_Confirmed = false
	}
	
	ActiveTrades[player1] = session
	ActiveTrades[player2] = session
	
	-- Fetch both players' actual material inventories from the database
	local p1Materials = PlayerDataManager.GetMaterials(player1) or {}
	local p2Materials = PlayerDataManager.GetMaterials(player2) or {}
	
	-- Open the UI and send them their target's name PLUS their own inventory data
	tradeActionEvent:FireClient(player1, "OpenTradeWindow", {TargetName = player2.Name, Inventory = p1Materials})
	tradeActionEvent:FireClient(player2, "OpenTradeWindow", {TargetName = player1.Name, Inventory = p2Materials})
end

function TradeManager.CancelActiveTrade(player)
	local session = ActiveTrades[player]
	if not session then return end
	
	-- Figure out who the other person was
	local otherPlayer = (session.Player1 == player) and session.Player2 or session.Player1
	
	-- Wipe the session from memory
	ActiveTrades[session.Player1] = nil
	ActiveTrades[session.Player2] = nil
	
	-- Tell both clients to close the UI
	tradeActionEvent:FireClient(player, "CloseTradeWindow", "Trade Cancelled")
	tradeActionEvent:FireClient(otherPlayer, "CloseTradeWindow", "The other player cancelled the trade.")
end

return TradeManager