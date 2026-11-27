--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioFX = require(Shared:WaitForChild("AudioFX"))
local CrosshairCode = require(Shared:WaitForChild("CrosshairCode"))
local EventsTasksConfig = require(Shared:WaitForChild("EventsTasksConfig"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Localization = require(Shared:WaitForChild("Localization"))
local MapRegistry = require(Shared:WaitForChild("MapRegistry"))
local RankedConfig = require(Shared:WaitForChild("RankedConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SkinsWrapsConfig = require(Shared:WaitForChild("SkinsWrapsConfig"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))

local MovementController = require(script.Parent.MovementController)
local ViewmodelController = require(script.Parent.ViewmodelController)
local WeaponController = require(script.Parent.WeaponController)

type ModalTab = "Weapons" | "Skins" | "Wraps" | "Charms" | "Shop" | "Pass" | "Events" | "Career"

type ScoreboardRow = {
	name: string,
	team: string,
	kills: number,
	deaths: number,
	assists: number,
	streak: number,
	pingMs: number,
}

type MatchSnapshot = {
	phase: string,
	eventId: string?,
	isRanked: boolean?,
	scoreA: number?,
	scoreB: number?,
	round: number?,
	timeLeft: number?,
	matchPoint: boolean?,
	maps: { MapRegistry.MapDef }?,
	overrideLoadout: WeaponConfig.Loadout?,
	gunGameWeaponId: string?,
	gunGameTier: number?,
	gunGameMax: number?,
	scoreboard: { ScoreboardRow }?,
}

type ClientProfile = {
	keys: number,
	coins: number,
	eventTokens: number,
	level: number,
	seasonXp: number,
	seasonTier: number,
	claimedPassTiers: { [string]: boolean },
	loginStreak: number,
	claimedLoginDays: { [string]: boolean },
	wins: number,
	losses: number,
	winStreak: number,
	bestStreak: number,
	rankedElo: number,
	rankedPeakElo: number,
	rankedWins: number,
	rankedLosses: number,
	careerStats: { kills: number, deaths: number, headshots: number, matchesPlayed: number, matchesWon: number },
	unlockedWeapons: { [string]: boolean },
	unlockedSkins: { [string]: boolean },
	unlockedWraps: { [string]: boolean },
	unlockedCharms: { [string]: boolean },
	unlockedFinishers: { [string]: boolean },
	unlockedEmotes: { [string]: boolean },
	loadout: WeaponConfig.Loadout,
	equippedSkin: string,
	equippedWrap: string,
	equippedCharm: string,
	equippedFinisher: string,
	equippedEmote: string,
	tasks: { [string]: { progress: number, claimed: boolean } },
	weaponMastery: { [string]: { elims: number, claimedTiers: { [string]: boolean } } },
	mapContracts: { [string]: { roundsWon: number, claimedTiers: { [string]: boolean } } },
	settings: GameConfig.PlayerSettings,
}

local HUDController = {}

local LocalPlayer = Players.LocalPlayer
local Profile: ClientProfile? = nil
local MatchState: MatchSnapshot = { phase = "Lobby", scoreA = 0, scoreB = 0 }
local Lang = "vi"
local ActiveTab: ModalTab = "Weapons"
local PhaseTimerEnd = 0
local Started = false

local THEME = {
	bg = Color3.fromRGB(14, 18, 26),
	surface = Color3.fromRGB(22, 28, 40),
	elevated = Color3.fromRGB(30, 38, 54),
	border = Color3.fromRGB(52, 64, 86),
	fg = Color3.fromRGB(244, 247, 252),
	muted = Color3.fromRGB(154, 166, 188),
	accent = Color3.fromRGB(0, 229, 255),
	gold = Color3.fromRGB(255, 196, 36),
	ok = Color3.fromRGB(54, 242, 154),
	orange = Color3.fromRGB(255, 130, 48),
	coral = Color3.fromRGB(255, 84, 68),
}

local CROSSHAIR_PALETTE: { [string]: Color3 } = {
	Cyan = THEME.accent,
	Green = THEME.ok,
	Gold = THEME.gold,
	White = THEME.fg,
	Coral = THEME.coral,
}

local function addCornerAndStroke(inst: GuiObject, radiusPx: number, strokeCol: Color3?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radiusPx)
	c.Parent = inst
	if strokeCol ~= nil then
		local s = Instance.new("UIStroke")
		s.Color = strokeCol
		s.Thickness = 1.5
		s.Parent = inst
	end
end

local function addAspect(inst: GuiObject, ratio: number)
	local ar = Instance.new("UIAspectRatioConstraint")
	ar.AspectRatio = ratio
	ar.AspectType = Enum.AspectType.FitWithinMaxSize
	ar.DominantAxis = Enum.DominantAxis.Width
	ar.Parent = inst
end

local function addSizeBounds(inst: GuiObject, minW: number, minH: number, maxW: number, maxH: number)
	local sc = Instance.new("UISizeConstraint")
	sc.MinSize = Vector2.new(minW, minH)
	sc.MaxSize = Vector2.new(maxW, maxH)
	sc.Parent = inst
end

local function addTextBounds(lbl: TextLabel | TextButton, minSz: number, maxSz: number)
	if lbl:IsA("TextLabel") then
		lbl.TextScaled = true
	else
		lbl.TextScaled = true
	end
	local tc = Instance.new("UITextSizeConstraint")
	tc.MinTextSize = minSz
	tc.MaxTextSize = maxSz
	tc.Parent = lbl
end

local function makeButton(
	parent: Instance,
	text: string,
	size: UDim2,
	pos: UDim2,
	bg: Color3,
	fg: Color3,
	strokeCol: Color3?
): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = bg
	b.Text = text
	b.TextColor3 = fg
	b.Font = Enum.Font.GothamBold
	b.AutoButtonColor = true
	b.BorderSizePixel = 0
	addTextBounds(b, 9, 14)
	addCornerAndStroke(b, 8, strokeCol or THEME.border)
	b.Parent = parent
	return b
end

function HUDController.Init()
	-- Lifecycle hook for Controller Registry
end

function HUDController.Start()
	if Started then
		return
	end
	Started = true

	local gui = Instance.new("ScreenGui")
	gui.Name = "RISEVALS_HUD"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

	-- Flashbang dazzle overlay (bloodless bright prism flash)
	local flashOverlay = Instance.new("Frame")
	flashOverlay.Name = "FlashOverlay"
	flashOverlay.Size = UDim2.fromScale(1, 1)
	flashOverlay.BackgroundColor3 = Color3.fromRGB(240, 248, 255)
	flashOverlay.BackgroundTransparency = 1
	flashOverlay.BorderSizePixel = 0
	flashOverlay.ZIndex = 20
	flashOverlay.Visible = false
	flashOverlay.Parent = gui

	-- 1. Top Center Scoreboard
	local topBar = Instance.new("Frame")
	topBar.Name = "TopScoreboard"
	topBar.AnchorPoint = Vector2.new(0.5, 0)
	topBar.Size = UDim2.fromScale(0.32, 0.085)
	topBar.Position = UDim2.new(0.5, 0, 0.015, 0)
	topBar.BackgroundColor3 = THEME.bg
	topBar.BackgroundTransparency = 0.12
	topBar.BorderSizePixel = 0
	addAspect(topBar, 6.4)
	addSizeBounds(topBar, 270, 44, 440, 68)
	addCornerAndStroke(topBar, 10, THEME.border)
	topBar.Parent = gui

	local scoreALbl = Instance.new("TextLabel")
	scoreALbl.Size = UDim2.fromScale(0.18, 0.78)
	scoreALbl.Position = UDim2.fromScale(0.03, 0.11)
	scoreALbl.BackgroundColor3 = THEME.surface
	scoreALbl.Text = "0"
	scoreALbl.TextColor3 = THEME.accent
	scoreALbl.Font = Enum.Font.GothamBlack
	scoreALbl.BorderSizePixel = 0
	addTextBounds(scoreALbl, 14, 24)
	addCornerAndStroke(scoreALbl, 8, nil)
	scoreALbl.Parent = topBar

	local scoreBLbl = Instance.new("TextLabel")
	scoreBLbl.AnchorPoint = Vector2.new(1, 0)
	scoreBLbl.Size = UDim2.fromScale(0.18, 0.78)
	scoreBLbl.Position = UDim2.fromScale(0.97, 0.11)
	scoreBLbl.BackgroundColor3 = THEME.surface
	scoreBLbl.Text = "0"
	scoreBLbl.TextColor3 = THEME.orange
	scoreBLbl.Font = Enum.Font.GothamBlack
	scoreBLbl.BorderSizePixel = 0
	addTextBounds(scoreBLbl, 14, 24)
	addCornerAndStroke(scoreBLbl, 8, nil)
	scoreBLbl.Parent = topBar

	local phaseLbl = Instance.new("TextLabel")
	phaseLbl.AnchorPoint = Vector2.new(0.5, 0)
	phaseLbl.Size = UDim2.fromScale(0.56, 0.44)
	phaseLbl.Position = UDim2.fromScale(0.5, 0.08)
	phaseLbl.BackgroundTransparency = 1
	phaseLbl.Text = "RISEVALS · SẢNH ĐẤU"
	phaseLbl.TextColor3 = THEME.fg
	phaseLbl.Font = Enum.Font.GothamBold
	addTextBounds(phaseLbl, 10, 15)
	phaseLbl.Parent = topBar

	local subPhaseLbl = Instance.new("TextLabel")
	subPhaseLbl.AnchorPoint = Vector2.new(0.5, 1)
	subPhaseLbl.Size = UDim2.fromScale(0.56, 0.38)
	subPhaseLbl.Position = UDim2.fromScale(0.5, 0.92)
	subPhaseLbl.BackgroundTransparency = 1
	subPhaseLbl.Text = "First to 5"
	subPhaseLbl.TextColor3 = THEME.muted
	subPhaseLbl.Font = Enum.Font.GothamMedium
	addTextBounds(subPhaseLbl, 9, 13)
	subPhaseLbl.Parent = topBar

	-- 2. Top-Right Wallet & Quick Actions
	local topRight = Instance.new("Frame")
	topRight.Name = "TopWallet"
	topRight.AnchorPoint = Vector2.new(1, 0)
	topRight.Size = UDim2.fromScale(0.30, 0.065)
	topRight.Position = UDim2.fromScale(0.985, 0.015)
	topRight.BackgroundColor3 = THEME.bg
	topRight.BackgroundTransparency = 0.12
	topRight.BorderSizePixel = 0
	addAspect(topRight, 7.4)
	addSizeBounds(topRight, 240, 36, 400, 52)
	addCornerAndStroke(topRight, 10, THEME.border)
	topRight.Parent = gui

	local statsLbl = Instance.new("TextLabel")
	statsLbl.Size = UDim2.fromScale(0.62, 1)
	statsLbl.Position = UDim2.fromScale(0.03, 0)
	statsLbl.BackgroundTransparency = 1
	statsLbl.Text = "K:20 · C:200 · ELO:600"
	statsLbl.TextColor3 = THEME.fg
	statsLbl.Font = Enum.Font.GothamBold
	statsLbl.TextXAlignment = Enum.TextXAlignment.Left
	addTextBounds(statsLbl, 9, 13)
	statsLbl.Parent = topRight

	local shopBtn = makeButton(topRight, Localization.T(Lang, "btn_armory"), UDim2.fromScale(0.16, 0.72), UDim2.fromScale(0.66, 0.14), THEME.surface, THEME.accent, THEME.accent)
	local setBtn = makeButton(topRight, Localization.T(Lang, "btn_settings"), UDim2.fromScale(0.14, 0.72), UDim2.fromScale(0.84, 0.14), THEME.surface, THEME.fg, THEME.border)

	-- 3. Killfeed
	local feedFrame = Instance.new("Frame")
	feedFrame.AnchorPoint = Vector2.new(1, 0)
	feedFrame.Size = UDim2.fromScale(0.26, 0.20)
	feedFrame.Position = UDim2.fromScale(0.985, 0.095)
	feedFrame.BackgroundTransparency = 1
	feedFrame.Parent = gui
	local feedLayout = Instance.new("UIListLayout")
	feedLayout.Padding = UDim.new(0, 4)
	feedLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	feedLayout.Parent = feedFrame

	-- 4. Center Dynamic Crosshair + Hitmarker + Status Banner + Scope
	local crosshair = Instance.new("Frame")
	crosshair.AnchorPoint = Vector2.new(0.5, 0.5)
	crosshair.Size = UDim2.fromOffset(2, 2)
	crosshair.Position = UDim2.fromScale(0.5, 0.5)
	crosshair.BackgroundTransparency = 1
	crosshair.Parent = gui

	local centerDot = Instance.new("Frame")
	centerDot.AnchorPoint = Vector2.new(0.5, 0.5)
	centerDot.Size = UDim2.fromOffset(3, 3)
	centerDot.Position = UDim2.fromScale(0.5, 0.5)
	centerDot.BackgroundColor3 = THEME.accent
	centerDot.BorderSizePixel = 0
	centerDot.Parent = crosshair

	type ArmDef = { dx: number, dy: number, vertical: boolean }
	local arms: { Frame } = {}
	local armDefs: { ArmDef } = {
		{ dx = 0, dy = -1, vertical = true },
		{ dx = 0, dy = 1, vertical = true },
		{ dx = -1, dy = 0, vertical = false },
		{ dx = 1, dy = 0, vertical = false },
	}
	for _ in armDefs do
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.BackgroundColor3 = THEME.accent
		f.BorderSizePixel = 0
		local st = Instance.new("UIStroke")
		st.Color = Color3.fromRGB(10, 14, 20)
		st.Thickness = 1
		st.Parent = f
		f.Parent = crosshair
		table.insert(arms, f)
	end

	local function applyCrosshairLayout()
		local sz = if Profile ~= nil then Profile.settings.crosshairSize else 8
		local gap = if Profile ~= nil then Profile.settings.crosshairGap else 5
		local thick = if Profile ~= nil then Profile.settings.crosshairThickness else 2
		local style = if Profile ~= nil then Profile.settings.crosshairStyle else "Hybrid"
		local colName = if Profile ~= nil then Profile.settings.crosshairColor else "Cyan"
		local outlineOn = if Profile ~= nil then Profile.settings.crosshairOutline else true
		local col = CROSSHAIR_PALETTE[colName] or THEME.accent

		centerDot.Visible = style == "Dot" or style == "Hybrid"
		centerDot.BackgroundColor3 = col
		local showArms = style == "Cross" or style == "Hybrid"
		local offset = gap + (sz // 2)
		for i, arm in arms do
			arm.Visible = showArms
			arm.BackgroundColor3 = col
			local st = arm:FindFirstChildOfClass("UIStroke")
			if st ~= nil then
				st.Enabled = outlineOn
			end
			local d = armDefs[i]
			if d.vertical then
				arm.Size = UDim2.fromOffset(thick, sz)
				arm.Position = UDim2.fromOffset(0, d.dy * offset)
			else
				arm.Size = UDim2.fromOffset(sz, thick)
				arm.Position = UDim2.fromOffset(d.dx * offset, 0)
			end
		end
	end

	local hitLbl = Instance.new("TextLabel")
	hitLbl.AnchorPoint = Vector2.new(0.5, 0)
	hitLbl.Size = UDim2.fromScale(0.20, 0.045)
	hitLbl.Position = UDim2.fromScale(0.5, 0.53)
	hitLbl.BackgroundTransparency = 1
	hitLbl.Text = ""
	hitLbl.TextColor3 = THEME.gold
	hitLbl.Font = Enum.Font.GothamBlack
	addTextBounds(hitLbl, 12, 20)
	hitLbl.Parent = gui

	local scopeOverlay = Instance.new("Frame")
	scopeOverlay.Size = UDim2.fromScale(1, 1)
	scopeOverlay.BackgroundTransparency = 1
	scopeOverlay.Visible = false
	scopeOverlay.Parent = gui
	local scopeH = Instance.new("Frame")
	scopeH.Size = UDim2.new(1, 0, 0, 2)
	scopeH.Position = UDim2.fromScale(0, 0.5)
	scopeH.BackgroundColor3 = THEME.ok
	scopeH.BorderSizePixel = 0
	scopeH.Parent = scopeOverlay
	local scopeV = Instance.new("Frame")
	scopeV.Size = UDim2.new(0, 2, 1, 0)
	scopeV.Position = UDim2.fromScale(0.5, 0)
	scopeV.BackgroundColor3 = THEME.ok
	scopeV.BorderSizePixel = 0
	scopeV.Parent = scopeOverlay

	-- 5. Bottom Center: HP + Ammo + 4-Slot Hotbar
	local bottomWrap = Instance.new("Frame")
	bottomWrap.Name = "BottomCombatBar"
	bottomWrap.AnchorPoint = Vector2.new(0.5, 1)
	bottomWrap.Size = UDim2.fromScale(0.44, 0.16)
	bottomWrap.Position = UDim2.fromScale(0.5, 0.985)
	bottomWrap.BackgroundTransparency = 1
	addAspect(bottomWrap, 4.5)
	addSizeBounds(bottomWrap, 310, 82, 560, 126)
	bottomWrap.Parent = gui

	local hpBack = Instance.new("Frame")
	hpBack.Size = UDim2.fromScale(0.64, 0.22)
	hpBack.Position = UDim2.fromScale(0.02, 0.02)
	hpBack.BackgroundColor3 = THEME.bg
	hpBack.BorderSizePixel = 0
	addCornerAndStroke(hpBack, 6, THEME.border)
	hpBack.Parent = bottomWrap

	local hpFill = Instance.new("Frame")
	hpFill.Size = UDim2.fromScale(1, 1)
	hpFill.BackgroundColor3 = THEME.ok
	hpFill.BorderSizePixel = 0
	addCornerAndStroke(hpFill, 6, nil)
	hpFill.Parent = hpBack

	local hpText = Instance.new("TextLabel")
	hpText.Size = UDim2.fromScale(1, 1)
	hpText.BackgroundTransparency = 1
	hpText.Text = "150 / 150"
	hpText.TextColor3 = THEME.bg
	hpText.Font = Enum.Font.GothamBlack
	addTextBounds(hpText, 11, 14)
	hpText.Parent = hpBack

	local ammoLbl = Instance.new("TextLabel")
	ammoLbl.Size = UDim2.fromScale(0.30, 0.22)
	ammoLbl.Position = UDim2.fromScale(0.68, 0.02)
	ammoLbl.BackgroundColor3 = THEME.bg
	ammoLbl.Text = "20 / 100"
	ammoLbl.TextColor3 = THEME.fg
	ammoLbl.Font = Enum.Font.GothamBlack
	ammoLbl.BorderSizePixel = 0
	addTextBounds(ammoLbl, 10, 14)
	addCornerAndStroke(ammoLbl, 6, THEME.border)
	ammoLbl.Parent = bottomWrap

	local hotbarRow = Instance.new("Frame")
	hotbarRow.Size = UDim2.fromScale(0.96, 0.48)
	hotbarRow.Position = UDim2.fromScale(0.02, 0.30)
	hotbarRow.BackgroundTransparency = 1
	hotbarRow.Parent = bottomWrap
	local hotbarLayout = Instance.new("UIListLayout")
	hotbarLayout.FillDirection = Enum.FillDirection.Horizontal
	hotbarLayout.Padding = UDim.new(0.018, 0)
	hotbarLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	hotbarLayout.Parent = hotbarRow

	local slotOrder: { WeaponConfig.WeaponSlot } = {
		"Primary" :: WeaponConfig.WeaponSlot,
		"Secondary" :: WeaponConfig.WeaponSlot,
		"Melee" :: WeaponConfig.WeaponSlot,
		"Utility" :: WeaponConfig.WeaponSlot,
	}
	local slotButtons: { [WeaponConfig.WeaponSlot]: TextButton } = {}
	for i = 1, #slotOrder do
		local slot: WeaponConfig.WeaponSlot = slotOrder[i]
		local b = makeButton(hotbarRow, `{i} · {slot}`, UDim2.fromScale(0.236, 1), UDim2.new(), THEME.bg, THEME.fg, THEME.border)
		b.Activated:Connect(function()
			AudioFX.Play("UiClick")
			WeaponController.EquipSlot(slot)
		end)
		slotButtons[slot] = b
	end

	local hintLbl = Instance.new("TextLabel")
	hintLbl.Size = UDim2.fromScale(1, 0.16)
	hintLbl.Position = UDim2.fromScale(0, 0.83)
	hintLbl.BackgroundTransparency = 1
	hintLbl.Text = Localization.T(Lang, "hint_controls")
	hintLbl.TextColor3 = THEME.muted
	hintLbl.Font = Enum.Font.GothamMedium
	addTextBounds(hintLbl, 8, 11)
	hintLbl.Parent = bottomWrap

	-- 6. Hold-Tab Full Match Scoreboard
	local tabModal = Instance.new("Frame")
	tabModal.Name = "ScoreboardModal"
	tabModal.AnchorPoint = Vector2.new(0.5, 0.5)
	tabModal.Size = UDim2.fromScale(0.52, 0.48)
	tabModal.Position = UDim2.fromScale(0.5, 0.46)
	tabModal.BackgroundColor3 = THEME.bg
	tabModal.BackgroundTransparency = 0.08
	tabModal.BorderSizePixel = 0
	tabModal.Visible = false
	addAspect(tabModal, 1.65)
	addSizeBounds(tabModal, 320, 220, 680, 420)
	addCornerAndStroke(tabModal, 12, THEME.accent)
	tabModal.Parent = gui

	local tabTitle = Instance.new("TextLabel")
	tabTitle.Size = UDim2.fromScale(1, 0.14)
	tabTitle.BackgroundTransparency = 1
	tabTitle.Text = Localization.T(Lang, "scoreboard_title")
	tabTitle.TextColor3 = THEME.accent
	tabTitle.Font = Enum.Font.GothamBlack
	addTextBounds(tabTitle, 13, 18)
	tabTitle.Parent = tabModal

	local tabListFrame = Instance.new("Frame")
	tabListFrame.Size = UDim2.fromScale(0.94, 0.80)
	tabListFrame.Position = UDim2.fromScale(0.03, 0.16)
	tabListFrame.BackgroundTransparency = 1
	tabListFrame.Parent = tabModal
	local tabLayout = Instance.new("UIListLayout")
	tabLayout.Padding = UDim.new(0, 6)
	tabLayout.Parent = tabListFrame

	local function rebuildScoreboard()
		for _, ch in tabListFrame:GetChildren() do
			if ch:IsA("Frame") then
				ch:Destroy()
			end
		end
		local rows = MatchState.scoreboard
		if rows == nil or #rows == 0 then
			local empty = Instance.new("Frame")
			empty.Size = UDim2.new(1, 0, 0, 34)
			empty.BackgroundColor3 = THEME.surface
			empty.BorderSizePixel = 0
			addCornerAndStroke(empty, 6, nil)
			empty.Parent = tabListFrame
			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.fromScale(1, 1)
			lbl.BackgroundTransparency = 1
			lbl.Text = `{LocalPlayer.Name} · {Localization.T(Lang, "phase_lobby")}`
			lbl.TextColor3 = THEME.muted
			lbl.Font = Enum.Font.GothamBold
			addTextBounds(lbl, 11, 14)
			lbl.Parent = empty
			return
		end
		for _, r in rows do
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, 0, 0, 34)
			row.BackgroundColor3 = THEME.surface
			row.BorderSizePixel = 0
			addCornerAndStroke(row, 6, if r.team == "A" then THEME.accent else THEME.orange)
			row.Parent = tabListFrame
			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.fromScale(0.96, 1)
			lbl.Position = UDim2.fromScale(0.02, 0)
			lbl.BackgroundTransparency = 1
			lbl.Text = `[{r.team}] {r.name}  |  {r.kills}/{r.deaths}/{r.assists}  |  Streak {r.streak}  |  {r.pingMs}ms`
			lbl.TextColor3 = THEME.fg
			lbl.Font = Enum.Font.GothamBold
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			addTextBounds(lbl, 10, 14)
			lbl.Parent = row
		end
	end

	-- 7. 8-Tab Armory / Skins / Wraps / Charms+Emotes / Shop / Season Pass / Tasks / Career Modal (Key B)
	local shopModal = Instance.new("Frame")
	shopModal.Name = "ArmoryModal"
	shopModal.AnchorPoint = Vector2.new(0.5, 0.5)
	shopModal.Size = UDim2.fromScale(0.74, 0.76)
	shopModal.Position = UDim2.fromScale(0.5, 0.5)
	shopModal.BackgroundColor3 = THEME.bg
	shopModal.BorderSizePixel = 0
	shopModal.Visible = false
	addAspect(shopModal, 1.52)
	addSizeBounds(shopModal, 340, 260, 880, 580)
	addCornerAndStroke(shopModal, 12, THEME.accent)
	shopModal.Parent = gui

	local shopTitle = Instance.new("TextLabel")
	shopTitle.Size = UDim2.fromScale(0.82, 0.085)
	shopTitle.Position = UDim2.fromScale(0.03, 0.018)
	shopTitle.BackgroundTransparency = 1
	shopTitle.Text = Localization.T(Lang, "shop_title")
	shopTitle.TextColor3 = THEME.fg
	shopTitle.Font = Enum.Font.GothamBlack
	shopTitle.TextXAlignment = Enum.TextXAlignment.Left
	addTextBounds(shopTitle, 13, 18)
	shopTitle.Parent = shopModal

	local shopClose = makeButton(shopModal, "X", UDim2.fromScale(0.055, 0.072), UDim2.fromScale(0.925, 0.02), THEME.surface, THEME.fg, THEME.border)
	shopClose.Activated:Connect(function()
		AudioFX.Play("UiClick")
		shopModal.Visible = false
	end)

	local tabBar = Instance.new("Frame")
	tabBar.Size = UDim2.fromScale(0.94, 0.075)
	tabBar.Position = UDim2.fromScale(0.03, 0.11)
	tabBar.BackgroundTransparency = 1
	tabBar.Parent = shopModal
	local tabBarLayout = Instance.new("UIListLayout")
	tabBarLayout.FillDirection = Enum.FillDirection.Horizontal
	tabBarLayout.Padding = UDim.new(0.008, 0)
	tabBarLayout.Parent = tabBar

	local tabButtons: { [ModalTab]: TextButton? } = {}
	local tabDefs: { { id: ModalTab, key: string } } = {
		{ id = "Weapons", key = "tab_weapons" },
		{ id = "Skins", key = "tab_skins" },
		{ id = "Wraps", key = "tab_wraps" },
		{ id = "Charms", key = "tab_charms" },
		{ id = "Shop", key = "tab_shop" },
		{ id = "Pass", key = "tab_pass" },
		{ id = "Events", key = "tab_events" },
		{ id = "Career", key = "tab_career" },
	}

	local shopScroll = Instance.new("ScrollingFrame")
	shopScroll.Size = UDim2.fromScale(0.94, 0.76)
	shopScroll.Position = UDim2.fromScale(0.03, 0.20)
	shopScroll.BackgroundTransparency = 1
	shopScroll.BorderSizePixel = 0
	shopScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	shopScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	shopScroll.ScrollBarThickness = 5
	shopScroll.ScrollBarImageColor3 = THEME.accent
	shopScroll.Parent = shopModal
	local shopList = Instance.new("UIListLayout")
	shopList.Padding = UDim.new(0, 7)
	shopList.Parent = shopScroll

	local function makeRow(heightPx: number, strokeCol: Color3?): Frame
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -10, 0, heightPx)
		row.BackgroundColor3 = THEME.surface
		row.BorderSizePixel = 0
		addCornerAndStroke(row, 8, strokeCol or THEME.border)
		row.Parent = shopScroll
		return row
	end

	local function rebuildShop()
		for _, ch in shopScroll:GetChildren() do
			if ch:IsA("Frame") then
				ch:Destroy()
			end
		end
		for _, td in tabDefs do
			local btn = tabButtons[td.id]
			if btn ~= nil then
				btn.Text = Localization.T(Lang, td.key)
				local active = ActiveTab == td.id
				btn.BackgroundColor3 = if active then THEME.accent else THEME.surface
				btn.TextColor3 = if active then THEME.bg else THEME.fg
			end
		end
		if Profile == nil then
			return
		end
		local prof = Profile

		if ActiveTab == "Weapons" then
			for _, w in WeaponConfig.ListAll() do
				local row = makeRow(46, nil)
				local mastery = prof.weaponMastery[w.id]
				local elims = if mastery ~= nil then mastery.elims else 0
				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.fromScale(0.70, 1)
				lbl.Position = UDim2.fromScale(0.02, 0)
				lbl.BackgroundTransparency = 1
				lbl.Text = `[{Localization.T(Lang, "slot_" .. w.slot)}] {Localization.T(Lang, w.nameKey)} · Dmg {math.floor(w.damage * w.pellets)} · M:{elims}`
				lbl.TextColor3 = THEME.fg
				lbl.Font = Enum.Font.GothamBold
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				addTextBounds(lbl, 9, 13)
				lbl.Parent = row

				local unlocked = prof.unlockedWeapons[w.id] == true
				local eqId = if w.slot == "Primary"
					then prof.loadout.Primary
					elseif w.slot == "Secondary" then prof.loadout.Secondary
					elseif w.slot == "Melee" then prof.loadout.Melee
					else prof.loadout.Utility
				local equipped = eqId == w.id
				local txt = if equipped
					then Localization.T(Lang, "btn_equipped")
					elseif unlocked then Localization.T(Lang, "btn_equip")
					else `{w.unlockCostKeys} K`
				local col = if equipped then THEME.ok elseif unlocked then THEME.accent else THEME.gold
				local b = makeButton(row, txt, UDim2.fromScale(0.22, 0.70), UDim2.fromScale(0.76, 0.15), col, THEME.bg, nil)
				b.Activated:Connect(function()
					AudioFX.Play(if unlocked then "UiClick" else "Purchase")
					Remotes.Get("ShopAction"):FireServer(if unlocked then "EquipWeapon" else "UnlockWeapon", w.id)
				end)
			end
		elseif ActiveTab == "Skins" then
			for _, s in SkinsWrapsConfig.Skins do
				local tierRgb = SkinsWrapsConfig.TierColors[s.tier]
				local row = makeRow(44, Color3.fromRGB(tierRgb[1], tierRgb[2], tierRgb[3]))
				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.fromScale(0.70, 1)
				lbl.Position = UDim2.fromScale(0.02, 0)
				lbl.BackgroundTransparency = 1
				lbl.Text = `[{s.tier}] {Localization.T(Lang, s.nameKey)}`
				lbl.TextColor3 = Color3.fromRGB(s.accentRgb[1], s.accentRgb[2], s.accentRgb[3])
				lbl.Font = Enum.Font.GothamBold
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				addTextBounds(lbl, 10, 14)
				lbl.Parent = row

				local unlocked = prof.unlockedSkins[s.id] == true
				local equipped = prof.equippedSkin == s.id
				local txt = if equipped then Localization.T(Lang, "btn_equipped") elseif unlocked then Localization.T(Lang, "btn_equip") else `{s.costCoins} C`
				local col = if equipped then THEME.ok elseif unlocked then THEME.accent else THEME.gold
				local b = makeButton(row, txt, UDim2.fromScale(0.22, 0.70), UDim2.fromScale(0.76, 0.15), col, THEME.bg, nil)
				b.Activated:Connect(function()
					AudioFX.Play(if unlocked then "UiClick" else "Purchase")
					Remotes.Get("ShopAction"):FireServer(if unlocked then "EquipSkin" else "UnlockSkin", s.id)
				end)
			end
		elseif ActiveTab == "Wraps" then
			for _, w in SkinsWrapsConfig.Wraps do
				local tierRgb = SkinsWrapsConfig.TierColors[w.tier]
				local row = makeRow(44, Color3.fromRGB(tierRgb[1], tierRgb[2], tierRgb[3]))
				local reqNote = if w.masteryElims > 0
					then ` ({w.masteryElims} Elims)`
					elseif w.streakUnlock > 0 then ` ({w.streakUnlock} Streak)`
					elseif w.rankedUnlock ~= nil then ` (Rank {w.rankedUnlock})`
					else ""
				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.fromScale(0.70, 1)
				lbl.Position = UDim2.fromScale(0.02, 0)
				lbl.BackgroundTransparency = 1
				lbl.Text = `[{w.tier}] {Localization.T(Lang, w.nameKey)} · {w.materialName}{reqNote}`
				lbl.TextColor3 = Color3.fromRGB(w.accentRgb[1], w.accentRgb[2], w.accentRgb[3])
				lbl.Font = Enum.Font.GothamBold
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				addTextBounds(lbl, 9, 13)
				lbl.Parent = row

				local unlocked = prof.unlockedWraps[w.id] == true
				local equipped = prof.equippedWrap == w.id
				local txt = if equipped
					then Localization.T(Lang, "btn_equipped")
					elseif unlocked then Localization.T(Lang, "btn_equip")
					elseif w.masteryElims > 0 then `{w.masteryElims} Elims`
					else `{w.costCoins} C`
				local col = if equipped then THEME.ok elseif unlocked then THEME.accent elseif w.masteryElims > 0 then THEME.elevated else THEME.gold
				local fg = if not unlocked and w.masteryElims > 0 then THEME.muted else THEME.bg
				local b = makeButton(row, txt, UDim2.fromScale(0.22, 0.70), UDim2.fromScale(0.76, 0.15), col, fg, nil)
				b.Activated:Connect(function()
					if unlocked then
						AudioFX.Play("UiClick")
						Remotes.Get("ShopAction"):FireServer("EquipWrap", w.id)
					elseif w.costCoins > 0 then
						AudioFX.Play("Purchase")
						Remotes.Get("ShopAction"):FireServer("UnlockWrap", w.id)
					end
				end)
			end
		elseif ActiveTab == "Charms" then
			-- 12 3D Charms
			for _, c in SkinsWrapsConfig.Charms do
				local row = makeRow(44, Color3.fromRGB(c.colorRgb[1], c.colorRgb[2], c.colorRgb[3]))
				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.fromScale(0.70, 1)
				lbl.Position = UDim2.fromScale(0.02, 0)
				lbl.BackgroundTransparency = 1
				lbl.Text = `[{c.tier}] {Localization.T(Lang, c.nameKey)} · {c.shape}`
				lbl.TextColor3 = THEME.fg
				lbl.Font = Enum.Font.GothamBold
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				addTextBounds(lbl, 10, 14)
				lbl.Parent = row

				local unlocked = prof.unlockedCharms[c.id] == true
				local equipped = prof.equippedCharm == c.id
				local txt = if equipped then Localization.T(Lang, "btn_equipped") elseif unlocked then Localization.T(Lang, "btn_equip") else `{c.costCoins} C`
				local b = makeButton(row, txt, UDim2.fromScale(0.22, 0.70), UDim2.fromScale(0.76, 0.15), if equipped then THEME.ok elseif unlocked then THEME.accent else THEME.gold, THEME.bg, nil)
				b.Activated:Connect(function()
					AudioFX.Play(if unlocked then "UiClick" else "Purchase")
					Remotes.Get("ShopAction"):FireServer(if unlocked then "EquipCharm" else "UnlockCharm", c.id)
				end)
			end
			-- 8 Victory Emotes
			local eh = makeRow(32, THEME.gold)
			local ehLbl = Instance.new("TextLabel")
			ehLbl.Size = UDim2.fromScale(0.96, 1)
			ehLbl.Position = UDim2.fromScale(0.02, 0)
			ehLbl.BackgroundTransparency = 1
			ehLbl.Text = Localization.T(Lang, "emotes_header")
			ehLbl.TextColor3 = THEME.gold
			ehLbl.Font = Enum.Font.GothamBold
			addTextBounds(ehLbl, 10, 13)
			ehLbl.Parent = eh

			for _, e in SkinsWrapsConfig.Emotes do
				local row = makeRow(44, nil)
				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.fromScale(0.70, 1)
				lbl.Position = UDim2.fromScale(0.02, 0)
				lbl.BackgroundTransparency = 1
				lbl.Text = `[{e.tier}] {Localization.T(Lang, e.nameKey)}`
				lbl.TextColor3 = THEME.fg
				lbl.Font = Enum.Font.GothamBold
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				addTextBounds(lbl, 10, 14)
				lbl.Parent = row

				local unlocked = prof.unlockedEmotes[e.id] == true
				local equipped = prof.equippedEmote == e.id
				local txt = if equipped then Localization.T(Lang, "btn_equipped") elseif unlocked then Localization.T(Lang, "btn_equip") else `{e.costCoins} C`
				local b = makeButton(row, txt, UDim2.fromScale(0.22, 0.70), UDim2.fromScale(0.76, 0.15), if equipped then THEME.ok elseif unlocked then THEME.accent else THEME.gold, THEME.bg, nil)
				b.Activated:Connect(function()
					AudioFX.Play(if unlocked then "UiClick" else "Purchase")
					Remotes.Get("ShopAction"):FireServer(if unlocked then "EquipEmote" else "UnlockEmote", e.id)
				end)
			end
		elseif ActiveTab == "Shop" then
			local banner = makeRow(34, THEME.accent)
			local bLbl = Instance.new("TextLabel")
			bLbl.Size = UDim2.fromScale(0.96, 1)
			bLbl.Position = UDim2.fromScale(0.02, 0)
			bLbl.BackgroundTransparency = 1
			bLbl.Text = Localization.T(Lang, "daily_shop_banner")
			bLbl.TextColor3 = THEME.accent
			bLbl.Font = Enum.Font.GothamBold
			addTextBounds(bLbl, 10, 13)
			bLbl.Parent = banner

			for _, offer in SkinsWrapsConfig.GetDailyShopOffers(os.time()) do
				local row = makeRow(48, THEME.gold)
				local owned = (offer.kind == "Skin" and prof.unlockedSkins[offer.itemId])
					or (offer.kind == "Wrap" and prof.unlockedWraps[offer.itemId])
					or (offer.kind == "Charm" and prof.unlockedCharms[offer.itemId])
					or (offer.kind == "Finisher" and prof.unlockedFinishers[offer.itemId])
					or (offer.kind == "Emote" and prof.unlockedEmotes[offer.itemId])
				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.fromScale(0.70, 1)
				lbl.Position = UDim2.fromScale(0.02, 0)
				lbl.BackgroundTransparency = 1
				lbl.Text = `[-{offer.discountPct}%] {offer.kind} · {Localization.T(Lang, offer.nameKey)}`
				lbl.TextColor3 = THEME.fg
				lbl.Font = Enum.Font.GothamBold
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				addTextBounds(lbl, 10, 14)
				lbl.Parent = row

				local b = makeButton(row, if owned then Localization.T(Lang, "btn_claimed") else `{offer.saleCoins} C`, UDim2.fromScale(0.22, 0.70), UDim2.fromScale(0.76, 0.15), if owned then THEME.ok else THEME.gold, THEME.bg, nil)
				b.Activated:Connect(function()
					if not owned then
						AudioFX.Play("Purchase")
						Remotes.Get("ShopAction"):FireServer("BuyDailyOffer", offer.offerId)
					end
				end)
			end

			local fh = makeRow(32, THEME.border)
			local fhLbl = Instance.new("TextLabel")
			fhLbl.Size = UDim2.fromScale(0.96, 1)
			fhLbl.Position = UDim2.fromScale(0.02, 0)
			fhLbl.BackgroundTransparency = 1
			fhLbl.Text = Localization.T(Lang, "finishers_header")
			fhLbl.TextColor3 = THEME.gold
			fhLbl.Font = Enum.Font.GothamBold
			addTextBounds(fhLbl, 10, 13)
			fhLbl.Parent = fh

			for _, fin in SkinsWrapsConfig.Finishers do
				local row = makeRow(44, nil)
				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.fromScale(0.70, 1)
				lbl.Position = UDim2.fromScale(0.02, 0)
				lbl.BackgroundTransparency = 1
				lbl.Text = `[{fin.tier}] {Localization.T(Lang, fin.nameKey)}`
				lbl.TextColor3 = Color3.fromRGB(fin.accentRgb[1], fin.accentRgb[2], fin.accentRgb[3])
				lbl.Font = Enum.Font.GothamBold
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				addTextBounds(lbl, 10, 14)
				lbl.Parent = row

				local unlocked = prof.unlockedFinishers[fin.id] == true
				local equipped = prof.equippedFinisher == fin.id
				local txt = if equipped then Localization.T(Lang, "btn_equipped") elseif unlocked then Localization.T(Lang, "btn_equip") else `{fin.costCoins} C`
				local b = makeButton(row, txt, UDim2.fromScale(0.22, 0.70), UDim2.fromScale(0.76, 0.15), if equipped then THEME.ok elseif unlocked then THEME.accent else THEME.gold, THEME.bg, nil)
				b.Activated:Connect(function()
					AudioFX.Play(if unlocked then "UiClick" else "Purchase")
					Remotes.Get("ShopAction"):FireServer(if unlocked then "EquipFinisher" else "UnlockFinisher", fin.id)
				end)
			end
		elseif ActiveTab == "Pass" then
			-- 7-Day Login Bonus Strip
			local lh = makeRow(32, THEME.ok)
			local lhLbl = Instance.new("TextLabel")
			lhLbl.Size = UDim2.fromScale(0.96, 1)
			lhLbl.Position = UDim2.fromScale(0.02, 0)
			lhLbl.BackgroundTransparency = 1
			lhLbl.Text = `{Localization.T(Lang, "login7_header")} · Day {prof.loginStreak}/7`
			lhLbl.TextColor3 = THEME.ok
			lhLbl.Font = Enum.Font.GothamBold
			addTextBounds(lhLbl, 10, 13)
			lhLbl.Parent = lh

			for _, dl in SkinsWrapsConfig.DailyLogin7 do
				local row = makeRow(42, nil)
				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.fromScale(0.70, 1)
				lbl.Position = UDim2.fromScale(0.02, 0)
				lbl.BackgroundTransparency = 1
				lbl.Text = `Day {dl.day}: {dl.label}`
				lbl.TextColor3 = THEME.fg
				lbl.Font = Enum.Font.GothamBold
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				addTextBounds(lbl, 10, 13)
				lbl.Parent = row

				local claimed = prof.claimedLoginDays[tostring(dl.day)] == true
				local canClaim = (not claimed) and dl.day <= prof.loginStreak
				local b = makeButton(row, if claimed then Localization.T(Lang, "btn_claimed") elseif canClaim then Localization.T(Lang, "btn_claim") else `Day {dl.day}`, UDim2.fromScale(0.22, 0.70), UDim2.fromScale(0.76, 0.15), if canClaim then THEME.ok else THEME.elevated, if canClaim then THEME.bg else THEME.muted, nil)
				b.Activated:Connect(function()
					if canClaim then
						AudioFX.Play("Purchase")
						Remotes.Get("LoginClaim"):FireServer(dl.day)
					end
				end)
			end

			-- 30-Tier Deterministic Season Pass
			for _, sp in SkinsWrapsConfig.SeasonPass do
				local row = makeRow(44, if prof.seasonXp >= sp.xpRequired then THEME.accent else THEME.border)
				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.fromScale(0.70, 1)
				lbl.Position = UDim2.fromScale(0.02, 0)
				lbl.BackgroundTransparency = 1
				lbl.Text = `Tier {sp.tier} ({sp.xpRequired} XP) · {sp.label}`
				lbl.TextColor3 = THEME.fg
				lbl.Font = Enum.Font.GothamBold
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				addTextBounds(lbl, 10, 13)
				lbl.Parent = row

				local claimed = prof.claimedPassTiers[tostring(sp.tier)] == true
				local canClaim = (not claimed) and prof.seasonXp >= sp.xpRequired
				local b = makeButton(row, if claimed then Localization.T(Lang, "btn_claimed") elseif canClaim then Localization.T(Lang, "btn_claim") else `{prof.seasonXp}/{sp.xpRequired}`, UDim2.fromScale(0.22, 0.70), UDim2.fromScale(0.76, 0.15), if canClaim then THEME.ok else THEME.elevated, if canClaim then THEME.bg else THEME.muted, nil)
				b.Activated:Connect(function()
					if canClaim then
						AudioFX.Play("Purchase")
						Remotes.Get("PassClaim"):FireServer(sp.tier)
					end
				end)
			end
		elseif ActiveTab == "Events" then
			local activeLtm = EventsTasksConfig.GetActiveLtm(os.time())
			local is2x = EventsTasksConfig.IsDoubleKeysActive(os.time())
			local evRow = makeRow(48, THEME.ok)
			local evLbl = Instance.new("TextLabel")
			evLbl.Size = UDim2.fromScale(0.96, 1)
			evLbl.Position = UDim2.fromScale(0.02, 0)
			evLbl.BackgroundTransparency = 1
			evLbl.Text = `LTM: {Localization.T(Lang, activeLtm.nameKey)} ({Localization.T(Lang, activeLtm.descKey)}){if is2x then " · 2X KEYS!" else ""}`
			evLbl.TextColor3 = THEME.ok
			evLbl.Font = Enum.Font.GothamBold
			evLbl.TextXAlignment = Enum.TextXAlignment.Left
			addTextBounds(evLbl, 10, 13)
			evLbl.Parent = evRow

			for _, taskDef in EventsTasksConfig.AllTasks do
				local st = prof.tasks[taskDef.id] or { progress = 0, claimed = false }
				local row = makeRow(44, nil)
				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.fromScale(0.70, 1)
				lbl.Position = UDim2.fromScale(0.02, 0)
				lbl.BackgroundTransparency = 1
				lbl.Text = `{Localization.T(Lang, taskDef.nameKey)} ({st.progress}/{taskDef.goal}) · +{taskDef.rewardKeys}K +{taskDef.rewardCoins}C`
				lbl.TextColor3 = THEME.fg
				lbl.Font = Enum.Font.GothamMedium
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				addTextBounds(lbl, 9, 13)
				lbl.Parent = row

				local canClaim = (not st.claimed) and st.progress >= taskDef.goal
				local b = makeButton(row, if st.claimed then Localization.T(Lang, "btn_claimed") elseif canClaim then Localization.T(Lang, "btn_claim") else `{st.progress}/{taskDef.goal}`, UDim2.fromScale(0.22, 0.70), UDim2.fromScale(0.76, 0.15), if canClaim then THEME.ok else THEME.elevated, if canClaim then THEME.bg else THEME.muted, nil)
				b.Activated:Connect(function()
					if canClaim then
						AudioFX.Play("Purchase")
						Remotes.Get("ContractClaim"):FireServer(taskDef.id)
					end
				end)
			end
		elseif ActiveTab == "Career" then
			local tier = RankedConfig.GetTierForElo(prof.rankedElo)
			local tCol = Color3.fromRGB(tier.colorRgb[1], tier.colorRgb[2], tier.colorRgb[3])
			local cards: { { label: string, val: string, col: Color3 } } = {
				{ label = Localization.T(Lang, "career_elo"), val = `{Localization.T(Lang, tier.nameKey)} · {prof.rankedElo} ELO (Peak {prof.rankedPeakElo})`, col = tCol },
				{ label = Localization.T(Lang, "career_record"), val = `Duel {prof.wins}W / {prof.losses}L · Ranked {prof.rankedWins}W / {prof.rankedLosses}L`, col = THEME.accent },
				{ label = Localization.T(Lang, "career_kd"), val = `{prof.careerStats.kills} Tags · {prof.careerStats.headshots} HS · {prof.careerStats.deaths} D`, col = THEME.ok },
				{ label = Localization.T(Lang, "career_streak"), val = `Streak {prof.winStreak} · Best {prof.bestStreak} · Season Tier {prof.seasonTier}/30`, col = THEME.gold },
			}
			for _, card in cards do
				local row = makeRow(54, card.col)
				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.fromScale(0.96, 1)
				lbl.Position = UDim2.fromScale(0.02, 0)
				lbl.BackgroundTransparency = 1
				lbl.Text = `{card.label}:  {card.val}`
				lbl.TextColor3 = card.col
				lbl.Font = Enum.Font.GothamBlack
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				addTextBounds(lbl, 11, 16)
				lbl.Parent = row
			end
		end
	end

	for _, td in tabDefs do
		local tb = makeButton(tabBar, Localization.T(Lang, td.key), UDim2.fromScale(0.118, 1), UDim2.new(), THEME.surface, THEME.fg, THEME.border)
		tb.Activated:Connect(function()
			AudioFX.Play("UiClick")
			ActiveTab = td.id
			rebuildShop()
		end)
		tabButtons[td.id] = tb
	end

	-- 8. Settings & Pro Crosshair Editor Modal (Key M)
	local setModal = Instance.new("Frame")
	setModal.Name = "SettingsModal"
	setModal.AnchorPoint = Vector2.new(0.5, 0.5)
	setModal.Size = UDim2.fromScale(0.46, 0.72)
	setModal.Position = UDim2.fromScale(0.5, 0.5)
	setModal.BackgroundColor3 = THEME.bg
	setModal.BorderSizePixel = 0
	setModal.Visible = false
	addAspect(setModal, 0.96)
	addSizeBounds(setModal, 320, 360, 520, 540)
	addCornerAndStroke(setModal, 12, THEME.border)
	setModal.Parent = gui

	local setTitle = Instance.new("TextLabel")
	setTitle.Size = UDim2.fromScale(0.80, 0.085)
	setTitle.Position = UDim2.fromScale(0.04, 0.018)
	setTitle.BackgroundTransparency = 1
	setTitle.Text = Localization.T(Lang, "settings_title")
	setTitle.TextColor3 = THEME.fg
	setTitle.Font = Enum.Font.GothamBlack
	setTitle.TextXAlignment = Enum.TextXAlignment.Left
	addTextBounds(setTitle, 13, 18)
	setTitle.Parent = setModal

	local setClose = makeButton(setModal, "X", UDim2.fromScale(0.10, 0.072), UDim2.fromScale(0.86, 0.022), THEME.surface, THEME.fg, THEME.border)
	setClose.Activated:Connect(function()
		AudioFX.Play("UiClick")
		setModal.Visible = false
	end)

	local setList = Instance.new("Frame")
	setList.Size = UDim2.fromScale(0.92, 0.85)
	setList.Position = UDim2.fromScale(0.04, 0.12)
	setList.BackgroundTransparency = 1
	setList.Parent = setModal
	local setLayout = Instance.new("UIListLayout")
	setLayout.Padding = UDim.new(0.016, 0)
	setLayout.Parent = setList

	local fovBtn = makeButton(setList, "FOV: 95", UDim2.fromScale(1, 0.095), UDim2.new(), THEME.surface, THEME.fg, THEME.border)
	local lowGfxBtn = makeButton(setList, "Low GFX: Off", UDim2.fromScale(1, 0.095), UDim2.new(), THEME.surface, THEME.ok, THEME.border)
	local queueBtn = makeButton(setList, "Pool: Crossplay", UDim2.fromScale(1, 0.095), UDim2.new(), THEME.surface, THEME.accent, THEME.border)
	local chBtn = makeButton(setList, "Crosshair: Cyan", UDim2.fromScale(1, 0.095), UDim2.new(), THEME.surface, THEME.gold, THEME.border)
	local chStyleBtn = makeButton(setList, "Style: Hybrid", UDim2.fromScale(1, 0.095), UDim2.new(), THEME.surface, THEME.accent, THEME.border)
	local chSizeBtn = makeButton(setList, "Size: 8 · Gap: 5", UDim2.fromScale(1, 0.095), UDim2.new(), THEME.surface, THEME.fg, THEME.border)
	local sprintBtn = makeButton(setList, "Auto Sprint: On", UDim2.fromScale(1, 0.095), UDim2.new(), THEME.surface, THEME.fg, THEME.border)
	local langBtn = makeButton(setList, "Language: VI", UDim2.fromScale(1, 0.095), UDim2.new(), THEME.surface, THEME.gold, THEME.border)

	-- Crosshair Pro Code Import / Export Row
	local codeRow = Instance.new("Frame")
	codeRow.Size = UDim2.fromScale(1, 0.105)
	codeRow.BackgroundTransparency = 1
	codeRow.Parent = setList

	local codeBox = Instance.new("TextBox")
	codeBox.Size = UDim2.fromScale(0.68, 1)
	codeBox.BackgroundColor3 = THEME.elevated
	codeBox.Text = "RV1-Hybrid-Cyan-8-5-2-1"
	codeBox.PlaceholderText = "RV1-Hybrid-Cyan-8-5-2-1"
	codeBox.TextColor3 = THEME.accent
	codeBox.Font = Enum.Font.Code
	codeBox.TextSize = 13
	codeBox.ClearTextOnFocus = false
	codeBox.BorderSizePixel = 0
	addCornerAndStroke(codeBox, 8, THEME.border)
	codeBox.Parent = codeRow

	local importBtn = makeButton(codeRow, Localization.T(Lang, "btn_import_code"), UDim2.fromScale(0.30, 1), UDim2.fromScale(0.70, 0), THEME.accent, THEME.bg, nil)
	importBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		Remotes.Get("CrosshairImport"):FireServer(codeBox.Text)
	end)

	fovBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		local cur = if Profile ~= nil then Profile.settings.fov else 95
		Remotes.Get("SettingsUpdate"):FireServer("fov", if cur >= 120 then 80 else cur + 5)
	end)
	lowGfxBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		local cur = if Profile ~= nil then Profile.settings.lowGfx else false
		MovementController.ApplyLowGfx(not cur)
		Remotes.Get("SettingsUpdate"):FireServer("lowGfx", not cur)
	end)
	queueBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		local cur = if Profile ~= nil then Profile.settings.deviceQueueMode else "Crossplay"
		local nxt = if cur == "Crossplay" then "PC" elseif cur == "PC" then "Mobile" else "Crossplay"
		Remotes.Get("SettingsUpdate"):FireServer("deviceQueueMode", nxt)
	end)
	chBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		local cur = if Profile ~= nil then Profile.settings.crosshairColor else "Cyan"
		local nxt = if cur == "Cyan" then "Green" elseif cur == "Green" then "Gold" elseif cur == "Gold" then "White" elseif cur == "White" then "Coral" else "Cyan"
		Remotes.Get("SettingsUpdate"):FireServer("crosshairColor", nxt)
	end)
	chStyleBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		local cur = if Profile ~= nil then Profile.settings.crosshairStyle else "Hybrid"
		local nxt = if cur == "Hybrid" then "Cross" elseif cur == "Cross" then "Dot" else "Hybrid"
		Remotes.Get("SettingsUpdate"):FireServer("crosshairStyle", nxt)
	end)
	chSizeBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		local cur = if Profile ~= nil then Profile.settings.crosshairSize else 8
		Remotes.Get("SettingsUpdate"):FireServer("crosshairSize", if cur >= 16 then 4 else cur + 2)
	end)
	sprintBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		local cur = if Profile ~= nil then Profile.settings.autoSprint else true
		Remotes.Get("SettingsUpdate"):FireServer("autoSprint", not cur)
	end)
	langBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		Remotes.Get("SettingsUpdate"):FireServer("language", if Lang == "vi" then "en" else "vi")
	end)

	-- 9. Dynamic 5-Map Vote Overlay (populated from server-sent 18-map candidate slice)
	local voteModal = Instance.new("Frame")
	voteModal.Name = "MapVoteModal"
	voteModal.AnchorPoint = Vector2.new(0.5, 0)
	voteModal.Size = UDim2.fromScale(0.68, 0.24)
	voteModal.Position = UDim2.fromScale(0.5, 0.12)
	voteModal.BackgroundColor3 = THEME.bg
	voteModal.BorderSizePixel = 0
	voteModal.Visible = false
	addAspect(voteModal, 4.2)
	addSizeBounds(voteModal, 340, 120, 820, 190)
	addCornerAndStroke(voteModal, 12, THEME.accent)
	voteModal.Parent = gui

	local voteHeader = Instance.new("TextLabel")
	voteHeader.Size = UDim2.fromScale(1, 0.24)
	voteHeader.BackgroundTransparency = 1
	voteHeader.Text = Localization.T(Lang, "phase_map_vote")
	voteHeader.TextColor3 = THEME.fg
	voteHeader.Font = Enum.Font.GothamBlack
	addTextBounds(voteHeader, 12, 16)
	voteHeader.Parent = voteModal

	local voteRow = Instance.new("Frame")
	voteRow.Size = UDim2.fromScale(0.96, 0.68)
	voteRow.Position = UDim2.fromScale(0.02, 0.26)
	voteRow.BackgroundTransparency = 1
	voteRow.Parent = voteModal
	local voteLayout = Instance.new("UIListLayout")
	voteLayout.FillDirection = Enum.FillDirection.Horizontal
	voteLayout.Padding = UDim.new(0.012, 0)
	voteLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	voteLayout.Parent = voteRow

	local function rebuildMapVote(candidates: { MapRegistry.MapDef })
		for _, ch in voteRow:GetChildren() do
			if ch:IsA("TextButton") then
				ch:Destroy()
			end
		end
		local list: { MapRegistry.MapDef } = if #candidates > 0
			then candidates
			else { MapRegistry.Maps[1], MapRegistry.Maps[2], MapRegistry.Maps[3], MapRegistry.Maps[4], MapRegistry.Maps[5] }
		local buttons: { { btn: TextButton, id: string } } = {}
		local widthScale = math.min(0.22, (0.94 / math.max(1, #list)))
		for _, m in list do
			local mb = makeButton(voteRow, `{Localization.T(Lang, m.nameKey)}\n[{m.style}]`, UDim2.fromScale(widthScale, 1), UDim2.new(), THEME.surface, THEME.fg, THEME.border)
			mb.TextWrapped = true
			mb.Activated:Connect(function()
				AudioFX.Play("UiClick")
				Remotes.Get("VoteMap"):FireServer(m.id)
				for _, it in buttons do
					it.btn.BackgroundColor3 = if it.id == m.id then THEME.accent else THEME.surface
					it.btn.TextColor3 = if it.id == m.id then THEME.bg else THEME.fg
				end
			end)
			table.insert(buttons, { btn = mb, id = m.id })
		end
	end

	-- 10. Ranked Ban Overlay (Ban 1 Map + 2 Weapons)
	local banModal = Instance.new("Frame")
	banModal.Name = "RankedBanModal"
	banModal.AnchorPoint = Vector2.new(0.5, 0.5)
	banModal.Size = UDim2.fromScale(0.68, 0.56)
	banModal.Position = UDim2.fromScale(0.5, 0.5)
	banModal.BackgroundColor3 = THEME.bg
	banModal.BorderSizePixel = 0
	banModal.Visible = false
	addAspect(banModal, 1.8)
	addSizeBounds(banModal, 340, 240, 780, 440)
	addCornerAndStroke(banModal, 12, THEME.coral)
	banModal.Parent = gui

	local banTitle = Instance.new("TextLabel")
	banTitle.Size = UDim2.fromScale(1, 0.14)
	banTitle.BackgroundTransparency = 1
	banTitle.Text = Localization.T(Lang, "ranked_ban_title")
	banTitle.TextColor3 = THEME.coral
	banTitle.Font = Enum.Font.GothamBlack
	addTextBounds(banTitle, 12, 17)
	banTitle.Parent = banModal

	local banScroll = Instance.new("ScrollingFrame")
	banScroll.Size = UDim2.fromScale(0.94, 0.80)
	banScroll.Position = UDim2.fromScale(0.03, 0.16)
	banScroll.BackgroundTransparency = 1
	banScroll.BorderSizePixel = 0
	banScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	banScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	banScroll.ScrollBarThickness = 5
	banScroll.Parent = banModal
	local banLayout = Instance.new("UIGridLayout")
	banLayout.CellSize = UDim2.fromOffset(156, 40)
	banLayout.CellPadding = UDim2.fromOffset(8, 8)
	banLayout.Parent = banScroll

	local function rebuildRankedBans(mapCandidates: { MapRegistry.MapDef }?)
		for _, ch in banScroll:GetChildren() do
			if ch:IsA("TextButton") then
				ch:Destroy()
			end
		end
		local maps: { MapRegistry.MapDef } = if mapCandidates ~= nil and #mapCandidates > 0
			then mapCandidates
			else { MapRegistry.Maps[1], MapRegistry.Maps[2], MapRegistry.Maps[3], MapRegistry.Maps[4], MapRegistry.Maps[5], MapRegistry.Maps[6] }
		for _, m in maps do
			local b = makeButton(banScroll, `MAP: {Localization.T(Lang, m.nameKey)}`, UDim2.fromOffset(156, 40), UDim2.new(), THEME.surface, THEME.accent, THEME.accent)
			b.Activated:Connect(function()
				AudioFX.Play("UiClick")
				Remotes.Get("RankedBan"):FireServer("Map", m.id)
				b.BackgroundColor3 = THEME.coral
				b.TextColor3 = THEME.bg
			end)
		end
		local banWepPool = { "rail_x50", "breach_12", "nova_rpg", "titan_gatling", "vortex_scythe", "aegis_shield", "grapple_hook", "cryo_ray", "ion_beam", "prism_cannon" }
		for _, wid in banWepPool do
			local wd = WeaponConfig.Get(wid)
			if wd ~= nil then
				local b = makeButton(banScroll, `BAN: {Localization.T(Lang, wd.nameKey)}`, UDim2.fromOffset(156, 40), UDim2.new(), THEME.surface, THEME.gold, THEME.border)
				b.Activated:Connect(function()
					AudioFX.Play("UiClick")
					Remotes.Get("RankedBan"):FireServer("Weapon", wid)
					b.BackgroundColor3 = THEME.coral
					b.TextColor3 = THEME.bg
				end)
			end
		end
	end

	-- 11. Mobile Touch Controls
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		local touchWrap = Instance.new("Frame")
		touchWrap.Name = "TouchControls"
		touchWrap.AnchorPoint = Vector2.new(1, 1)
		touchWrap.Size = UDim2.fromScale(0.28, 0.36)
		touchWrap.Position = UDim2.fromScale(0.98, 0.92)
		touchWrap.BackgroundTransparency = 1
		addAspect(touchWrap, 1.0)
		addSizeBounds(touchWrap, 180, 180, 260, 260)
		touchWrap.Parent = gui

		local fireTouch = makeButton(touchWrap, Localization.T(Lang, "touch_fire"), UDim2.fromScale(0.42, 0.42), UDim2.fromScale(0.56, 0.44), THEME.orange, THEME.bg, THEME.fg)
		addSizeBounds(fireTouch, 64, 64, 96, 96)
		addCornerAndStroke(fireTouch, 48, THEME.fg)
		fireTouch.MouseButton1Down:Connect(function()
			WeaponController.SetFireHeld(true)
		end)
		fireTouch.MouseButton1Up:Connect(function()
			WeaponController.SetFireHeld(false)
		end)

		local slideTouch = makeButton(touchWrap, Localization.T(Lang, "touch_slide"), UDim2.fromScale(0.32, 0.32), UDim2.fromScale(0.16, 0.62), THEME.accent, THEME.bg, nil)
		addSizeBounds(slideTouch, 52, 52, 76, 76)
		addCornerAndStroke(slideTouch, 38, nil)
		slideTouch.Activated:Connect(function()
			MovementController.TrySlide()
		end)

		local adsTouch = makeButton(touchWrap, Localization.T(Lang, "touch_ads"), UDim2.fromScale(0.30, 0.30), UDim2.fromScale(0.18, 0.24), THEME.surface, THEME.fg, THEME.border)
		addSizeBounds(adsTouch, 48, 48, 72, 72)
		addCornerAndStroke(adsTouch, 36, THEME.border)
		adsTouch.Activated:Connect(function()
			WeaponController.ToggleAds()
		end)

		local relTouch = makeButton(touchWrap, Localization.T(Lang, "touch_reload"), UDim2.fromScale(0.28, 0.28), UDim2.fromScale(0.62, 0.08), THEME.surface, THEME.fg, THEME.border)
		addSizeBounds(relTouch, 48, 48, 66, 66)
		addCornerAndStroke(relTouch, 33, THEME.border)
		relTouch.Activated:Connect(function()
			WeaponController.Reload()
		end)

		local skillTouch = makeButton(touchWrap, Localization.T(Lang, "touch_ability"), UDim2.fromScale(0.28, 0.28), UDim2.fromScale(0.24, -0.08), THEME.ok, THEME.bg, nil)
		addSizeBounds(skillTouch, 48, 48, 66, 66)
		addCornerAndStroke(skillTouch, 33, nil)
		skillTouch.Activated:Connect(function()
			WeaponController.UseAbility()
		end)
	end

	local function refreshHud()
		local active = WeaponController.GetActiveSlot()
		local loadout = WeaponController.GetEffectiveLoadout()
		for i = 1, #slotOrder do
			local slot: WeaponConfig.WeaponSlot = slotOrder[i]
			local wid = if slot == "Primary"
				then loadout.Primary
				elseif slot == "Secondary" then loadout.Secondary
				elseif slot == "Melee" then loadout.Melee
				else loadout.Utility
			local wdef = WeaponConfig.Get(wid)
			local btn = slotButtons[slot]
			local title = if wdef ~= nil then Localization.T(Lang, wdef.nameKey) else slot
			btn.Text = `{i} · {title}`
			btn.BackgroundColor3 = if slot == active then THEME.accent else THEME.bg
			btn.TextColor3 = if slot == active then THEME.bg else THEME.fg
		end

		local mag, res, reloading = WeaponController.GetAmmoInfo()
		local eqDef = WeaponController.GetEquippedDef()
		if eqDef ~= nil and (eqDef.fireMode == "Beam" or eqDef.fireMode == "Stream") then
			ammoLbl.Text = Localization.T(Lang, "infinite_ammo")
		elseif eqDef ~= nil and eqDef.magSize > 0 then
			ammoLbl.Text = if reloading then "..." else `{mag} / {res}`
		else
			local cd = WeaponController.GetAbilityCooldownLeft()
			ammoLbl.Text = if cd > 0 then string.format("%.1fs", cd) else Localization.T(Lang, "ready_label")
		end

		scopeOverlay.Visible = WeaponController.IsScopedSniper()
		crosshair.Visible = not scopeOverlay.Visible
		applyCrosshairLayout()

		if Profile ~= nil then
			local prof = Profile
			Lang = prof.settings.language or "vi"
			statsLbl.Text = `K:{prof.keys} · C:{prof.coins} · ELO:{prof.rankedElo}`
			shopBtn.Text = Localization.T(Lang, "btn_armory")
			setBtn.Text = Localization.T(Lang, "btn_settings")
			shopTitle.Text = Localization.T(Lang, "shop_title")
			setTitle.Text = Localization.T(Lang, "settings_title")
			tabTitle.Text = Localization.T(Lang, "scoreboard_title")
			voteHeader.Text = Localization.T(Lang, "phase_map_vote")
			banTitle.Text = Localization.T(Lang, "ranked_ban_title")
			hintLbl.Text = Localization.T(Lang, "hint_controls")
			importBtn.Text = Localization.T(Lang, "btn_import_code")

			local onStr = Localization.T(Lang, "state_on")
			local offStr = Localization.T(Lang, "state_off")
			fovBtn.Text = `{Localization.T(Lang, "setting_fov")}: {prof.settings.fov}`
			lowGfxBtn.Text = `{Localization.T(Lang, "setting_low_gfx")}: {if prof.settings.lowGfx then onStr else offStr}`
			queueBtn.Text = `{Localization.T(Lang, "setting_queue")}: {prof.settings.deviceQueueMode}`
			chBtn.Text = `{Localization.T(Lang, "setting_crosshair")}: {prof.settings.crosshairColor}`
			chStyleBtn.Text = `{Localization.T(Lang, "setting_crosshair_style")}: {prof.settings.crosshairStyle}`
			chSizeBtn.Text = `{Localization.T(Lang, "setting_crosshair_size")}: {prof.settings.crosshairSize} · Gap {prof.settings.crosshairGap}`
			sprintBtn.Text = `{Localization.T(Lang, "setting_auto_sprint")}: {if prof.settings.autoSprint then onStr else offStr}`
			langBtn.Text = `{Localization.T(Lang, "setting_lang")}: {if Lang == "vi" then "Tiếng Việt" else "English"}`
			codeBox.Text = CrosshairCode.Encode({
				style = prof.settings.crosshairStyle,
				color = prof.settings.crosshairColor,
				size = prof.settings.crosshairSize,
				gap = prof.settings.crosshairGap,
				thickness = prof.settings.crosshairThickness,
				outline = prof.settings.crosshairOutline,
			})
		end
	end

	shopBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		shopModal.Visible = not shopModal.Visible
		setModal.Visible = false
		if shopModal.Visible then
			rebuildShop()
		end
	end)
	setBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		setModal.Visible = not setModal.Visible
		shopModal.Visible = false
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gp: boolean)
		if gp then
			return
		end
		if input.KeyCode == Enum.KeyCode.B then
			AudioFX.Play("UiClick")
			shopModal.Visible = not shopModal.Visible
			setModal.Visible = false
			if shopModal.Visible then
				rebuildShop()
			end
		elseif input.KeyCode == Enum.KeyCode.M then
			AudioFX.Play("UiClick")
			setModal.Visible = not setModal.Visible
			shopModal.Visible = false
		elseif input.KeyCode == Enum.KeyCode.Tab then
			rebuildScoreboard()
			tabModal.Visible = true
		end
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.KeyCode == Enum.KeyCode.Tab then
			tabModal.Visible = false
		end
	end)

	WeaponController.SetStateListener(refreshHud)

	Remotes.Get("ProfileSync").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local newProf = raw :: ClientProfile
		Profile = newProf
		WeaponController.SyncProfile(newProf)
		refreshHud()
		if shopModal.Visible then
			rebuildShop()
		end
	end)

	Remotes.Get("StatusEffect").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local ev = raw :: { [string]: unknown }
		local dur = if typeof(ev.duration) == "number" then ev.duration else 1.5
		if ev.kind == "Flash" then
			flashOverlay.Visible = true
			flashOverlay.BackgroundTransparency = 0.08
			AudioFX.Play("Flashbang")
			task.delay(dur, function()
				flashOverlay.Visible = false
				flashOverlay.BackgroundTransparency = 1
			end)
		elseif ev.kind == "Freeze" then
			hitLbl.Text = Localization.T(Lang, "frozen")
			hitLbl.TextColor3 = THEME.accent
			task.delay(dur, function()
				hitLbl.Text = ""
			end)
		elseif ev.kind == "Healed" then
			hitLbl.Text = Localization.T(Lang, "healed")
			hitLbl.TextColor3 = THEME.ok
			AudioFX.Play("Medkit")
			task.delay(1.0, function()
				hitLbl.Text = ""
			end)
		end
	end)

	Remotes.Get("MatchStateUpdate").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local st = raw :: MatchSnapshot
		MatchState = st
		scoreALbl.Text = tostring(st.scoreA or 0)
		scoreBLbl.Text = tostring(st.scoreB or 0)
		local pkey = if st.phase == "RankedBan" then "phase_ranked_ban" else ("phase_" .. string.lower(tostring(st.phase or "lobby")))
		phaseLbl.Text = `RISEVALS · {Localization.T(Lang, pkey)}`
		PhaseTimerEnd = if typeof(st.timeLeft) == "number" and st.timeLeft > 0 then (os.clock() + st.timeLeft) else 0

		local evDef = if st.eventId ~= nil then EventsTasksConfig.GetEvent(st.eventId) else nil
		local cdMult = if evDef ~= nil then evDef.abilityCooldownMult else 1.0
		WeaponController.SetMatchOverride(st.gunGameWeaponId, cdMult, st.overrideLoadout, st.isRanked)

		if st.matchPoint then
			subPhaseLbl.Text = Localization.T(Lang, "match_point")
			subPhaseLbl.TextColor3 = THEME.gold
			AudioFX.Play("MatchPoint")
		elseif st.gunGameTier ~= nil and st.gunGameMax ~= nil then
			subPhaseLbl.Text = `Gun Game {st.gunGameTier}/{st.gunGameMax}`
			subPhaseLbl.TextColor3 = THEME.ok
		elseif st.round ~= nil then
			subPhaseLbl.Text = `Round {st.round}`
			subPhaseLbl.TextColor3 = THEME.muted
		else
			local evLabel = if evDef ~= nil then Localization.T(Lang, evDef.nameKey) else "First to 5"
			subPhaseLbl.Text = evLabel
			subPhaseLbl.TextColor3 = THEME.muted
		end

		banModal.Visible = st.phase == "RankedBan"
		if st.phase == "RankedBan" then
			rebuildRankedBans(st.maps)
		end

		voteModal.Visible = st.phase == "MapVote"
		if st.phase == "MapVote" and st.maps ~= nil then
			rebuildMapVote(st.maps)
		end

		if st.phase == "Loadout" then
			ActiveTab = "Weapons"
			shopModal.Visible = true
			rebuildShop()
		elseif st.phase == "Combat" or st.phase == "Countdown" then
			shopModal.Visible = false
			WeaponController.ResetAmmo()
		elseif st.phase == "RoundEnd" or st.phase == "MatchEnd" then
			AudioFX.Play("RoundWin")
		end
		if tabModal.Visible then
			rebuildScoreboard()
		end
		refreshHud()
	end)

	Remotes.Get("HitFeedback").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local info = raw :: { [string]: unknown }
		local deflected = info.deflected == true
		local blocked = info.blocked == true
		local eliminated = info.eliminated == true
		local headshot = info.headshot == true
		local backstab = info.backstab == true
		local dmg = if typeof(info.damage) == "number" then info.damage else 0

		if deflected then
			hitLbl.Text = Localization.T(Lang, "deflected")
			hitLbl.TextColor3 = THEME.accent
		elseif blocked then
			hitLbl.Text = `{Localization.T(Lang, "blocked")} -{dmg}`
			hitLbl.TextColor3 = THEME.accent
		elseif backstab then
			hitLbl.Text = Localization.T(Lang, "backstab")
			hitLbl.TextColor3 = THEME.coral
		elseif eliminated then
			hitLbl.Text = Localization.T(Lang, "tagged")
			hitLbl.TextColor3 = THEME.ok
		elseif headshot then
			hitLbl.Text = `-{dmg} {Localization.T(Lang, "headshot")}`
			hitLbl.TextColor3 = THEME.gold
		else
			hitLbl.Text = `-{dmg}`
			hitLbl.TextColor3 = THEME.fg
		end

		ViewmodelController.PlayHitFeedbackSound(headshot, backstab, eliminated, deflected, blocked)
		task.delay(0.55, function()
			hitLbl.Text = ""
		end)
	end)

	Remotes.Get("EliminationEffect").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local ev = raw :: { [string]: unknown }
		local wid = if typeof(ev.weaponId) == "string" then ev.weaponId else ""
		local wdef = WeaponConfig.Get(wid)
		local wname = if wdef ~= nil then Localization.T(Lang, wdef.nameKey) else wid
		local tag = if ev.backstab == true then " [BACKSTAB]" elseif ev.headshot == true then " [HS]" else ""

		local row = Instance.new("TextLabel")
		row.Size = UDim2.new(1, 0, 0, 24)
		row.BackgroundColor3 = THEME.bg
		row.BackgroundTransparency = 0.16
		row.Text = ` {tostring(ev.attacker)} [{wname}{tag}] > {tostring(ev.victim)} `
		row.TextColor3 = if ev.backstab == true then THEME.coral elseif ev.headshot == true then THEME.gold else THEME.fg
		row.Font = Enum.Font.GothamBold
		row.BorderSizePixel = 0
		addTextBounds(row, 9, 13)
		addCornerAndStroke(row, 6, THEME.border)
		row.Parent = feedFrame

		task.delay(4.5, function()
			if row.Parent ~= nil then
				row:Destroy()
			end
		end)
	end)

	local accum = 0
	RunService.Heartbeat:Connect(function(dt: number)
		accum += dt
		if accum < 0.066 then
			return
		end
		accum = 0

		local char = LocalPlayer.Character
		local hum = if char ~= nil then char:FindFirstChildOfClass("Humanoid") else nil
		if hum ~= nil then
			local maxHp = math.max(1, hum.MaxHealth)
			local ratio = math.clamp(hum.Health / maxHp, 0, 1)
			hpFill.Size = UDim2.fromScale(ratio, 1)
			hpFill.BackgroundColor3 = if ratio > 0.45 then THEME.ok elseif ratio > 0.2 then THEME.gold else THEME.orange
			hpText.Text = `{math.ceil(hum.Health)} / {math.floor(maxHp)}`
		end

		local eqDef = WeaponController.GetEquippedDef()
		if eqDef ~= nil and eqDef.magSize == 0 and eqDef.fireMode ~= "Beam" and eqDef.fireMode ~= "Stream" then
			local cd = WeaponController.GetAbilityCooldownLeft()
			ammoLbl.Text = if cd > 0 then string.format("%.1fs", cd) else Localization.T(Lang, "ready_label")
		end

		if PhaseTimerEnd > 0 and MatchState.phase ~= "Lobby" then
			local rem = math.max(0, math.ceil(PhaseTimerEnd - os.clock()))
			if MatchState.phase == "Combat" then
				subPhaseLbl.Text = `R{MatchState.round or 1} · {rem}s`
			elseif
				MatchState.phase == "Countdown"
				or MatchState.phase == "MapVote"
				or MatchState.phase == "Loadout"
				or MatchState.phase == "RankedBan"
			then
				subPhaseLbl.Text = `{rem}s`
			end
		end
	end)

	refreshHud()
end

return HUDController
