--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioFX = require(Shared:WaitForChild("AudioFX"))
local BallisticsConfig = require(Shared:WaitForChild("BallisticsConfig"))
local CompetitiveConfig = require(Shared:WaitForChild("CompetitiveConfig"))
local CrosshairCode = require(Shared:WaitForChild("CrosshairCode"))
local EventsTasksConfig = require(Shared:WaitForChild("EventsTasksConfig"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Localization = require(Shared:WaitForChild("Localization"))
local MapRegistry = require(Shared:WaitForChild("MapRegistry"))
local MonetizationConfig = require(Shared:WaitForChild("MonetizationConfig"))
local RankedConfig = require(Shared:WaitForChild("RankedConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SeasonalThemesConfig = require(Shared:WaitForChild("SeasonalThemesConfig"))
local SkinsWrapsConfig = require(Shared:WaitForChild("SkinsWrapsConfig"))
local WeaponConfig = require(Shared:WaitForChild("WeaponConfig"))

local KeybindController = require(script.Parent.KeybindController)
local MovementController = require(script.Parent.MovementController)
local ReplayController = require(script.Parent.ReplayController)
local SpectateController = require(script.Parent.SpectateController)
local ViewmodelController = require(script.Parent.ViewmodelController)
local WeaponController = require(script.Parent.WeaponController)

type ModalTab = "Weapons" | "Skins" | "Wraps" | "Charms" | "Shop" | "Pass" | "Events" | "Career" | "Robux"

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
	claimedPremiumPassTiers: { [string]: boolean }?,
	hasVip: boolean?,
	hasSeasonPassPremium: boolean?,
	streakShields: number?,
	pendingGiftCredits: { vip_pass: number, season_pass_premium: number }?,
	presets: { WeaponConfig.Loadout }?,
	aimTrainerPB: { Gridshot: number, Tracking: number, Headshot: number }?,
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
local InTrainingZone = false
local IsPrivateHost = false
local PrivateRules: MonetizationConfig.PrivateServerRules = table.clone(MonetizationConfig.DefaultPrivateServerRules)
local ServerBoostEndsAt = 0
local SelectedGiftTargetUserId: number? = nil
local DamageIndicatorEndsAt = 0
local LastAttackerPos: Vector3? = nil
local NoticeToken = 0
local BreakdownToken = 0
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
	(lbl :: TextLabel).TextScaled = true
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

	-- Procedural 4-edge Red DamageVignette (spikes on DamageTaken & pulses when HP < 45; Flashbang owned solely by VFXController!)
	local function createEdgeVignette(parent: Instance, name: string, color: Color3): (Frame, { Frame })
		local container = Instance.new("Frame")
		container.Name = name
		container.Size = UDim2.fromScale(1, 1)
		container.BackgroundTransparency = 1
		container.Visible = false
		container.ZIndex = 40
		container.Parent = parent

		local edges: { Frame } = {}
		local defs = {
			{ name = "Top", size = UDim2.fromScale(1, 0.22), pos = UDim2.fromScale(0, 0), rot = 90 },
			{ name = "Bottom", size = UDim2.fromScale(1, 0.22), pos = UDim2.fromScale(0, 0.78), rot = -90 },
			{ name = "Left", size = UDim2.fromScale(0.16, 1), pos = UDim2.fromScale(0, 0), rot = 0 },
			{ name = "Right", size = UDim2.fromScale(0.16, 1), pos = UDim2.fromScale(0.84, 0), rot = 180 },
		}
		for _, d in defs do
			local f = Instance.new("Frame")
			f.Name = d.name
			f.Size = d.size
			f.Position = d.pos
			f.BackgroundColor3 = color
			f.BorderSizePixel = 0
			f.BackgroundTransparency = 1
			local grad = Instance.new("UIGradient")
			grad.Rotation = d.rot
			grad.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.15),
				NumberSequenceKeypoint.new(0.55, 0.75),
				NumberSequenceKeypoint.new(1, 1.0),
			})
			grad.Parent = f
			f.Parent = container
			table.insert(edges, f)
		end
		return container, edges
	end

	local damageVignetteContainer, damageVignetteEdges = createEdgeVignette(gui, "DamageVignette", Color3.fromRGB(255, 59, 48))
	local DamageVignetteSpike = 0

	-- 1. Top Center Scoreboard
	local topBar = Instance.new("Frame")
	topBar.Name = "TopScoreboard"
	topBar.AnchorPoint = Vector2.new(0.5, 0)
	topBar.Size = UDim2.fromScale(0.32, 0.085)
	topBar.Position = UDim2.fromScale(0.5, 0.015)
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
		local baseGap = if Profile ~= nil then Profile.settings.crosshairGap else 5
		local gap = WeaponController.GetCrosshairBloom(baseGap)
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

	-- 4a. 4-Prong Animated X-Hitmarker rotated +-45 deg directly at center crosshair (0.5, 0.5)
	local hitmarkerWrap = Instance.new("Frame")
	hitmarkerWrap.Name = "XHitmarker"
	hitmarkerWrap.AnchorPoint = Vector2.new(0.5, 0.5)
	hitmarkerWrap.Size = UDim2.fromOffset(4, 4)
	hitmarkerWrap.Position = UDim2.fromScale(0.5, 0.5)
	hitmarkerWrap.BackgroundTransparency = 1
	hitmarkerWrap.ZIndex = 14
	hitmarkerWrap.Visible = false
	hitmarkerWrap.Parent = gui

	type ProngSpec = { dx: number, dy: number, rot: number }
	local prongSpecs: { ProngSpec } = {
		{ dx = -1, dy = -1, rot = 45 },
		{ dx = 1, dy = -1, rot = -45 },
		{ dx = -1, dy = 1, rot = -45 },
		{ dx = 1, dy = 1, rot = 45 },
	}
	local hitmarkerProngs: { Frame } = {}
	for _, ps in prongSpecs do
		local prong = Instance.new("Frame")
		prong.AnchorPoint = Vector2.new(0.5, 0.5)
		prong.Size = UDim2.fromOffset(10, 2)
		prong.Position = UDim2.fromOffset(ps.dx * 7, ps.dy * 7)
		prong.Rotation = ps.rot
		prong.BackgroundColor3 = THEME.fg
		prong.BorderSizePixel = 0
		prong.ZIndex = 14
		local pStroke = Instance.new("UIStroke")
		pStroke.Color = Color3.fromRGB(10, 14, 20)
		pStroke.Thickness = 1
		pStroke.Parent = prong
		prong.Parent = hitmarkerWrap
		table.insert(hitmarkerProngs, prong)
	end

	local HitmarkerToken = 0
	local function pulseXHitmarker(col: Color3, isHeavy: boolean)
		HitmarkerToken += 1
		local myTok = HitmarkerToken
		hitmarkerWrap.Visible = true
		local startDist = if isHeavy then 8 else 6
		local endDist = if isHeavy then 17 else 13
		local lenPx = if isHeavy then 13 else 10
		for i, prong in hitmarkerProngs do
			local ps = prongSpecs[i]
			prong.BackgroundColor3 = col
			prong.BackgroundTransparency = 0
			prong.Size = UDim2.fromOffset(lenPx, if isHeavy then 3 else 2)
			prong.Position = UDim2.fromOffset(ps.dx * startDist, ps.dy * startDist)
			TweenService:Create(prong, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.fromOffset(ps.dx * endDist, ps.dy * endDist),
				BackgroundTransparency = 1,
			}):Play()
		end
		task.delay(0.20, function()
			if HitmarkerToken == myTok then
				hitmarkerWrap.Visible = false
			end
		end)
	end

	local hitLbl = Instance.new("TextLabel")
	hitLbl.AnchorPoint = Vector2.new(0.5, 0)
	hitLbl.Size = UDim2.fromScale(0.20, 0.045)
	hitLbl.Position = UDim2.fromScale(0.5, 0.53)
	hitLbl.BackgroundTransparency = 1
	hitLbl.Text = ""
	hitLbl.TextColor3 = THEME.gold
	hitLbl.Font = Enum.Font.GothamBlack
	hitLbl.ZIndex = 14
	addTextBounds(hitLbl, 12, 20)
	hitLbl.Parent = gui

	-- 4b. Authentic Circular Blacked-Out Sniper Scope (parented masks on lens + circular bezel + mil-dot stadia + center dot)
	local scopeOverlay = Instance.new("Frame")
	scopeOverlay.Name = "SniperScopeOverlay"
	scopeOverlay.Size = UDim2.fromScale(1, 1)
	scopeOverlay.BackgroundTransparency = 1
	scopeOverlay.ClipsDescendants = true
	scopeOverlay.ZIndex = 12
	scopeOverlay.Visible = false
	scopeOverlay.Parent = gui

	local scopeLens = Instance.new("Frame")
	scopeLens.Name = "ScopeCircularLens"
	scopeLens.AnchorPoint = Vector2.new(0.5, 0.5)
	scopeLens.Size = UDim2.fromScale(0.74, 0.74)
	scopeLens.Position = UDim2.fromScale(0.5, 0.5)
	scopeLens.BackgroundTransparency = 1
	scopeLens.BorderSizePixel = 0
	scopeLens.ClipsDescendants = false
	scopeLens.ZIndex = 12
	local lensAr = Instance.new("UIAspectRatioConstraint")
	lensAr.AspectRatio = 1.0
	lensAr.DominantAxis = Enum.DominantAxis.Height
	lensAr.Parent = scopeLens
	local lensCorner = Instance.new("UICorner")
	lensCorner.CornerRadius = UDim.new(1, 0)
	lensCorner.Parent = scopeLens
	-- Giant outer black border stroke + lens-anchored outer masks eliminate clipping & edge gaps at 4:3/16:9/21:9/4K during sway
	local lensMaskStroke = Instance.new("UIStroke")
	lensMaskStroke.Color = Color3.fromRGB(0, 0, 0)
	lensMaskStroke.Thickness = 600
	lensMaskStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	lensMaskStroke.Parent = scopeLens
	scopeLens.Parent = scopeOverlay

	local scopeMaskDefs = {
		{ name = "MaskTop", anchor = Vector2.new(0.5, 1), size = UDim2.fromScale(8, 4), pos = UDim2.fromScale(0.5, 0) },
		{ name = "MaskBottom", anchor = Vector2.new(0.5, 0), size = UDim2.fromScale(8, 4), pos = UDim2.fromScale(0.5, 1) },
		{ name = "MaskLeft", anchor = Vector2.new(1, 0.5), size = UDim2.fromScale(4, 8), pos = UDim2.fromScale(0, 0.5) },
		{ name = "MaskRight", anchor = Vector2.new(0, 0.5), size = UDim2.fromScale(4, 8), pos = UDim2.fromScale(1, 0.5) },
	}
	for _, md in scopeMaskDefs do
		local mf = Instance.new("Frame")
		mf.Name = md.name
		mf.AnchorPoint = md.anchor
		mf.Size = md.size
		mf.Position = md.pos
		mf.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
		mf.BorderSizePixel = 0
		mf.ZIndex = 12
		mf.Parent = scopeLens
	end

	local scopeRim = Instance.new("Frame")
	scopeRim.Name = "ScopeLensRim"
	scopeRim.Size = UDim2.fromScale(1, 1)
	scopeRim.BackgroundTransparency = 1
	scopeRim.ZIndex = 13
	local rimCorner = Instance.new("UICorner")
	rimCorner.CornerRadius = UDim.new(1, 0)
	rimCorner.Parent = scopeRim
	local rimStroke = Instance.new("UIStroke")
	rimStroke.Color = Color3.fromRGB(28, 34, 46)
	rimStroke.Thickness = 5
	rimStroke.Parent = scopeRim
	scopeRim.Parent = scopeLens

	local scopeH = Instance.new("Frame")
	scopeH.AnchorPoint = Vector2.new(0.5, 0.5)
	scopeH.Size = UDim2.new(1, 0, 0, 1)
	scopeH.Position = UDim2.fromScale(0.5, 0.5)
	scopeH.BackgroundColor3 = Color3.fromRGB(8, 10, 14)
	scopeH.BorderSizePixel = 0
	scopeH.ZIndex = 13
	scopeH.Parent = scopeLens

	local scopeV = Instance.new("Frame")
	scopeV.AnchorPoint = Vector2.new(0.5, 0.5)
	scopeV.Size = UDim2.new(0, 1, 1, 0)
	scopeV.Position = UDim2.fromScale(0.5, 0.5)
	scopeV.BackgroundColor3 = Color3.fromRGB(8, 10, 14)
	scopeV.BorderSizePixel = 0
	scopeV.ZIndex = 13
	scopeV.Parent = scopeLens

	-- Mil-dot stadia ticks along horizontal & vertical reticles
	for _, offset in { -0.30, -0.20, -0.10, 0.10, 0.20, 0.30 } do
		local tickH = Instance.new("Frame")
		tickH.AnchorPoint = Vector2.new(0.5, 0.5)
		tickH.Size = UDim2.fromOffset(2, 10)
		tickH.Position = UDim2.fromScale(0.5 + offset, 0.5)
		tickH.BackgroundColor3 = THEME.ok
		tickH.BorderSizePixel = 0
		tickH.ZIndex = 13
		tickH.Parent = scopeLens

		local tickV = Instance.new("Frame")
		tickV.AnchorPoint = Vector2.new(0.5, 0.5)
		tickV.Size = UDim2.fromOffset(10, 2)
		tickV.Position = UDim2.fromScale(0.5, 0.5 + offset)
		tickV.BackgroundColor3 = THEME.ok
		tickV.BorderSizePixel = 0
		tickV.ZIndex = 13
		tickV.Parent = scopeLens
	end

	local scopeCenterDot = Instance.new("Frame")
	scopeCenterDot.Name = "ScopeCenterDot"
	scopeCenterDot.AnchorPoint = Vector2.new(0.5, 0.5)
	scopeCenterDot.Size = UDim2.fromOffset(5, 5)
	scopeCenterDot.Position = UDim2.fromScale(0.5, 0.5)
	scopeCenterDot.BackgroundColor3 = THEME.coral
	scopeCenterDot.BorderSizePixel = 0
	scopeCenterDot.ZIndex = 14
	local dotCorner = Instance.new("UICorner")
	dotCorner.CornerRadius = UDim.new(1, 0)
	dotCorner.Parent = scopeCenterDot
	scopeCenterDot.Parent = scopeLens

	-- 4b. Directional Damage Indicator Arc (rotates toward incoming attacker)
	local dmgRing = Instance.new("Frame")
	dmgRing.Name = "DamageIndicatorRing"
	dmgRing.AnchorPoint = Vector2.new(0.5, 0.5)
	dmgRing.Size = UDim2.fromOffset(92, 92)
	dmgRing.Position = UDim2.fromScale(0.5, 0.5)
	dmgRing.BackgroundTransparency = 1
	dmgRing.Visible = false
	dmgRing.Parent = gui

	local dmgArc = Instance.new("Frame")
	dmgArc.AnchorPoint = Vector2.new(0.5, 0)
	dmgArc.Size = UDim2.fromOffset(36, 7)
	dmgArc.Position = UDim2.new(0.5, 0, 0, 2)
	dmgArc.BackgroundColor3 = THEME.coral
	dmgArc.BorderSizePixel = 0
	addCornerAndStroke(dmgArc, 4, Color3.fromRGB(255, 196, 180))
	dmgArc.Parent = dmgRing

	-- 4c. Toast Notice Banner (Robux / Gifting / Streak Shield / Private Server notices)
	local noticeBanner = Instance.new("Frame")
	noticeBanner.Name = "NoticeBanner"
	noticeBanner.AnchorPoint = Vector2.new(0.5, 0)
	noticeBanner.Size = UDim2.fromScale(0.42, 0.052)
	noticeBanner.Position = UDim2.fromScale(0.5, 0.11)
	noticeBanner.BackgroundColor3 = THEME.bg
	noticeBanner.BackgroundTransparency = 0.08
	noticeBanner.BorderSizePixel = 0
	noticeBanner.Visible = false
	addSizeBounds(noticeBanner, 260, 32, 540, 46)
	addCornerAndStroke(noticeBanner, 8, THEME.gold)
	noticeBanner.Parent = gui

	local noticeLbl = Instance.new("TextLabel")
	noticeLbl.Size = UDim2.fromScale(0.94, 0.90)
	noticeLbl.Position = UDim2.fromScale(0.03, 0.05)
	noticeLbl.BackgroundTransparency = 1
	noticeLbl.Text = ""
	noticeLbl.TextColor3 = THEME.gold
	noticeLbl.Font = Enum.Font.GothamBold
	addTextBounds(noticeLbl, 10, 14)
	noticeLbl.Parent = noticeBanner

	local function showNotice(text: string, accentCol: Color3?)
		NoticeToken += 1
		local myToken = NoticeToken
		noticeLbl.Text = text
		local col = accentCol or THEME.gold
		noticeLbl.TextColor3 = col
		local stroke = noticeBanner:FindFirstChildOfClass("UIStroke")
		if stroke ~= nil then
			stroke.Color = col
		end
		noticeBanner.Visible = true
		task.delay(3.6, function()
			if NoticeToken == myToken then
				noticeBanner.Visible = false
			end
		end)
	end

	-- 4d. Top-Left Active Server 2x Boost Pill
	local boostPill = Instance.new("Frame")
	boostPill.Name = "ServerBoostPill"
	boostPill.Size = UDim2.fromScale(0.24, 0.046)
	boostPill.Position = UDim2.fromScale(0.015, 0.068)
	boostPill.BackgroundColor3 = THEME.bg
	boostPill.BackgroundTransparency = 0.10
	boostPill.BorderSizePixel = 0
	boostPill.Visible = false
	addSizeBounds(boostPill, 180, 28, 300, 42)
	addCornerAndStroke(boostPill, 8, THEME.gold)
	boostPill.Parent = gui

	local boostLbl = Instance.new("TextLabel")
	boostLbl.Size = UDim2.fromScale(0.94, 1)
	boostLbl.Position = UDim2.fromScale(0.03, 0)
	boostLbl.BackgroundTransparency = 1
	boostLbl.Text = ""
	boostLbl.TextColor3 = THEME.gold
	boostLbl.Font = Enum.Font.GothamBlack
	addTextBounds(boostLbl, 9, 13)
	boostLbl.Parent = boostPill

	-- 4e. Interactive Aim-Trainer & Free 52-Weapon Trial HUD Bar (visible only inside TrainingZone)
	local aimHud = Instance.new("Frame")
	aimHud.Name = "AimTrainerHud"
	aimHud.Size = UDim2.fromScale(0.31, 0.16)
	aimHud.Position = UDim2.fromScale(0.015, 0.122)
	aimHud.BackgroundColor3 = THEME.bg
	aimHud.BackgroundTransparency = 0.10
	aimHud.BorderSizePixel = 0
	aimHud.Visible = false
	addSizeBounds(aimHud, 250, 96, 400, 132)
	addCornerAndStroke(aimHud, 10, THEME.ok)
	aimHud.Parent = gui

	local aimHeaderLbl = Instance.new("TextLabel")
	aimHeaderLbl.Size = UDim2.fromScale(0.94, 0.28)
	aimHeaderLbl.Position = UDim2.fromScale(0.03, 0.04)
	aimHeaderLbl.BackgroundTransparency = 1
	aimHeaderLbl.Text = Localization.T(Lang, "training_zone_banner")
	aimHeaderLbl.TextColor3 = THEME.ok
	aimHeaderLbl.Font = Enum.Font.GothamBlack
	aimHeaderLbl.TextXAlignment = Enum.TextXAlignment.Left
	addTextBounds(aimHeaderLbl, 9, 13)
	aimHeaderLbl.Parent = aimHud

	local aimStatsLbl = Instance.new("TextLabel")
	aimStatsLbl.Size = UDim2.fromScale(0.94, 0.26)
	aimStatsLbl.Position = UDim2.fromScale(0.03, 0.34)
	aimStatsLbl.BackgroundTransparency = 1
	aimStatsLbl.Text = "PB: G:0 · T:0 · H:0"
	aimStatsLbl.TextColor3 = THEME.fg
	aimStatsLbl.Font = Enum.Font.GothamBold
	aimStatsLbl.TextXAlignment = Enum.TextXAlignment.Left
	addTextBounds(aimStatsLbl, 9, 12)
	aimStatsLbl.Parent = aimHud

	local aimBtnRow = Instance.new("Frame")
	aimBtnRow.Size = UDim2.fromScale(0.94, 0.32)
	aimBtnRow.Position = UDim2.fromScale(0.03, 0.63)
	aimBtnRow.BackgroundTransparency = 1
	aimBtnRow.Parent = aimHud
	local aimBtnLayout = Instance.new("UIListLayout")
	aimBtnLayout.FillDirection = Enum.FillDirection.Horizontal
	aimBtnLayout.Padding = UDim.new(0.016, 0)
	aimBtnLayout.Parent = aimBtnRow

	local gridBtn = makeButton(aimBtnRow, Localization.T(Lang, "aim_gridshot"), UDim2.fromScale(0.26, 1), UDim2.new(), THEME.surface, THEME.accent, THEME.accent)
	local trackBtn = makeButton(aimBtnRow, Localization.T(Lang, "aim_tracking"), UDim2.fromScale(0.26, 1), UDim2.new(), THEME.surface, THEME.ok, THEME.ok)
	local hsBtn = makeButton(aimBtnRow, Localization.T(Lang, "aim_headshot"), UDim2.fromScale(0.26, 1), UDim2.new(), THEME.surface, THEME.gold, THEME.gold)
	local stopDrillBtn = makeButton(aimBtnRow, Localization.T(Lang, "aim_stop"), UDim2.fromScale(0.17, 1), UDim2.new(), THEME.surface, THEME.coral, THEME.coral)
	gridBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		Remotes.Get("TrainingAction"):FireServer({ action = "StartDrill", mode = "Gridshot" })
	end)
	trackBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		Remotes.Get("TrainingAction"):FireServer({ action = "StartDrill", mode = "Tracking" })
	end)
	hsBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		Remotes.Get("TrainingAction"):FireServer({ action = "StartDrill", mode = "Headshot" })
	end)
	stopDrillBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		Remotes.Get("TrainingAction"):FireServer({ action = "StopDrill" })
	end)

	-- 4f. Incoming Damage Breakdown Card (shown briefly upon elimination)
	local breakdownCard = Instance.new("Frame")
	breakdownCard.Name = "DamageBreakdownCard"
	breakdownCard.AnchorPoint = Vector2.new(1, 0.5)
	breakdownCard.Size = UDim2.fromScale(0.28, 0.24)
	breakdownCard.Position = UDim2.fromScale(0.985, 0.60)
	breakdownCard.BackgroundColor3 = THEME.bg
	breakdownCard.BackgroundTransparency = 0.08
	breakdownCard.BorderSizePixel = 0
	breakdownCard.Visible = false
	addAspect(breakdownCard, 1.55)
	addSizeBounds(breakdownCard, 240, 120, 360, 210)
	addCornerAndStroke(breakdownCard, 10, THEME.coral)
	breakdownCard.Parent = gui

	local breakdownTitle = Instance.new("TextLabel")
	breakdownTitle.Size = UDim2.fromScale(0.94, 0.20)
	breakdownTitle.Position = UDim2.fromScale(0.03, 0.04)
	breakdownTitle.BackgroundTransparency = 1
	breakdownTitle.Text = Localization.T(Lang, "dmg_breakdown_title")
	breakdownTitle.TextColor3 = THEME.coral
	breakdownTitle.Font = Enum.Font.GothamBlack
	breakdownTitle.TextXAlignment = Enum.TextXAlignment.Left
	addTextBounds(breakdownTitle, 9, 13)
	breakdownTitle.Parent = breakdownCard

	local breakdownList = Instance.new("Frame")
	breakdownList.Size = UDim2.fromScale(0.94, 0.72)
	breakdownList.Position = UDim2.fromScale(0.03, 0.25)
	breakdownList.BackgroundTransparency = 1
	breakdownList.Parent = breakdownCard
	local breakdownLayout = Instance.new("UIListLayout")
	breakdownLayout.Padding = UDim.new(0, 4)
	breakdownLayout.Parent = breakdownList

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

	local function bindModalCursorUnlock(frame: Frame, modalId: string)
		-- WHY: GuiButton.Modal = true releases LockFirstPerson cursor while modal is visible
		local unlock = Instance.new("TextButton")
		unlock.Name = "ModalCursorUnlock"
		unlock.Size = UDim2.fromScale(1, 1)
		unlock.BackgroundTransparency = 1
		unlock.Text = ""
		unlock.AutoButtonColor = false
		unlock.Modal = true
		unlock.ZIndex = 0
		unlock.Parent = frame
		frame:GetPropertyChangedSignal("Visible"):Connect(function()
			WeaponController.SetModalActive(modalId, frame.Visible)
		end)
	end

	local freeCursorUnlock = Instance.new("TextButton")
	freeCursorUnlock.Name = "FreeCursorUnlock"
	freeCursorUnlock.Size = UDim2.fromOffset(1, 1)
	freeCursorUnlock.BackgroundTransparency = 1
	freeCursorUnlock.Text = ""
	freeCursorUnlock.AutoButtonColor = false
	freeCursorUnlock.Modal = true
	freeCursorUnlock.Visible = false
	freeCursorUnlock.Parent = gui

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
	bindModalCursorUnlock(shopModal, "ArmoryModal")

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
	tabBarLayout.Padding = UDim.new(0.006, 0)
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
		{ id = "Robux", key = "tab_robux" },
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
			-- 5 Loadout Presets Strip (3 Free + 2 VIP)
			local presetHeader = makeRow(30, THEME.gold)
			local phLbl = Instance.new("TextLabel")
			phLbl.Size = UDim2.fromScale(0.96, 1)
			phLbl.Position = UDim2.fromScale(0.02, 0)
			phLbl.BackgroundTransparency = 1
			phLbl.Text = Localization.T(Lang, "preset_header")
			phLbl.TextColor3 = THEME.gold
			phLbl.Font = Enum.Font.GothamBlack
			phLbl.TextXAlignment = Enum.TextXAlignment.Left
			addTextBounds(phLbl, 9, 13)
			phLbl.Parent = presetHeader

			local presetBar = makeRow(40, THEME.border)
			local hasVip = prof.hasVip == true
			for slotIdx = 1, GameConfig.vipPresetSlots do
				local allowed = MonetizationConfig.IsPresetSlotAllowed(slotIdx, hasVip)
				local baseX = 0.01 + (slotIdx - 1) * 0.196
				local loadTxt = if allowed then `P{slotIdx} {Localization.T(Lang, "preset_load")}` else `P{slotIdx} VIP`
				local loadBtn = makeButton(
					presetBar,
					loadTxt,
					UDim2.fromScale(0.115, 0.74),
					UDim2.fromScale(baseX, 0.13),
					if allowed then THEME.elevated else THEME.bg,
					if allowed then THEME.accent else THEME.gold,
					if allowed then THEME.accent else THEME.gold
				)
				loadBtn.Activated:Connect(function()
					AudioFX.Play("UiClick")
					if not allowed then
						ActiveTab = "Robux"
						rebuildShop()
					else
						Remotes.Get("PresetAction"):FireServer({ action = "Load", slotIndex = slotIdx })
					end
				end)
				local saveBtn = makeButton(
					presetBar,
					Localization.T(Lang, "preset_save"),
					UDim2.fromScale(0.072, 0.74),
					UDim2.fromScale(baseX + 0.118, 0.13),
					if allowed then THEME.surface else THEME.bg,
					if allowed then THEME.ok else THEME.muted,
					THEME.border
				)
				saveBtn.Activated:Connect(function()
					AudioFX.Play("UiClick")
					if not allowed then
						ActiveTab = "Robux"
						rebuildShop()
					else
						Remotes.Get("PresetAction"):FireServer({ action = "Save", slotIndex = slotIdx })
					end
				end)
			end

			for _, w in WeaponConfig.ListAll() do
				local row = makeRow(46, nil)
				local mastery = prof.weaponMastery[w.id]
				local elims = if mastery ~= nil then mastery.elims else 0
				local unlocked = prof.unlockedWeapons[w.id] == true
				local showTrial = InTrainingZone and not unlocked

				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.fromScale(if showTrial then 0.57 else 0.70, 1)
				lbl.Position = UDim2.fromScale(0.02, 0)
				lbl.BackgroundTransparency = 1
				lbl.Text = `[{Localization.T(Lang, "slot_" .. w.slot)}] {Localization.T(Lang, w.nameKey)} · Dmg {math.floor(w.damage * w.pellets)} · M:{elims}`
				lbl.TextColor3 = THEME.fg
				lbl.Font = Enum.Font.GothamBold
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				addTextBounds(lbl, 9, 13)
				lbl.Parent = row

				if showTrial then
					local tryBtn = makeButton(
						row,
						Localization.T(Lang, "btn_try_free"),
						UDim2.fromScale(0.14, 0.70),
						UDim2.fromScale(0.605, 0.15),
						THEME.ok,
						THEME.bg,
						nil
					)
					tryBtn.Activated:Connect(function()
						AudioFX.Play("UiClick")
						Remotes.Get("TrainingAction"):FireServer({ action = "TrialEquip", weaponId = w.id })
					end)
				end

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

			-- 30-Tier Deterministic Season Pass (Free + Premium Track)
			local hasPremPass = prof.hasSeasonPassPremium == true
			local premClaimedMap = prof.claimedPremiumPassTiers or {}
			for _, sp in SkinsWrapsConfig.SeasonPass do
				local row = makeRow(44, if prof.seasonXp >= sp.xpRequired then THEME.accent else THEME.border)
				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.fromScale(0.53, 1)
				lbl.Position = UDim2.fromScale(0.02, 0)
				lbl.BackgroundTransparency = 1
				lbl.Text = `Tier {sp.tier} ({sp.xpRequired} XP) · {sp.label}`
				lbl.TextColor3 = THEME.fg
				lbl.Font = Enum.Font.GothamBold
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				addTextBounds(lbl, 9, 13)
				lbl.Parent = row

				local pClaimed = premClaimedMap[tostring(sp.tier)] == true
				local pCanClaim = hasPremPass and (not pClaimed) and prof.seasonXp >= sp.xpRequired
				local pTxt = if pClaimed
					then Localization.T(Lang, "btn_claimed")
					elseif pCanClaim then Localization.T(Lang, "btn_claim_premium")
					elseif hasPremPass then "PRO"
					else "PRO 199R$"
				local pb = makeButton(
					row,
					pTxt,
					UDim2.fromScale(0.18, 0.70),
					UDim2.fromScale(0.565, 0.15),
					if pCanClaim then THEME.gold else THEME.elevated,
					if pCanClaim then THEME.bg else THEME.gold,
					THEME.gold
				)
				pb.Activated:Connect(function()
					if pCanClaim then
						AudioFX.Play("Purchase")
						Remotes.Get("PassClaim"):FireServer(sp.tier, "Premium")
					elseif not hasPremPass then
						AudioFX.Play("UiClick")
						ActiveTab = "Robux"
						rebuildShop()
					end
				end)

				local claimed = prof.claimedPassTiers[tostring(sp.tier)] == true
				local canClaim = (not claimed) and prof.seasonXp >= sp.xpRequired
				local b = makeButton(row, if claimed then Localization.T(Lang, "btn_claimed") elseif canClaim then Localization.T(Lang, "btn_claim") else `{prof.seasonXp}/{sp.xpRequired}`, UDim2.fromScale(0.22, 0.70), UDim2.fromScale(0.76, 0.15), if canClaim then THEME.ok else THEME.elevated, if canClaim then THEME.bg else THEME.muted, nil)
				b.Activated:Connect(function()
					if canClaim then
						AudioFX.Play("Purchase")
						Remotes.Get("PassClaim"):FireServer(sp.tier, "Free")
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
		elseif ActiveTab == "Robux" then
			-- Server 2x Boost live status banner
			local boostRem = math.max(0, math.ceil(ServerBoostEndsAt - os.clock()))
			if boostRem > 0 then
				local bRow = makeRow(34, THEME.gold)
				local bLbl = Instance.new("TextLabel")
				bLbl.Size = UDim2.fromScale(0.96, 1)
				bLbl.Position = UDim2.fromScale(0.02, 0)
				bLbl.BackgroundTransparency = 1
				bLbl.Text = `{Localization.T(Lang, "server_boost_active")} · {math.floor(boostRem / 60)}m {boostRem % 60}s`
				bLbl.TextColor3 = THEME.gold
				bLbl.Font = Enum.Font.GothamBlack
				addTextBounds(bLbl, 10, 14)
				bLbl.Parent = bRow
			end

			-- GamePasses (VIP Holo Pass 149 R$ & Season Pass Premium 199 R$)
			for _, gpKey in MonetizationConfig.GamePassOrder do
				local gp = MonetizationConfig.GamePasses[gpKey]
				local owned = (gp.key == "vip_pass" and prof.hasVip == true)
					or (gp.key == "season_pass_premium" and prof.hasSeasonPassPremium == true)
				local row = makeRow(56, THEME.gold)
				local titleLbl = Instance.new("TextLabel")
				titleLbl.Size = UDim2.fromScale(0.72, 0.48)
				titleLbl.Position = UDim2.fromScale(0.02, 0.06)
				titleLbl.BackgroundTransparency = 1
				titleLbl.Text = Localization.T(Lang, gp.nameKey)
				titleLbl.TextColor3 = THEME.gold
				titleLbl.Font = Enum.Font.GothamBlack
				titleLbl.TextXAlignment = Enum.TextXAlignment.Left
				addTextBounds(titleLbl, 10, 14)
				titleLbl.Parent = row

				local descLbl = Instance.new("TextLabel")
				descLbl.Size = UDim2.fromScale(0.72, 0.40)
				descLbl.Position = UDim2.fromScale(0.02, 0.54)
				descLbl.BackgroundTransparency = 1
				descLbl.Text = Localization.T(Lang, gp.descKey)
				descLbl.TextColor3 = THEME.muted
				descLbl.Font = Enum.Font.GothamMedium
				descLbl.TextXAlignment = Enum.TextXAlignment.Left
				addTextBounds(descLbl, 8, 11)
				descLbl.Parent = row

				local b = makeButton(
					row,
					if owned then Localization.T(Lang, "btn_owned") else `{gp.robuxPrice} R$`,
					UDim2.fromScale(0.22, 0.68),
					UDim2.fromScale(0.76, 0.16),
					if owned then THEME.ok else THEME.gold,
					THEME.bg,
					nil
				)
				b.Activated:Connect(function()
					if not owned then
						AudioFX.Play("Purchase")
						Remotes.Get("RequestPurchase"):FireServer({ kind = "GamePass", key = gp.key })
					end
				end)
			end

			-- Friend Target Selector for Gifting
			local otherPlayers: { Player } = {}
			for _, p in Players:GetPlayers() do
				if p ~= LocalPlayer then
					table.insert(otherPlayers, p)
				end
			end
			local selectedPlayer: Player? = nil
			for _, p in otherPlayers do
				if p.UserId == SelectedGiftTargetUserId then
					selectedPlayer = p
					break
				end
			end
			if selectedPlayer == nil and #otherPlayers > 0 then
				local firstOther = otherPlayers[1]
				selectedPlayer = firstOther
				SelectedGiftTargetUserId = firstOther.UserId
			elseif #otherPlayers == 0 then
				SelectedGiftTargetUserId = nil
			end

			local giftBar = makeRow(40, THEME.accent)
			local credits = prof.pendingGiftCredits or { vip_pass = 0, season_pass_premium = 0 }
			local creditTxt = if credits.vip_pass > 0 or credits.season_pass_premium > 0
				then ` · Credits: VIP({credits.vip_pass}) Pass({credits.season_pass_premium})`
				else ""
			local targetName = if selectedPlayer ~= nil then selectedPlayer.Name else Localization.T(Lang, "gift_no_target")
			local giftTargetBtn = makeButton(
				giftBar,
				`{Localization.T(Lang, "btn_gift")}: {targetName}{creditTxt}`,
				UDim2.fromScale(0.96, 0.76),
				UDim2.fromScale(0.02, 0.12),
				THEME.elevated,
				THEME.accent,
				THEME.accent
			)
			giftTargetBtn.Activated:Connect(function()
				AudioFX.Play("UiClick")
				if #otherPlayers == 0 then
					showNotice(Localization.T(Lang, "gift_no_target"), THEME.accent)
					return
				end
				local nextIdx = 1
				for i, p in otherPlayers do
					if p.UserId == SelectedGiftTargetUserId then
						nextIdx = (i % #otherPlayers) + 1
						break
					end
				end
				SelectedGiftTargetUserId = otherPlayers[nextIdx].UserId
				rebuildShop()
			end)

			-- Developer Products (Gifts, Server 2x Boost, Streak Shield, Starter Cosmetic Bundle)
			for _, dpKey in MonetizationConfig.DevProductOrder do
				local dp = MonetizationConfig.DevProducts[dpKey]
				local row = makeRow(56, if dp.isGift then THEME.accent else THEME.border)
				local extra = if dp.key == "streak_shield"
					then ` (x{prof.streakShields or 0})`
					elseif dp.key == "gift_vip" and credits.vip_pass > 0 then ` (Free Credit x{credits.vip_pass})`
					elseif dp.key == "gift_season_pass" and credits.season_pass_premium > 0 then ` (Free Credit x{credits.season_pass_premium})`
					else ""

				local titleLbl = Instance.new("TextLabel")
				titleLbl.Size = UDim2.fromScale(0.72, 0.48)
				titleLbl.Position = UDim2.fromScale(0.02, 0.06)
				titleLbl.BackgroundTransparency = 1
				titleLbl.Text = `{Localization.T(Lang, dp.nameKey)}{extra}`
				titleLbl.TextColor3 = if dp.isGift then THEME.accent else THEME.fg
				titleLbl.Font = Enum.Font.GothamBold
				titleLbl.TextXAlignment = Enum.TextXAlignment.Left
				addTextBounds(titleLbl, 10, 14)
				titleLbl.Parent = row

				local descLbl = Instance.new("TextLabel")
				descLbl.Size = UDim2.fromScale(0.72, 0.40)
				descLbl.Position = UDim2.fromScale(0.02, 0.54)
				descLbl.BackgroundTransparency = 1
				descLbl.Text = Localization.T(Lang, dp.descKey)
				descLbl.TextColor3 = THEME.muted
				descLbl.Font = Enum.Font.GothamMedium
				descLbl.TextXAlignment = Enum.TextXAlignment.Left
				addTextBounds(descLbl, 8, 11)
				descLbl.Parent = row

				local btnTxt = if dp.isGift then `{Localization.T(Lang, "btn_gift")} {dp.robuxPrice} R$` else `{dp.robuxPrice} R$`
				local b = makeButton(
					row,
					btnTxt,
					UDim2.fromScale(0.22, 0.68),
					UDim2.fromScale(0.76, 0.16),
					if dp.isGift then THEME.accent else THEME.gold,
					THEME.bg,
					nil
				)
				b.Activated:Connect(function()
					AudioFX.Play("Purchase")
					if dp.isGift then
						if SelectedGiftTargetUserId == nil then
							showNotice(Localization.T(Lang, "gift_no_target"), THEME.accent)
							return
						end
						Remotes.Get("RequestPurchase"):FireServer({
							kind = "DevProduct",
							key = dp.key,
							targetUserId = SelectedGiftTargetUserId,
						})
					else
						Remotes.Get("RequestPurchase"):FireServer({ kind = "DevProduct", key = dp.key })
					end
				end)
			end
		end
	end

	for _, td in tabDefs do
		local tb = makeButton(tabBar, Localization.T(Lang, td.key), UDim2.fromScale(0.104, 1), UDim2.new(), THEME.surface, THEME.fg, THEME.border)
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
	bindModalCursorUnlock(setModal, "SettingsModal")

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

	-- 8b. Private Server Pro Custom Rules Modal (Key P)
	local psModal = Instance.new("Frame")
	psModal.Name = "PrivateServerModal"
	psModal.AnchorPoint = Vector2.new(0.5, 0.5)
	psModal.Size = UDim2.fromScale(0.46, 0.68)
	psModal.Position = UDim2.fromScale(0.5, 0.5)
	psModal.BackgroundColor3 = THEME.bg
	psModal.BorderSizePixel = 0
	psModal.Visible = false
	addAspect(psModal, 1.0)
	addSizeBounds(psModal, 320, 340, 520, 520)
	addCornerAndStroke(psModal, 12, THEME.gold)
	psModal.Parent = gui
	bindModalCursorUnlock(psModal, "PrivateServerModal")

	local psTitle = Instance.new("TextLabel")
	psTitle.Size = UDim2.fromScale(0.80, 0.09)
	psTitle.Position = UDim2.fromScale(0.04, 0.02)
	psTitle.BackgroundTransparency = 1
	psTitle.Text = Localization.T(Lang, "ps_title")
	psTitle.TextColor3 = THEME.gold
	psTitle.Font = Enum.Font.GothamBlack
	psTitle.TextXAlignment = Enum.TextXAlignment.Left
	addTextBounds(psTitle, 12, 17)
	psTitle.Parent = psModal

	local psClose = makeButton(psModal, "X", UDim2.fromScale(0.10, 0.075), UDim2.fromScale(0.86, 0.022), THEME.surface, THEME.fg, THEME.border)
	psClose.Activated:Connect(function()
		AudioFX.Play("UiClick")
		psModal.Visible = false
	end)

	local psList = Instance.new("Frame")
	psList.Size = UDim2.fromScale(0.92, 0.84)
	psList.Position = UDim2.fromScale(0.04, 0.13)
	psList.BackgroundTransparency = 1
	psList.Parent = psModal
	local psLayout = Instance.new("UIListLayout")
	psLayout.Padding = UDim.new(0.018, 0)
	psLayout.Parent = psList

	local psHpBtn = makeButton(psList, "Max HP: 150", UDim2.fromScale(1, 0.095), UDim2.new(), THEME.surface, THEME.fg, THEME.border)
	local psGravBtn = makeButton(psList, "Gravity: 196.2", UDim2.fromScale(1, 0.095), UDim2.new(), THEME.surface, THEME.accent, THEME.border)
	local psSpdBtn = makeButton(psList, "Speed Mult: 1.0x", UDim2.fromScale(1, 0.095), UDim2.new(), THEME.surface, THEME.ok, THEME.border)
	local psAmmoBtn = makeButton(psList, "Infinite Ammo: Off", UDim2.fromScale(1, 0.095), UDim2.new(), THEME.surface, THEME.gold, THEME.border)
	local psCdBtn = makeButton(psList, "Instant Cooldowns: Off", UDim2.fromScale(1, 0.095), UDim2.new(), THEME.surface, THEME.gold, THEME.border)
	local psHeadBtn = makeButton(psList, "Big Head Mode: Off", UDim2.fromScale(1, 0.095), UDim2.new(), THEME.surface, THEME.orange, THEME.border)
	local psMapBtn = makeButton(psList, "Map: Auto Vote", UDim2.fromScale(1, 0.095), UDim2.new(), THEME.surface, THEME.accent, THEME.border)
	local psThemeBtn = makeButton(psList, "Theme: Auto", UDim2.fromScale(1, 0.095), UDim2.new(), THEME.surface, THEME.gold, THEME.border)
	local psResetBtn = makeButton(psList, Localization.T(Lang, "ps_reset"), UDim2.fromScale(1, 0.095), UDim2.new(), THEME.elevated, THEME.coral, THEME.coral)

	local function refreshPrivateModal()
		local onStr = Localization.T(Lang, "state_on")
		local offStr = Localization.T(Lang, "state_off")
		psTitle.Text = Localization.T(Lang, "ps_title")
		psHpBtn.Text = `{Localization.T(Lang, "ps_max_hp")}: {PrivateRules.maxHp}`
		psGravBtn.Text = `{Localization.T(Lang, "ps_gravity")}: {string.format("%.1f", PrivateRules.gravity)}`
		psSpdBtn.Text = `{Localization.T(Lang, "ps_speed")}: {string.format("%.1fx", PrivateRules.speedMult)}`
		psAmmoBtn.Text = `{Localization.T(Lang, "ps_inf_ammo")}: {if PrivateRules.infiniteAmmo then onStr else offStr}`
		psCdBtn.Text = `{Localization.T(Lang, "ps_inst_cd")}: {if PrivateRules.instantCooldowns then onStr else offStr}`
		psHeadBtn.Text = `{Localization.T(Lang, "ps_big_head")}: {if PrivateRules.bigHeadMode then onStr else offStr}`
		if PrivateRules.forcedMapId ~= nil and MapRegistry.ById[PrivateRules.forcedMapId] ~= nil then
			local mDef = MapRegistry.ById[PrivateRules.forcedMapId]
			psMapBtn.Text = `{Localization.T(Lang, "ps_forced_map")}: {Localization.T(Lang, mDef.nameKey)}`
		else
			psMapBtn.Text = Localization.T(Lang, "ps_map_auto")
		end
		if PrivateRules.seasonalThemeId ~= nil and SeasonalThemesConfig.ById[PrivateRules.seasonalThemeId] ~= nil then
			local th = SeasonalThemesConfig.ById[PrivateRules.seasonalThemeId]
			psThemeBtn.Text = `{Localization.T(Lang, "ps_seasonal_theme")}: {Localization.T(Lang, th.nameKey)}`
		else
			psThemeBtn.Text = `{Localization.T(Lang, "ps_seasonal_theme")}: Auto`
		end
		psResetBtn.Text = Localization.T(Lang, "ps_reset")
	end

	local function sendPsPatch(patch: { [string]: unknown })
		AudioFX.Play("UiClick")
		if not IsPrivateHost then
			showNotice(Localization.T(Lang, "ps_unauthorized"), THEME.coral)
			return
		end
		Remotes.Get("PrivateServerUpdate"):FireServer(patch)
	end

	psHpBtn.Activated:Connect(function()
		local steps = { 50, 100, 150, 200, 300 }
		local nxt = 150
		for i, v in steps do
			if PrivateRules.maxHp <= v then
				nxt = steps[(i % #steps) + 1]
				break
			end
		end
		sendPsPatch({ maxHp = nxt })
	end)
	psGravBtn.Activated:Connect(function()
		local steps = { 35, 80, 120, 196.2 }
		local nxt = 196.2
		for i, v in steps do
			if PrivateRules.gravity <= v + 0.5 then
				nxt = steps[(i % #steps) + 1]
				break
			end
		end
		sendPsPatch({ gravity = nxt })
	end)
	psSpdBtn.Activated:Connect(function()
		local steps = { 0.7, 1.0, 1.3, 1.6, 2.0 }
		local nxt = 1.0
		for i, v in steps do
			if PrivateRules.speedMult <= v + 0.05 then
				nxt = steps[(i % #steps) + 1]
				break
			end
		end
		sendPsPatch({ speedMult = nxt })
	end)
	psAmmoBtn.Activated:Connect(function()
		sendPsPatch({ infiniteAmmo = not PrivateRules.infiniteAmmo })
	end)
	psCdBtn.Activated:Connect(function()
		sendPsPatch({ instantCooldowns = not PrivateRules.instantCooldowns })
	end)
	psHeadBtn.Activated:Connect(function()
		sendPsPatch({ bigHeadMode = not PrivateRules.bigHeadMode })
	end)
	psMapBtn.Activated:Connect(function()
		if PrivateRules.forcedMapId == nil then
			sendPsPatch({ forcedMapId = MapRegistry.Maps[1].id })
			return
		end
		for i, m in MapRegistry.Maps do
			if m.id == PrivateRules.forcedMapId then
				if i >= #MapRegistry.Maps then
					sendPsPatch({ forcedMapId = "" })
				else
					sendPsPatch({ forcedMapId = MapRegistry.Maps[i + 1].id })
				end
				return
			end
		end
		sendPsPatch({ forcedMapId = "" })
	end)
	psThemeBtn.Activated:Connect(function()
		if PrivateRules.seasonalThemeId == nil then
			sendPsPatch({ seasonalThemeId = SeasonalThemesConfig.Order[1] })
			return
		end
		for i, tid in SeasonalThemesConfig.Order do
			if tid == PrivateRules.seasonalThemeId then
				if i >= #SeasonalThemesConfig.Order then
					sendPsPatch({ seasonalThemeId = "" })
				else
					sendPsPatch({ seasonalThemeId = SeasonalThemesConfig.Order[i + 1] })
				end
				return
			end
		end
		sendPsPatch({ seasonalThemeId = "" })
	end)
	psResetBtn.Activated:Connect(function()
		sendPsPatch({ reset = true })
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
	bindModalCursorUnlock(voteModal, "MapVoteModal")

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
	bindModalCursorUnlock(banModal, "RankedBanModal")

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

	local function formatAmmoReadout(eqDef: WeaponConfig.WeaponDef?, mag: number, res: number, reloading: boolean): string
		if eqDef == nil then
			return ""
		end
		if eqDef.id == "ion_beam" or eqDef.id == "prism_rifle" then
			local heat, overheated = WeaponController.GetEnergyHeat()
			if overheated then
				return Localization.T(Lang, "overheated")
			elseif heat > 1 then
				return `HEAT {math.floor(heat + 0.5)}%`
			end
			return Localization.T(Lang, "infinite_ammo")
		end
		if WeaponController.IsInfiniteAmmoMode() then
			return Localization.T(Lang, "infinite_ammo")
		end
		if eqDef.magSize > 0 then
			local baseTxt = if reloading then "..." else `{mag} / {res}`
			if eqDef.fireMode == "Gunblade" then
				local modeTag = Localization.T(Lang, if WeaponController.IsHybridBladeMode() then "blade_mode" else "gun_mode")
				return `[{modeTag}] {mag}`
			end
			return baseTxt
		end
		local cd = WeaponController.GetAbilityCooldownLeft()
		return if cd > 0 then string.format("%.1fs", cd) else Localization.T(Lang, "ready_label")
	end

	local function updateQuickHintLine()
		local qmKey = KeybindController.GetKeyName("QuickMelee")
		local quKey = KeybindController.GetKeyName("QuickUtility")
		local meleeCd, utilCd = WeaponController.GetQuickCooldowns()
		local mBadge = if meleeCd > 0.05 then string.format("%.1fs", meleeCd) else Localization.T(Lang, "ready_label")
		local uBadge = if utilCd > 0.05 then string.format("%.1fs", utilCd) else Localization.T(Lang, "ready_label")
		hintLbl.Text = `[{qmKey}] Melee ({mBadge}) · [{quKey}] Utility ({uBadge}) · {Localization.T(Lang, "hint_controls")}`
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
			local slotKeyName = KeybindController.GetKeyName(`Slot{i}`)
			btn.Text = `[{slotKeyName}] {title}`
			btn.BackgroundColor3 = if slot == active then THEME.accent else THEME.bg
			btn.TextColor3 = if slot == active then THEME.bg else THEME.fg
		end

		local mag, res, reloading = WeaponController.GetAmmoInfo()
		local eqDef = WeaponController.GetEquippedDef()
		ammoLbl.Text = formatAmmoReadout(eqDef, mag, res, reloading)
		updateQuickHintLine()

		local cameraBusy = ReplayController.IsReplaying() or SpectateController.IsSpectating()
		scopeOverlay.Visible = (not cameraBusy) and WeaponController.IsScopedSniper()
		crosshair.Visible = (not cameraBusy) and (not scopeOverlay.Visible)
		applyCrosshairLayout()

		if Profile ~= nil then
			local prof = Profile
			Lang = prof.settings.language or "vi"
			local pal = BallisticsConfig.GetPalette(prof.settings.colorblindMode)
			scoreALbl.TextColor3 = Color3.fromRGB(pal.allyRgb[1], pal.allyRgb[2], pal.allyRgb[3])
			scoreBLbl.TextColor3 = Color3.fromRGB(pal.enemyRgb[1], pal.enemyRgb[2], pal.enemyRgb[3])
			local vipPrefix = if prof.hasVip == true then `[{Localization.T(Lang, "vip_badge")}] ` else ""
			statsLbl.Text = `{vipPrefix}K:{prof.keys} · C:{prof.coins} · ELO:{prof.rankedElo}`
			statsLbl.TextColor3 = if prof.hasVip == true then THEME.gold else THEME.fg
			shopBtn.Text = Localization.T(Lang, "btn_armory")
			setBtn.Text = Localization.T(Lang, "btn_settings")
			shopTitle.Text = Localization.T(Lang, "shop_title")
			setTitle.Text = Localization.T(Lang, "settings_title")
			tabTitle.Text = Localization.T(Lang, "scoreboard_title")
			voteHeader.Text = Localization.T(Lang, "phase_map_vote")
			banTitle.Text = Localization.T(Lang, "ranked_ban_title")
			updateQuickHintLine()
			importBtn.Text = Localization.T(Lang, "btn_import_code")
			aimHeaderLbl.Text = Localization.T(Lang, "training_zone_banner")
			gridBtn.Text = Localization.T(Lang, "aim_gridshot")
			trackBtn.Text = Localization.T(Lang, "aim_tracking")
			hsBtn.Text = Localization.T(Lang, "aim_headshot")
			stopDrillBtn.Text = Localization.T(Lang, "aim_stop")
			breakdownTitle.Text = Localization.T(Lang, "dmg_breakdown_title")
			refreshPrivateModal()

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
		psModal.Visible = false
		if shopModal.Visible then
			rebuildShop()
		end
	end)
	setBtn.Activated:Connect(function()
		AudioFX.Play("UiClick")
		setModal.Visible = not setModal.Visible
		shopModal.Visible = false
		psModal.Visible = false
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gp: boolean)
		if gp or KeybindController.IsCapturing() then
			return
		end
		if KeybindController.Matches("Shop", input.KeyCode) then
			AudioFX.Play("UiClick")
			shopModal.Visible = not shopModal.Visible
			setModal.Visible = false
			psModal.Visible = false
			if shopModal.Visible then
				rebuildShop()
			end
		elseif KeybindController.Matches("Settings", input.KeyCode) then
			AudioFX.Play("UiClick")
			setModal.Visible = not setModal.Visible
			shopModal.Visible = false
			psModal.Visible = false
		elseif KeybindController.Matches("PrivateHost", input.KeyCode) then
			AudioFX.Play("UiClick")
			psModal.Visible = not psModal.Visible
			shopModal.Visible = false
			setModal.Visible = false
			if psModal.Visible then
				refreshPrivateModal()
			end
		elseif KeybindController.Matches("Scoreboard", input.KeyCode) then
			rebuildScoreboard()
			tabModal.Visible = true
		elseif input.KeyCode == Enum.KeyCode.LeftAlt then
			freeCursorUnlock.Visible = true
			WeaponController.SetModalActive("FreeCursor", true)
		end
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject)
		if KeybindController.Matches("Scoreboard", input.KeyCode) then
			tabModal.Visible = false
		elseif input.KeyCode == Enum.KeyCode.LeftAlt then
			freeCursorUnlock.Visible = false
			WeaponController.SetModalActive("FreeCursor", false)
		end
	end)

	WeaponController.SetStateListener(refreshHud)
	WeaponController.SetRankedLockNoticeListener(function()
		showNotice(Localization.T(Lang, "pro_tp_locked_ranked"), THEME.gold)
	end)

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
		if ev.kind == "Freeze" then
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
			pulseXHitmarker(THEME.accent, false)
		elseif blocked then
			hitLbl.Text = `{Localization.T(Lang, "blocked")} -{dmg}`
			hitLbl.TextColor3 = THEME.accent
			pulseXHitmarker(THEME.accent, false)
		elseif backstab then
			hitLbl.Text = Localization.T(Lang, "backstab")
			hitLbl.TextColor3 = THEME.coral
			pulseXHitmarker(Color3.fromRGB(255, 58, 68), true)
		elseif eliminated then
			hitLbl.Text = Localization.T(Lang, "tagged")
			hitLbl.TextColor3 = THEME.ok
			pulseXHitmarker(Color3.fromRGB(255, 58, 68), true)
		elseif headshot then
			hitLbl.Text = `-{dmg} {Localization.T(Lang, "headshot")}`
			hitLbl.TextColor3 = THEME.gold
			pulseXHitmarker(THEME.gold, true)
		else
			hitLbl.Text = `-{dmg}`
			hitLbl.TextColor3 = THEME.fg
			pulseXHitmarker(THEME.fg, false)
		end

		-- Micro Hit-Stop / Impact Punch on Sniper headshots and heavy Melee eliminations
		local eqDef = WeaponController.GetEquippedDef()
		if eqDef ~= nil then
			if (headshot and eqDef.adsFov <= 40) or (eliminated and (backstab or eqDef.slot == "Melee")) then
				ViewmodelController.TriggerHitStop(0.045, 1.35)
				MovementController.AddCameraShake(0.30)
			end
		end

		ViewmodelController.PlayHitFeedbackSound(headshot, backstab, eliminated, deflected, blocked)
		if typeof(info.pos) == "Vector3" and (dmg > 0 or deflected or blocked) then
			ViewmodelController.SpawnDamageNumber(info.pos, dmg, headshot, backstab, deflected or blocked)
		end
		task.delay(0.55, function()
			hitLbl.Text = ""
		end)
	end)

	Remotes.Get("DamageTaken").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local info = raw :: { [string]: unknown }
		DamageVignetteSpike = 1.0
		if typeof(info.attackerPos) == "Vector3" then
			LastAttackerPos = info.attackerPos
			DamageIndicatorEndsAt = os.clock() + 0.65
			dmgRing.Visible = true
		end
	end)

	Remotes.Get("DamageBreakdown").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local info = raw :: { [string]: unknown }
		local entries = info.entries
		if typeof(entries) ~= "table" then
			return
		end
		for _, ch in breakdownList:GetChildren() do
			if ch:IsA("TextLabel") then
				ch:Destroy()
			end
		end
		local list = entries :: { { attackerName: string, weaponId: string, bodyHits: number, headHits: number, totalDamage: number } }
		for i = 1, math.min(4, #list) do
			local rec = list[i]
			local wdef = WeaponConfig.Get(rec.weaponId)
			local wname = if wdef ~= nil then Localization.T(Lang, wdef.nameKey) else rec.weaponId
			local row = Instance.new("TextLabel")
			row.Size = UDim2.new(1, 0, 0, 22)
			row.BackgroundColor3 = THEME.surface
			row.BorderSizePixel = 0
			row.Text = ` {rec.attackerName} [{wname}] · {rec.bodyHits}B/{rec.headHits}H · -{rec.totalDamage}`
			row.TextColor3 = if i == 1 then THEME.gold else THEME.fg
			row.Font = Enum.Font.GothamBold
			row.TextXAlignment = Enum.TextXAlignment.Left
			addTextBounds(row, 8, 12)
			addCornerAndStroke(row, 5, THEME.border)
			row.Parent = breakdownList
		end
		BreakdownToken += 1
		local myToken = BreakdownToken
		breakdownCard.Visible = true
		task.delay(3.8, function()
			if BreakdownToken == myToken then
				breakdownCard.Visible = false
			end
		end)
	end)

	Remotes.Get("TrainingUpdate").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local st = raw :: { [string]: unknown }
		local wasIn = InTrainingZone
		InTrainingZone = st.inZone == true
		aimHud.Visible = InTrainingZone
		local pb = st.pb
		local pbG = if typeof(pb) == "table" and typeof((pb :: { [string]: unknown }).Gridshot) == "number" then (pb :: { [string]: number }).Gridshot else 0
		local pbT = if typeof(pb) == "table" and typeof((pb :: { [string]: unknown }).Tracking) == "number" then (pb :: { [string]: number }).Tracking else 0
		local pbH = if typeof(pb) == "table" and typeof((pb :: { [string]: unknown }).Headshot) == "number" then (pb :: { [string]: number }).Headshot else 0

		if st.drillActive == true then
			local modeStr = tostring(st.mode or "Gridshot")
			local tl = if typeof(st.timeLeft) == "number" then st.timeLeft else 0
			local sc = if typeof(st.score) == "number" then st.score else 0
			local acc = if typeof(st.accuracy) == "number" then st.accuracy else 0
			local combo = if typeof(st.combo) == "number" then st.combo else 0
			aimStatsLbl.Text = `{modeStr} · {tl}s · {Localization.T(Lang, "aim_score")}: {sc} · {acc}% · x{combo}`
		else
			aimStatsLbl.Text = `{Localization.T(Lang, "aim_pb")}: G:{pbG} · T:{pbT} · H:{pbH}`
		end

		if wasIn ~= InTrainingZone and shopModal.Visible and ActiveTab == "Weapons" then
			rebuildShop()
		end
	end)

	Remotes.Get("PrivateServerUpdate").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local payload = raw :: { [string]: unknown }
		if typeof(payload.isHost) == "boolean" then
			IsPrivateHost = payload.isHost
		end
		if typeof(payload.rules) == "table" then
			PrivateRules = MonetizationConfig.ClampPrivateServerRules(payload.rules :: { [string]: unknown })
			refreshPrivateModal()
		end
	end)

	Remotes.Get("MonetizationNotice").OnClientEvent:Connect(function(raw: unknown)
		if typeof(raw) ~= "table" then
			return
		end
		local ev = raw :: { [string]: unknown }
		local code = tostring(ev.code or "")
		if code == "not_configured" then
			showNotice(Localization.T(Lang, "purchase_not_configured"), THEME.gold)
		elseif code == "gift_sent" then
			showNotice(`{Localization.T(Lang, "gift_sent")} ({tostring(ev.target or "")})`, THEME.ok)
		elseif code == "gift_received" then
			showNotice(`{Localization.T(Lang, "gift_received")} ({tostring(ev.from or "")})`, THEME.gold)
		elseif code == "gift_saved_credit" then
			showNotice(Localization.T(Lang, "gift_saved_credit"), THEME.accent)
		elseif code == "gift_already_owns" then
			showNotice(Localization.T(Lang, "gift_already_owns"), THEME.orange)
		elseif code == "gift_no_target" then
			showNotice(Localization.T(Lang, "gift_no_target"), THEME.accent)
		elseif code == "streak_shield_used" then
			showNotice(Localization.T(Lang, "streak_shield_used"), THEME.ok)
		elseif code == "ps_unauthorized" then
			showNotice(Localization.T(Lang, "ps_unauthorized"), THEME.coral)
		elseif code == "preset_vip_locked" then
			showNotice(Localization.T(Lang, "preset_vip_locked"), THEME.gold)
		elseif code == "server_boost_active" then
			local rem = if typeof(ev.remainingSec) == "number" then ev.remainingSec else 1800
			ServerBoostEndsAt = os.clock() + rem
			showNotice(`{Localization.T(Lang, "server_boost_active")}!`, THEME.gold)
		elseif code == "server_boost_ended" then
			ServerBoostEndsAt = 0
			boostPill.Visible = false
		end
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

		local aName = tostring(ev.attacker)
		local vName = tostring(ev.victim)
		local aPl = Players:FindFirstChild(aName)
		local vPl = Players:FindFirstChild(vName)
		local aTag = if aPl ~= nil and aPl:IsA("Player") then aPl:GetAttribute("ClanTag") else nil
		local vTag = if vPl ~= nil and vPl:IsA("Player") then vPl:GetAttribute("ClanTag") else nil
		local aDisp = CompetitiveConfig.FormatTaggedName(aName, if typeof(aTag) == "string" then aTag else nil)
		local vDisp = CompetitiveConfig.FormatTaggedName(vName, if typeof(vTag) == "string" then vTag else nil)

		local row = Instance.new("TextLabel")
		row.Size = UDim2.new(1, 0, 0, 24)
		row.BackgroundColor3 = THEME.bg
		row.BackgroundTransparency = 0.16
		row.Text = ` {aDisp} [{wname}{tag}] > {vDisp} `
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

	-- BindToRenderStep Scope & Vignette Poll (yields cleanly during Killcam Replay / Spectate; scopeCenterDot locked dead-center!)
	pcall(function()
		RunService:UnbindFromRenderStep("RisevalsHudScope")
	end)
	local vignetteClock = 0
	RunService:BindToRenderStep("RisevalsHudScope", Enum.RenderPriority.Camera.Value + 2, function(dt: number)
		vignetteClock += dt
		local cameraBusy = ReplayController.IsReplaying() or SpectateController.IsSpectating()
		local scopedNow = (not cameraBusy) and WeaponController.IsScopedSniper()
		if scopeOverlay.Visible ~= scopedNow then
			scopeOverlay.Visible = scopedNow
		end
		local wantCrosshair = (not cameraBusy) and (not scopedNow)
		if crosshair.Visible ~= wantCrosshair then
			crosshair.Visible = wantCrosshair
		end
		-- Keep scopeLens & scopeCenterDot locked dead-center (0.5, 0.5) so reticle NEVER desyncs from the shot ray!
		if scopedNow then
			scopeLens.Position = UDim2.fromScale(0.5, 0.5)
		end

		-- Procedural Red DamageVignette edge flash on DamageTaken + pulsing warning on low HP (< 45)
		DamageVignetteSpike = math.max(0, DamageVignetteSpike - dt * 2.1)
		local char = LocalPlayer.Character
		local hum = if char ~= nil then char:FindFirstChildOfClass("Humanoid") else nil
		local lowHpAlpha = 0
		if not cameraBusy and hum ~= nil and hum.Health > 0 and hum.Health < 45 then
			local severity = math.clamp((45 - hum.Health) / 45, 0, 1)
			lowHpAlpha = (0.28 + 0.22 * math.sin(vignetteClock * 7.0)) * severity
		end
		local vigAlpha = math.clamp(math.max(DamageVignetteSpike * 0.82, lowHpAlpha), 0, 0.90)
		if vigAlpha > 0.015 and not cameraBusy then
			damageVignetteContainer.Visible = true
			local edgeTrans = 1 - vigAlpha
			for _, edge in damageVignetteEdges do
				edge.BackgroundTransparency = edgeTrans
			end
		elseif damageVignetteContainer.Visible then
			damageVignetteContainer.Visible = false
		end
	end)

	local accum = 0
	RunService.Heartbeat:Connect(function(dt: number)
		accum += dt
		if accum < 0.066 then
			return
		end
		accum = 0
		applyCrosshairLayout()

		local char = LocalPlayer.Character
		local hum = if char ~= nil then char:FindFirstChildOfClass("Humanoid") else nil
		if hum ~= nil then
			local maxHp = math.max(1, hum.MaxHealth)
			local ratio = math.clamp(hum.Health / maxHp, 0, 1)
			hpFill.Size = UDim2.fromScale(ratio, 1)
			hpFill.BackgroundColor3 = if ratio > 0.45 then THEME.ok elseif ratio > 0.2 then THEME.gold else THEME.orange
			hpText.Text = `{math.ceil(hum.Health)} / {math.floor(maxHp)}`
		end

		local mag, res, reloading = WeaponController.GetAmmoInfo()
		local eqDef = WeaponController.GetEquippedDef()
		ammoLbl.Text = formatAmmoReadout(eqDef, mag, res, reloading)
		updateQuickHintLine()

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

		local nowClock = os.clock()
		if DamageIndicatorEndsAt > nowClock and LastAttackerPos ~= nil then
			local cam = Workspace.CurrentCamera
			if cam ~= nil then
				local toAttacker = LastAttackerPos - cam.CFrame.Position
				local flatLook = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
				local flatDir = Vector3.new(toAttacker.X, 0, toAttacker.Z)
				if flatLook.Magnitude > 0.01 and flatDir.Magnitude > 0.01 then
					local fl = flatLook.Unit
					local fd = flatDir.Unit
					local dot = math.clamp(fl:Dot(fd), -1, 1)
					local crossY = fl.X * fd.Z - fl.Z * fd.X
					dmgRing.Rotation = math.deg(math.atan2(crossY, dot))
				end
			end
			local alpha = math.clamp((DamageIndicatorEndsAt - nowClock) / 0.65, 0, 1)
			dmgArc.BackgroundTransparency = 1 - alpha * 0.9
			dmgRing.Visible = true
		elseif dmgRing.Visible then
			dmgRing.Visible = false
		end

		if ServerBoostEndsAt > nowClock then
			local rem = math.ceil(ServerBoostEndsAt - nowClock)
			boostPill.Visible = true
			boostLbl.Text = `{Localization.T(Lang, "server_boost_active")} · {math.floor(rem / 60)}:{string.format("%02d", rem % 60)}`
		elseif boostPill.Visible then
			boostPill.Visible = false
		end
	end)

	refreshHud()
end

return HUDController
