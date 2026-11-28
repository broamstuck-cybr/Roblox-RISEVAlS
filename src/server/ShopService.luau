--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BallisticsConfig = require(Shared:WaitForChild("BallisticsConfig"))
local CrosshairCode = require(Shared:WaitForChild("CrosshairCode"))
local EventsTasksConfig = require(Shared:WaitForChild("EventsTasksConfig"))
local MonetizationConfig = require(Shared:WaitForChild("MonetizationConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SkinsWrapsConfig = require(Shared:WaitForChild("SkinsWrapsConfig"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))

local CombatService = require(script.Parent.CombatService)
local DataService = require(script.Parent.DataService)
local ReplicationService = require(script.Parent.ReplicationService)

local ShopService = {}
local LastActionAt: { [Player]: number } = {}
local Started = false

local function isFiniteNumber(val: unknown): boolean
	return typeof(val) == "number" and val == val and math.abs(val) < math.huge
end

local function allowShopRequest(player: Player): boolean
	local now = os.clock()
	local prev = LastActionAt[player] or 0
	if (now - prev) < 0.12 then
		return false
	end
	LastActionAt[player] = now
	return true
end

local function assignLoadoutSlot(loadout: WeaponConfig.Loadout, slot: WeaponConfig.WeaponSlot, weaponId: string)
	if slot == "Primary" then
		loadout.Primary = weaponId
	elseif slot == "Secondary" then
		loadout.Secondary = weaponId
	elseif slot == "Melee" then
		loadout.Melee = weaponId
	else
		loadout.Utility = weaponId
	end
end

function ShopService.Init()
	-- Lifecycle hook for Service Registry
end

function ShopService.Start()
	if Started then
		return
	end
	Started = true

	Remotes.Get("ShopAction").OnServerEvent:Connect(function(player: Player, action: unknown, targetId: unknown)
		if not allowShopRequest(player) then
			return
		end
		local profile = DataService.Get(player)
		if profile == nil or typeof(action) ~= "string" or typeof(targetId) ~= "string" then
			return
		end

		if action == "UnlockWeapon" then
			local wdef = WeaponConfig.Get(targetId)
			if wdef == nil or profile.unlockedWeapons[targetId] then
				return
			end
			if profile.keys >= wdef.unlockCostKeys then
				profile.keys -= wdef.unlockCostKeys
				profile.unlockedWeapons[targetId] = true
				assignLoadoutSlot(profile.loadout, wdef.slot, targetId)
				CombatService.ResetLoadoutAmmo(player)
				DataService.Sync(player)
			end
		elseif action == "EquipWeapon" then
			local wdef = WeaponConfig.Get(targetId)
			if wdef ~= nil and profile.unlockedWeapons[targetId] then
				assignLoadoutSlot(profile.loadout, wdef.slot, targetId)
				CombatService.ResetLoadoutAmmo(player)
				DataService.Sync(player)
			end
		elseif action == "UnlockSkin" then
			local skin = SkinsWrapsConfig.SkinsById[targetId]
			if skin == nil or profile.unlockedSkins[targetId] or skin.costCoins <= 0 then
				return
			end
			if profile.coins >= skin.costCoins then
				profile.coins -= skin.costCoins
				profile.unlockedSkins[targetId] = true
				profile.equippedSkin = targetId
				DataService.Sync(player)
			end
		elseif action == "EquipSkin" then
			if profile.unlockedSkins[targetId] then
				profile.equippedSkin = targetId
				DataService.Sync(player)
				local eq = CombatService.GetEquippedWeapon(player)
				ReplicationService.SyncPlayerWeapon(player, if eq ~= nil then eq.id else nil, nil)
			end
		elseif action == "UnlockWrap" then
			local wrap = SkinsWrapsConfig.WrapsById[targetId]
			if wrap == nil or profile.unlockedWraps[targetId] or wrap.costCoins <= 0 or wrap.masteryElims > 0 then
				return
			end
			if profile.coins >= wrap.costCoins then
				profile.coins -= wrap.costCoins
				profile.unlockedWraps[targetId] = true
				profile.equippedWrap = targetId
				DataService.Sync(player)
				local eq = CombatService.GetEquippedWeapon(player)
				ReplicationService.SyncPlayerWeapon(player, if eq ~= nil then eq.id else nil, nil)
			end
		elseif action == "EquipWrap" then
			if profile.unlockedWraps[targetId] then
				profile.equippedWrap = targetId
				DataService.Sync(player)
				local eq = CombatService.GetEquippedWeapon(player)
				ReplicationService.SyncPlayerWeapon(player, if eq ~= nil then eq.id else nil, nil)
			end
		elseif action == "UnlockCharm" then
			local charm = SkinsWrapsConfig.CharmsById[targetId]
			if charm == nil or profile.unlockedCharms[targetId] or charm.costCoins <= 0 then
				return
			end
			if profile.coins >= charm.costCoins then
				profile.coins -= charm.costCoins
				profile.unlockedCharms[targetId] = true
				profile.equippedCharm = targetId
				DataService.Sync(player)
				local eq = CombatService.GetEquippedWeapon(player)
				ReplicationService.SyncPlayerWeapon(player, if eq ~= nil then eq.id else nil, nil)
			end
		elseif action == "EquipCharm" then
			if profile.unlockedCharms[targetId] then
				profile.equippedCharm = targetId
				DataService.Sync(player)
				local eq = CombatService.GetEquippedWeapon(player)
				ReplicationService.SyncPlayerWeapon(player, if eq ~= nil then eq.id else nil, nil)
			end
		elseif action == "UnlockFinisher" then
			local fin = SkinsWrapsConfig.FinishersById[targetId]
			if fin == nil or profile.unlockedFinishers[targetId] or fin.costCoins <= 0 then
				return
			end
			if profile.coins >= fin.costCoins then
				profile.coins -= fin.costCoins
				profile.unlockedFinishers[targetId] = true
				profile.equippedFinisher = targetId
				DataService.Sync(player)
			end
		elseif action == "EquipFinisher" then
			if profile.unlockedFinishers[targetId] then
				profile.equippedFinisher = targetId
				DataService.Sync(player)
			end
		elseif action == "UnlockEmote" then
			local emo = SkinsWrapsConfig.EmotesById[targetId]
			if emo == nil or profile.unlockedEmotes[targetId] or emo.costCoins <= 0 then
				return
			end
			if profile.coins >= emo.costCoins then
				profile.coins -= emo.costCoins
				profile.unlockedEmotes[targetId] = true
				profile.equippedEmote = targetId
				DataService.Sync(player)
			end
		elseif action == "EquipEmote" then
			if profile.unlockedEmotes[targetId] then
				profile.equippedEmote = targetId
				DataService.Sync(player)
			end
		elseif action == "BuyDailyOffer" then
			-- Transparent direct purchase from today's deterministic UTC shop (zero random items)
			local offers = SkinsWrapsConfig.GetDailyShopOffers(os.time())
			for _, offer in offers do
				if offer.offerId == targetId then
					if profile.coins < offer.saleCoins then
						return
					end
					if offer.kind == "Skin" and not profile.unlockedSkins[offer.itemId] then
						profile.coins -= offer.saleCoins
						profile.unlockedSkins[offer.itemId] = true
						profile.equippedSkin = offer.itemId
						DataService.Sync(player)
					elseif offer.kind == "Wrap" and not profile.unlockedWraps[offer.itemId] then
						profile.coins -= offer.saleCoins
						profile.unlockedWraps[offer.itemId] = true
						profile.equippedWrap = offer.itemId
						DataService.Sync(player)
					elseif offer.kind == "Charm" and not profile.unlockedCharms[offer.itemId] then
						profile.coins -= offer.saleCoins
						profile.unlockedCharms[offer.itemId] = true
						profile.equippedCharm = offer.itemId
						DataService.Sync(player)
					elseif offer.kind == "Finisher" and not profile.unlockedFinishers[offer.itemId] then
						profile.coins -= offer.saleCoins
						profile.unlockedFinishers[offer.itemId] = true
						profile.equippedFinisher = offer.itemId
						DataService.Sync(player)
					elseif offer.kind == "Emote" and not profile.unlockedEmotes[offer.itemId] then
						profile.coins -= offer.saleCoins
						profile.unlockedEmotes[offer.itemId] = true
						profile.equippedEmote = offer.itemId
						DataService.Sync(player)
					end
					return
				end
			end
		elseif action == "ReportSlide" then
			DataService.AddTaskProgress(player, "Slides", 1)
		end
	end)

	-- 30-Tier Deterministic Season Pass Claim (Free + Premium Track)
	Remotes.Get("PassClaim").OnServerEvent:Connect(function(player: Player, tierRaw: unknown, trackRaw: unknown)
		if not allowShopRequest(player) or not isFiniteNumber(tierRaw) then
			return
		end
		local profile = DataService.Get(player)
		if profile == nil then
			return
		end
		local tier = math.floor(tierRaw :: number)
		local key = tostring(tier)
		if tier < 1 or tier > #SkinsWrapsConfig.SeasonPass then
			return
		end
		local def = SkinsWrapsConfig.SeasonPass[tier]
		if profile.seasonXp < def.xpRequired then
			return
		end

		if trackRaw == "Premium" then
			if not profile.hasSeasonPassPremium or profile.claimedPremiumPassTiers[key] then
				return
			end
			profile.claimedPremiumPassTiers[key] = true
			local bonusCoins = if tier % 10 == 0 then 300 else 150
			local bonusKeys = if tier % 5 == 0 then 5 else 3
			DataService.GrantRewards(player, bonusKeys, bonusCoins, 0, 0, 0)
			return
		end

		if profile.claimedPassTiers[key] then
			return
		end
		profile.claimedPassTiers[key] = true
		if def.rewardType == "coins" then
			DataService.GrantRewards(player, 0, def.rewardAmount, 0, 0, 0)
		elseif def.rewardType == "keys" then
			DataService.GrantRewards(player, def.rewardAmount, 0, 0, 0, 0)
		elseif def.rewardType == "skin" and def.rewardItemId ~= nil then
			profile.unlockedSkins[def.rewardItemId] = true
			DataService.Sync(player)
		elseif def.rewardType == "wrap" and def.rewardItemId ~= nil then
			profile.unlockedWraps[def.rewardItemId] = true
			DataService.Sync(player)
		elseif def.rewardType == "charm" and def.rewardItemId ~= nil then
			profile.unlockedCharms[def.rewardItemId] = true
			DataService.Sync(player)
		elseif def.rewardType == "finisher" and def.rewardItemId ~= nil then
			profile.unlockedFinishers[def.rewardItemId] = true
			DataService.Sync(player)
		elseif def.rewardType == "emote" and def.rewardItemId ~= nil then
			profile.unlockedEmotes[def.rewardItemId] = true
			DataService.Sync(player)
		end
	end)

	-- 5 Loadout Presets (3 Free + 2 VIP) Save / 1-Click Load
	Remotes.Get("PresetAction").OnServerEvent:Connect(function(player: Player, rawPayload: unknown)
		if not allowShopRequest(player) or typeof(rawPayload) ~= "table" then
			return
		end
		local profile = DataService.Get(player)
		if profile == nil then
			return
		end
		local payload = rawPayload :: { [string]: unknown }
		local action = payload.action
		local slotRaw = payload.slotIndex
		if typeof(action) ~= "string" or not isFiniteNumber(slotRaw) then
			return
		end
		local slotIdx = math.floor(slotRaw :: number)
		if not MonetizationConfig.IsPresetSlotAllowed(slotIdx, profile.hasVip) then
			Remotes.Get("MonetizationNotice"):FireClient(player, { code = "preset_vip_locked" })
			return
		end

		if action == "Save" then
			profile.presets[slotIdx] = {
				Primary = profile.loadout.Primary,
				Secondary = profile.loadout.Secondary,
				Melee = profile.loadout.Melee,
				Utility = profile.loadout.Utility,
			}
			DataService.Sync(player)
		elseif action == "Load" then
			local preset = profile.presets[slotIdx]
			if preset == nil then
				return
			end
			local pDef = WeaponConfig.Get(preset.Primary)
			local sDef = WeaponConfig.Get(preset.Secondary)
			local mDef = WeaponConfig.Get(preset.Melee)
			local uDef = WeaponConfig.Get(preset.Utility)
			profile.loadout.Primary = if pDef ~= nil and pDef.slot == "Primary" and profile.unlockedWeapons[preset.Primary]
				then preset.Primary
				else WeaponConfig.DefaultLoadout.Primary
			profile.loadout.Secondary = if sDef ~= nil and sDef.slot == "Secondary" and profile.unlockedWeapons[preset.Secondary]
				then preset.Secondary
				else WeaponConfig.DefaultLoadout.Secondary
			profile.loadout.Melee = if mDef ~= nil and mDef.slot == "Melee" and profile.unlockedWeapons[preset.Melee]
				then preset.Melee
				else WeaponConfig.DefaultLoadout.Melee
			profile.loadout.Utility = if uDef ~= nil and uDef.slot == "Utility" and profile.unlockedWeapons[preset.Utility]
				then preset.Utility
				else WeaponConfig.DefaultLoadout.Utility
			CombatService.ResetLoadoutAmmo(player)
			DataService.Sync(player)
		end
	end)

	-- 7-Day Daily Login Bonus Claim
	Remotes.Get("LoginClaim").OnServerEvent:Connect(function(player: Player, dayRaw: unknown)
		if not allowShopRequest(player) or not isFiniteNumber(dayRaw) then
			return
		end
		local profile = DataService.Get(player)
		if profile == nil then
			return
		end
		local day = math.floor(dayRaw :: number)
		local key = tostring(day)
		if day < 1 or day > profile.loginStreak or day > #SkinsWrapsConfig.DailyLogin7 or profile.claimedLoginDays[key] then
			return
		end
		local def = SkinsWrapsConfig.DailyLogin7[day]
		profile.claimedLoginDays[key] = true
		DataService.GrantRewards(player, def.keys, def.coins, 40, 0, 50)
	end)

	-- Beginner / Daily / Weekly Tasks + Weapon Mastery + Map Contracts Claim
	Remotes.Get("ContractClaim").OnServerEvent:Connect(function(player: Player, claimId: unknown)
		if not allowShopRequest(player) then
			return
		end
		local profile = DataService.Get(player)
		if profile == nil or typeof(claimId) ~= "string" then
			return
		end

		if string.sub(claimId, 1, 8) == "mastery:" then
			local parts = string.split(claimId, ":")
			local wid = parts[2]
			local tierNum = tonumber(parts[3])
			if wid == nil or tierNum == nil then
				return
			end
			local mState = profile.weaponMastery[wid]
			if mState == nil or mState.claimedTiers[tostring(tierNum)] then
				return
			end
			for _, ms in EventsTasksConfig.MasteryMilestones do
				if ms.tier == tierNum and mState.elims >= ms.elims then
					mState.claimedTiers[tostring(tierNum)] = true
					if ms.rewardWrap ~= nil then
						profile.unlockedWraps[ms.rewardWrap] = true
					end
					DataService.GrantRewards(player, ms.rewardKeys, ms.rewardCoins, 60, 0, 80)
					return
				end
			end
			return
		end

		if string.sub(claimId, 1, 4) == "map:" then
			local parts = string.split(claimId, ":")
			local mid = parts[2]
			local tierNum = tonumber(parts[3])
			if mid == nil or tierNum == nil then
				return
			end
			local mc = profile.mapContracts[mid]
			if mc == nil or mc.claimedTiers[tostring(tierNum)] then
				return
			end
			for _, def in EventsTasksConfig.MapContracts do
				if def.tier == tierNum and mc.roundsWon >= def.roundsWon then
					mc.claimedTiers[tostring(tierNum)] = true
					if def.rewardCharm ~= nil then
						profile.unlockedCharms[def.rewardCharm] = true
					end
					DataService.GrantRewards(player, def.rewardKeys, def.rewardCoins, 60, 0, 80)
					return
				end
			end
			return
		end

		local taskDef = EventsTasksConfig.GetTask(claimId)
		local st = profile.tasks[claimId]
		if taskDef == nil or st == nil or st.claimed or st.progress < taskDef.goal then
			return
		end
		st.claimed = true
		DataService.GrantRewards(player, taskDef.rewardKeys, taskDef.rewardCoins, 50, taskDef.rewardEventTokens, 90)
	end)

	-- Pro Crosshair Code Import
	Remotes.Get("CrosshairImport").OnServerEvent:Connect(function(player: Player, rawCode: unknown)
		if not allowShopRequest(player) then
			return
		end
		local profile = DataService.Get(player)
		if profile == nil then
			return
		end
		local decoded = CrosshairCode.Decode(rawCode)
		if decoded == nil then
			return
		end
		profile.settings.crosshairStyle = decoded.style
		profile.settings.crosshairColor = decoded.color
		profile.settings.crosshairSize = decoded.size
		profile.settings.crosshairGap = decoded.gap
		profile.settings.crosshairThickness = decoded.thickness
		profile.settings.crosshairOutline = decoded.outline
		DataService.Sync(player)
	end)

	-- Trigger Victory Emote VFX
	Remotes.Get("TriggerEmote").OnServerEvent:Connect(function(player: Player)
		if not allowShopRequest(player) then
			return
		end
		local profile = DataService.Get(player)
		local char = player.Character
		local root = if char ~= nil then char:FindFirstChild("HumanoidRootPart") else nil
		if profile == nil or root == nil or not root:IsA("BasePart") then
			return
		end
		local emo = SkinsWrapsConfig.GetEmote(profile.equippedEmote)
		Remotes.Get("CombatVfx"):FireAllClients({
			kind = "Emote",
			pos = root.Position,
			style = emo.style,
			playerName = player.Name,
			color = { 0, 229, 255 },
		})
		ReplicationService.BroadcastAction(player, {
			kind = "Emote3D",
			pos = root.Position,
			style = emo.style,
			color = { 0, 229, 255 },
		})
	end)

	-- Hardened Settings Update (rate-limited + NaN/Inf guarded)
	Remotes.Get("SettingsUpdate").OnServerEvent:Connect(function(player: Player, key: unknown, value: unknown)
		if not allowShopRequest(player) then
			return
		end
		local profile = DataService.Get(player)
		if profile == nil or typeof(key) ~= "string" then
			return
		end

		if key == "fov" and isFiniteNumber(value) then
			profile.settings.fov = math.clamp(math.floor(value :: number), 75, 120)
		elseif key == "sensitivity" and isFiniteNumber(value) then
			profile.settings.sensitivity = math.clamp(value :: number, 0.1, 2.0)
		elseif key == "scopedSensitivity" and isFiniteNumber(value) then
			profile.settings.scopedSensitivity = math.clamp(value :: number, 0.2, 2.0)
		elseif key == "crosshairSize" and isFiniteNumber(value) then
			profile.settings.crosshairSize = math.clamp(math.floor(value :: number), 4, 20)
		elseif key == "crosshairGap" and isFiniteNumber(value) then
			profile.settings.crosshairGap = math.clamp(math.floor(value :: number), 1, 16)
		elseif key == "crosshairThickness" and isFiniteNumber(value) then
			profile.settings.crosshairThickness = math.clamp(math.floor(value :: number), 1, 6)
		elseif key == "deviceQueueMode" and (value == "Crossplay" or value == "PC" or value == "Mobile") then
			profile.settings.deviceQueueMode = value
		elseif key == "language" and (value == "vi" or value == "en") then
			profile.settings.language = value
		elseif
			key == "crosshairColor"
			and (value == "Cyan" or value == "Green" or value == "Gold" or value == "White" or value == "Coral")
		then
			profile.settings.crosshairColor = value
		elseif key == "crosshairStyle" and (value == "Hybrid" or value == "Cross" or value == "Dot") then
			profile.settings.crosshairStyle = value
		elseif key == "crosshairOutline" and typeof(value) == "boolean" then
			profile.settings.crosshairOutline = value
		elseif key == "lowGfx" and typeof(value) == "boolean" then
			profile.settings.lowGfx = value
		elseif key == "autoSprint" and typeof(value) == "boolean" then
			profile.settings.autoSprint = value
		elseif key == "easySlide" and typeof(value) == "boolean" then
			profile.settings.easySlide = value
		elseif key == "cameraShake" and typeof(value) == "boolean" then
			profile.settings.cameraShake = value
		elseif key == "aimAssistStrength" and isFiniteNumber(value) then
			profile.settings.aimAssistStrength = math.clamp(math.floor(value :: number), 0, 100)
		elseif key == "mobileAutoShoot" and typeof(value) == "boolean" then
			profile.settings.mobileAutoShoot = value
		elseif key == "adsMode" and (value == "Hold" or value == "Toggle") then
			profile.settings.adsMode = value
		elseif key == "invertY" and typeof(value) == "boolean" then
			profile.settings.invertY = value
		elseif key == "autoReload" and typeof(value) == "boolean" then
			profile.settings.autoReload = value
		elseif key == "damageNumberStyle" and (value == "Pop" or value == "Stack") then
			profile.settings.damageNumberStyle = value
		elseif key == "killSound" and typeof(value) == "string" and BallisticsConfig.KillSoundById[value] ~= nil then
			profile.settings.killSound = value
		elseif key == "colorblindMode" and typeof(value) == "string" and BallisticsConfig.PaletteById[value] ~= nil then
			profile.settings.colorblindMode = value
		elseif key == "reducedMotion" and typeof(value) == "boolean" then
			profile.settings.reducedMotion = value
		elseif key == "killcamEnabled" and typeof(value) == "boolean" then
			profile.settings.killcamEnabled = value
		elseif key == "darkFlash" and typeof(value) == "boolean" then
			profile.settings.darkFlash = value
		elseif key == "keybind" and typeof(value) == "table" then
			local req = value :: { [string]: unknown }
			if typeof(req.action) == "string" and typeof(req.key) == "string" then
				local nextMap, ok = BallisticsConfig.ApplyKeybindRemap(profile.settings.keybinds, req.action, req.key)
				if ok then
					profile.settings.keybinds = nextMap
				else
					return
				end
			else
				return
			end
		elseif key == "resetKeybinds" then
			profile.settings.keybinds = BallisticsConfig.CloneDefaultKeybinds()
		else
			return
		end
		DataService.Sync(player)
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		LastActionAt[player] = nil
	end)
end

return ShopService
