--!strict

local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared:WaitForChild("MonetizationConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local DataService = require(script.Parent.DataService)

type PendingGift = {
	targetUserId: number,
	passKey: string,
	setAt: number,
}

local RECEIPT_STORE_NAME = "RISEVALS_RECEIPTS_V1"

local MonetizationService = {}
local ReceiptStore: DataStore? = nil
local PendingGifts: { [Player]: PendingGift? } = {}
local PendingSaveReceipts: { [string]: boolean } = {}
local PlayerPolicyRestricted: { [Player]: boolean } = {}
local LastRequestAt: { [Player]: number } = {}
local IsInMatchCallback: ((player: Player) -> boolean)? = nil
local ServerBoostEndsAt = 0
local Started = false

pcall(function()
	ReceiptStore = DataStoreService:GetDataStore(RECEIPT_STORE_NAME)
end)

local function isFiniteNumber(v: unknown): boolean
	return typeof(v) == "number" and v == v and math.abs(v) < math.huge
end

local function allowRequest(player: Player): boolean
	local now = os.clock()
	local prev = LastRequestAt[player] or 0
	if (now - prev) < 0.35 then
		return false
	end
	LastRequestAt[player] = now
	return true
end

local function applyVipLobbyAura(player: Player)
	local prof = DataService.Get(player)
	local char = player.Character
	if char == nil then
		return
	end
	local existing = char:FindFirstChild("VipGoldAura")
	local inMatch = IsInMatchCallback ~= nil and IsInMatchCallback(player)
	if inMatch or prof == nil or not prof.hasVip then
		if existing ~= nil and existing:IsA("Highlight") then
			existing.Enabled = false
		end
		return
	end
	if existing ~= nil and existing:IsA("Highlight") then
		existing.Enabled = true
	else
		local hl = Instance.new("Highlight")
		hl.Name = "VipGoldAura"
		hl.FillColor = Color3.fromRGB(255, 196, 36)
		hl.FillTransparency = 0.88
		hl.OutlineColor = Color3.fromRGB(255, 214, 72)
		hl.OutlineTransparency = 0.25
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = char
	end
end

function MonetizationService.SetMatchCheckCallback(fn: (player: Player) -> boolean)
	IsInMatchCallback = fn
end

function MonetizationService.SyncVipAura(player: Player)
	applyVipLobbyAura(player)
end

local function grantPassToPlayer(target: Player, passKey: string)
	local prof = DataService.Get(target)
	if prof == nil then
		return
	end
	if passKey == "vip_pass" then
		prof.hasVip = true
		applyVipLobbyAura(target)
	elseif passKey == "season_pass_premium" then
		prof.hasSeasonPassPremium = true
	end
	DataService.Sync(target)
end

local function activateServerBoost(durationSec: number, buyerName: string)
	local now = os.clock()
	local base = if ServerBoostEndsAt > now then ServerBoostEndsAt else now
	ServerBoostEndsAt = base + math.max(60, durationSec)
	DataService.SetServerBoostMultiplier(2.0)
	Remotes.Get("MonetizationNotice"):FireAllClients({
		code = "server_boost_active",
		buyer = buyerName,
		remainingSec = math.ceil(ServerBoostEndsAt - now),
	})
end

-- Read-only cross-server receipt check before granting
local function isReceiptRecordedCrossServerAsync(receiptKey: string): (boolean, boolean)
	if ReceiptStore == nil then
		return false, true
	end
	local store = ReceiptStore
	local ok, val = pcall(function()
		return store:GetAsync(receiptKey)
	end)
	if not ok then
		return false, false
	end
	return val ~= nil, true
end

-- Durable receipt marker written ONLY after buyer profile save succeeds
local function recordReceiptDurablyAsync(receiptKey: string, userId: number, productId: number)
	if ReceiptStore == nil then
		return
	end
	local store = ReceiptStore
	pcall(function()
		store:UpdateAsync(receiptKey, function(old: unknown): unknown
			if old ~= nil then
				return nil
			end
			return {
				userId = userId,
				productId = productId,
				grantedAt = os.time(),
			}
		end)
	end)
end

local function handleProcessReceipt(receiptInfo: {
	PlayerId: number,
	PlaceIdWherePurchased: number,
	PurchaseId: string,
	ProductId: number,
	CurrencySpent: number,
	CurrencyType: Enum.CurrencyType,
}): Enum.ProductPurchaseDecision
	local prod = MonetizationConfig.GetDevProductByProductId(receiptInfo.ProductId)
	if prod == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local buyer = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if buyer == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local buyerProf = DataService.Get(buyer)
	if buyerProf == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local purchaseId = receiptInfo.PurchaseId
	local receiptKey = `r_{receiptInfo.PlayerId}_{purchaseId}`
	local alreadyGrantedPendingSave = PendingSaveReceipts[purchaseId] == true

	-- 1. In-memory profile deduplication check (skip only when retrying a failed SaveAsync)
	if not alreadyGrantedPendingSave and MonetizationConfig.IsReceiptAlreadyProcessed(buyerProf.processedReceipts, purchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	-- 2. Cross-server DataStore check + exact single-grant execution
	if not alreadyGrantedPendingSave then
		local alreadyDone, readOk = isReceiptRecordedCrossServerAsync(receiptKey)
		if not readOk then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		if alreadyDone then
			buyerProf.processedReceipts = MonetizationConfig.RecordReceiptId(buyerProf.processedReceipts, purchaseId)
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end

		if prod.isGift and prod.grantsPass ~= nil then
			local pending = PendingGifts[buyer]
			PendingGifts[buyer] = nil
			local passKey = prod.grantsPass
			local validPending = pending ~= nil
				and pending.passKey == passKey
				and (os.clock() - pending.setAt) <= 180
			local targetPlayer = if validPending and pending ~= nil then Players:GetPlayerByUserId(pending.targetUserId) else nil
			local targetProf = if targetPlayer ~= nil then DataService.Get(targetPlayer) else nil
			local targetAlreadyOwns = targetProf ~= nil
				and ((passKey == "vip_pass" and targetProf.hasVip) or (passKey == "season_pass_premium" and targetProf.hasSeasonPassPremium))

			if targetPlayer ~= nil and targetProf ~= nil and not targetAlreadyOwns then
				grantPassToPlayer(targetPlayer, passKey)
				DataService.SaveAsync(targetPlayer, false)
				Remotes.Get("MonetizationNotice"):FireClient(buyer, { code = "gift_sent", target = targetPlayer.Name })
				Remotes.Get("MonetizationNotice"):FireClient(targetPlayer, { code = "gift_received", from = buyer.Name, passKey = passKey })
			else
				-- Safe disconnect fallback: buyer keeps a 100% claimable gift credit so Robux is never wasted
				if passKey == "vip_pass" then
					buyerProf.pendingGiftCredits.vip_pass += 1
				else
					buyerProf.pendingGiftCredits.season_pass_premium += 1
				end
				Remotes.Get("MonetizationNotice"):FireClient(buyer, { code = "gift_saved_credit", passKey = passKey })
			end
		elseif prod.key == "party_boost_2x" then
			activateServerBoost(prod.durationSec, buyer.Name)
		elseif prod.key == "streak_shield" then
			buyerProf.streakShields += math.max(1, prod.shieldCharges)
		elseif prod.key == "starter_cosmetic_pack" then
			for _, sid in prod.bundleSkins do
				buyerProf.unlockedSkins[sid] = true
			end
			for _, wid in prod.bundleWraps do
				buyerProf.unlockedWraps[wid] = true
			end
			for _, cid in prod.bundleCharms do
				buyerProf.unlockedCharms[cid] = true
			end
		end

		PendingSaveReceipts[purchaseId] = true
		buyerProf.processedReceipts = MonetizationConfig.RecordReceiptId(buyerProf.processedReceipts, purchaseId)
	end

	-- 3. Persist buyer profile first; only acknowledge PurchaseGranted once durable save succeeds
	DataService.Sync(buyer)
	local savedOk = DataService.SaveAsync(buyer, false)
	if not savedOk then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	PendingSaveReceipts[purchaseId] = nil
	recordReceiptDurablyAsync(receiptKey, receiptInfo.PlayerId, receiptInfo.ProductId)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function MonetizationService.TryConsumeStreakShield(player: Player): boolean
	local prof = DataService.Get(player)
	if prof == nil or prof.streakShields <= 0 then
		return false
	end
	prof.streakShields -= 1
	DataService.Sync(player)
	return true
end

function MonetizationService.GetServerBoostRemainingSec(): number
	return math.max(0, math.ceil(ServerBoostEndsAt - os.clock()))
end

function MonetizationService.OnPlayerJoinedAsync(player: Player)
	-- Regional compliance check via PolicyService
	task.spawn(function()
		local ok, info = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if ok and typeof(info) == "table" then
			PlayerPolicyRestricted[player] = (info :: { [string]: unknown }).ArePaidRandomItemsRestricted == true
		end
	end)

	-- Sync real GamePass ownership when live Product IDs are configured (> 0)
	task.spawn(function()
		local prof = DataService.Get(player)
		if prof == nil then
			return
		end
		for _, key in MonetizationConfig.GamePassOrder do
			local def = MonetizationConfig.GamePasses[key]
			if def.productId > 0 then
				local ok, owns = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, def.productId)
				end)
				if ok and owns == true then
					grantPassToPlayer(player, key)
				end
			end
		end
		applyVipLobbyAura(player)
	end)

	player.CharacterAdded:Connect(function()
		task.defer(function()
			applyVipLobbyAura(player)
		end)
	end)

	local rem = MonetizationService.GetServerBoostRemainingSec()
	if rem > 0 then
		Remotes.Get("MonetizationNotice"):FireClient(player, {
			code = "server_boost_active",
			remainingSec = rem,
		})
	end
end

function MonetizationService.Init()
	-- Lifecycle hook for Service Registry
end

function MonetizationService.Start()
	if Started then
		return
	end
	Started = true

	MarketplaceService.ProcessReceipt = handleProcessReceipt

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, purchased: boolean)
		if not purchased or passId <= 0 then
			return
		end
		local def = MonetizationConfig.GetGamePassByProductId(passId)
		if def ~= nil then
			grantPassToPlayer(player, def.key)
			DataService.SaveAsync(player, false)
		end
	end)

	Remotes.Get("RequestPurchase").OnServerEvent:Connect(function(player: Player, rawPayload: unknown)
		if not allowRequest(player) or typeof(rawPayload) ~= "table" then
			return
		end
		local payload = rawPayload :: { [string]: unknown }
		local kind = payload.kind
		local key = payload.key
		local prof = DataService.Get(player)
		if prof == nil or typeof(kind) ~= "string" or typeof(key) ~= "string" then
			return
		end

		if kind == "GamePass" then
			local def = MonetizationConfig.GetGamePass(key)
			if def == nil then
				return
			end
			if (def.key == "vip_pass" and prof.hasVip) or (def.key == "season_pass_premium" and prof.hasSeasonPassPremium) then
				return
			end
			if def.productId <= 0 then
				Remotes.Get("MonetizationNotice"):FireClient(player, { code = "not_configured", key = def.key })
				return
			end
			MarketplaceService:PromptGamePassPurchase(player, def.productId)
		elseif kind == "DevProduct" then
			local def = MonetizationConfig.GetDevProduct(key)
			if def == nil then
				return
			end

			if def.isGift and def.grantsPass ~= nil then
				local targetIdRaw = payload.targetUserId
				if not isFiniteNumber(targetIdRaw) then
					Remotes.Get("MonetizationNotice"):FireClient(player, { code = "gift_no_target" })
					return
				end
				local targetPlayer = Players:GetPlayerByUserId(math.floor(targetIdRaw :: number))
				if targetPlayer == nil or targetPlayer == player then
					Remotes.Get("MonetizationNotice"):FireClient(player, { code = "gift_no_target" })
					return
				end
				local targetProf = DataService.Get(targetPlayer)
				if targetProf == nil then
					return
				end
				local passKey = def.grantsPass
				local alreadyOwns = (passKey == "vip_pass" and targetProf.hasVip)
					or (passKey == "season_pass_premium" and targetProf.hasSeasonPassPremium)
				if alreadyOwns then
					Remotes.Get("MonetizationNotice"):FireClient(player, { code = "gift_already_owns" })
					return
				end

				-- Redeem previously saved gift credit for free if available!
				local credit = if passKey == "vip_pass" then prof.pendingGiftCredits.vip_pass else prof.pendingGiftCredits.season_pass_premium
				if credit > 0 then
					if passKey == "vip_pass" then
						prof.pendingGiftCredits.vip_pass -= 1
					else
						prof.pendingGiftCredits.season_pass_premium -= 1
					end
					grantPassToPlayer(targetPlayer, passKey)
					DataService.Sync(player)
					Remotes.Get("MonetizationNotice"):FireClient(player, { code = "gift_sent", target = targetPlayer.Name })
					Remotes.Get("MonetizationNotice"):FireClient(targetPlayer, { code = "gift_received", from = player.Name, passKey = passKey })
					return
				end

				if def.productId <= 0 then
					Remotes.Get("MonetizationNotice"):FireClient(player, { code = "not_configured", key = def.key })
					return
				end
				PendingGifts[player] = {
					targetUserId = targetPlayer.UserId,
					passKey = passKey,
					setAt = os.clock(),
				}
				MarketplaceService:PromptProductPurchase(player, def.productId)
				return
			end

			if def.productId <= 0 then
				Remotes.Get("MonetizationNotice"):FireClient(player, { code = "not_configured", key = def.key })
				return
			end
			MarketplaceService:PromptProductPurchase(player, def.productId)
		end
	end)

	-- Server 2x boost expiry monitor
	task.spawn(function()
		while true do
			if ServerBoostEndsAt > 0 and os.clock() >= ServerBoostEndsAt then
				ServerBoostEndsAt = 0
				DataService.SetServerBoostMultiplier(1.0)
				Remotes.Get("MonetizationNotice"):FireAllClients({ code = "server_boost_ended", remainingSec = 0 })
			end
			task.wait(1.0)
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		PendingGifts[player] = nil
		PlayerPolicyRestricted[player] = nil
		LastRequestAt[player] = nil
	end)
end

return MonetizationService
