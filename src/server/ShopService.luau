--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EventsTasksConfig = require(Shared:WaitForChild("EventsTasksConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SkinsWrapsConfig = require(Shared:WaitForChild("SkinsWrapsConfig"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))

local CombatService = require(script.Parent.CombatService)
local DataService = require(script.Parent.DataService)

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

local function assignLoadoutSlot(
	loadout: { Primary: string, Secondary: string, Melee: string, Utility: string },
	slot: WeaponConfig.WeaponSlot,
	weaponId: string
)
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
			end
		elseif action == "EquipWrap" then
			if profile.unlockedWraps[targetId] then
				profile.equippedWrap = targetId
				DataService.Sync(player)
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
		elseif action == "BuyDailyOffer" then
			-- Transparent direct purchase from today's deterministic UTC shop (ZERO lootboxes)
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
					elseif offer.kind == "Finisher" and not profile.unlockedFinishers[offer.itemId] then
						profile.coins -= offer.saleCoins
						profile.unlockedFinishers[offer.itemId] = true
						profile.equippedFinisher = offer.itemId
						DataService.Sync(player)
					end
					return
				end
			end
		elseif action == "ReportSlide" then
			DataService.AddTaskProgress(player, "Slides", 1)
		end
	end)

	Remotes.Get("ContractClaim").OnServerEvent:Connect(function(player: Player, claimId: unknown)
		if not allowShopRequest(player) then
			return
		end
		local profile = DataService.Get(player)
		if profile == nil or typeof(claimId) ~= "string" then
			return
		end

		-- Check Weapon Mastery Milestone claim ("mastery:<weaponId>:<tier>")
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
					DataService.GrantRewards(player, ms.rewardKeys, ms.rewardCoins, 60, 0)
					return
				end
			end
			return
		end

		-- Standard Beginner / Daily / Weekly Task claim
		local taskDef = EventsTasksConfig.GetTask(claimId)
		local st = profile.tasks[claimId]
		if taskDef == nil or st == nil or st.claimed or st.progress < taskDef.goal then
			return
		end
		st.claimed = true
		DataService.GrantRewards(player, taskDef.rewardKeys, taskDef.rewardCoins, 50, taskDef.rewardEventTokens)
	end)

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
		elseif key == "crosshairColor" and (value == "Cyan" or value == "Green" or value == "Gold" or value == "White") then
			profile.settings.crosshairColor = value
		elseif key == "crosshairStyle" and (value == "Hybrid" or value == "Cross" or value == "Dot") then
			profile.settings.crosshairStyle = value
		elseif key == "lowGfx" and typeof(value) == "boolean" then
			profile.settings.lowGfx = value
		elseif key == "autoSprint" and typeof(value) == "boolean" then
			profile.settings.autoSprint = value
		elseif key == "easySlide" and typeof(value) == "boolean" then
			profile.settings.easySlide = value
		elseif key == "cameraShake" and typeof(value) == "boolean" then
			profile.settings.cameraShake = value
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
