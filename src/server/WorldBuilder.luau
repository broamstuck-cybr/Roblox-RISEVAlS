--!strict

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local MapRegistry = require(Shared:WaitForChild("MapRegistry"))

local MapsFolder = script.Parent:WaitForChild("Maps")
local ArchKit = require(MapsFolder:WaitForChild("ArchKit"))
local MapsCore5 = require(MapsFolder:WaitForChild("MapsCore5"))
local MapsEasy = require(MapsFolder:WaitForChild("MapsEasy"))
local MapsMedium = require(MapsFolder:WaitForChild("MapsMedium"))
local MapsHard = require(MapsFolder:WaitForChild("MapsHard"))

export type PadRef = ArchKit.PadRef
export type ArenaRef = ArchKit.ArenaRef
export type LeaderboardGuis = ArchKit.LeaderboardGuis
export type LightingEffectNames = ArchKit.LightingEffectNames
export type WorldData = ArchKit.WorldData

local C = ArchKit.COL

local LIGHTING_NAMES: LightingEffectNames = {
	atmosphere = "RisevalsAtmosphere",
	colorCorrection = "RisevalsColorCorrection",
	bloom = "RisevalsBloom",
	sunRays = "RisevalsSunRays",
}

local WorldBuilder = {}

-- ============================================================================
-- LIGHTING & POST-PROCESSING (FUTURE + NAMED EFFECTS FOR CLIENT LOW-GFX TOGGLE)
-- ============================================================================

function WorldBuilder.ConfigureLighting(): LightingEffectNames
	pcall(function()
		Lighting.Technology = Enum.Technology.Future
	end)
	Lighting.ClockTime = 14.2
	Lighting.GeographicLatitude = 32
	Lighting.Brightness = 2.6
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0.75
	Lighting.EnvironmentSpecularScale = 0.85
	Lighting.Ambient = Color3.fromRGB(46, 54, 70)
	Lighting.OutdoorAmbient = Color3.fromRGB(76, 88, 110)
	Lighting.ShadowSoftness = 0.24

	for _, effectName in {
		LIGHTING_NAMES.atmosphere,
		LIGHTING_NAMES.colorCorrection,
		LIGHTING_NAMES.bloom,
		LIGHTING_NAMES.sunRays,
	} do
		local old = Lighting:FindFirstChild(effectName)
		if old ~= nil then
			old:Destroy()
		end
	end

	local atmo = Instance.new("Atmosphere")
	atmo.Name = LIGHTING_NAMES.atmosphere
	atmo.Density = 0.25
	atmo.Offset = 0.16
	atmo.Color = Color3.fromRGB(186, 214, 242)
	atmo.Decay = Color3.fromRGB(92, 118, 156)
	atmo.Glare = 0.16
	atmo.Haze = 0.55
	atmo.Parent = Lighting

	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = LIGHTING_NAMES.colorCorrection
	cc.Brightness = 0.03
	cc.Contrast = 0.12
	cc.Saturation = 0.09
	cc.TintColor = Color3.fromRGB(246, 250, 255)
	cc.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Name = LIGHTING_NAMES.bloom
	bloom.Intensity = 0.40
	bloom.Size = 18
	bloom.Threshold = 1.38
	bloom.Parent = Lighting

	local rays = Instance.new("SunRaysEffect")
	rays.Name = LIGHTING_NAMES.sunRays
	rays.Intensity = 0.08
	rays.Spread = 0.65
	rays.Parent = Lighting

	return LIGHTING_NAMES
end

-- ============================================================================
-- 4-LAYER HOLO-SPORT PRACTICE / DUEL BOT (150 HP)
-- ============================================================================

function WorldBuilder.BuildPracticeBot(parent: Instance, spawnCf: CFrame, name: string): Model
	local bot = Instance.new("Model")
	bot.Name = name

	local hrp = ArchKit.MakePart(bot, "HumanoidRootPart", Vector3.new(2.2, 2.6, 1.25), spawnCf, C.SLATE, Enum.Material.SmoothPlastic, nil, true)
	ArchKit.MakePart(bot, "TorsoArmor", Vector3.new(2.4, 2.2, 1.38), spawnCf * CFrame.new(0, 0.15, 0), C.CONCRETE, Enum.Material.SmoothPlastic, nil, false)
	ArchKit.MakePart(bot, "ChestPlate", Vector3.new(1.8, 1.3, 1.48), spawnCf * CFrame.new(0, 0.35, 0), C.SLATE_MID, Enum.Material.Metal, nil, false)
	ArchKit.MakePart(bot, "HoloCore", Vector3.new(0.85, 0.85, 1.54), spawnCf * CFrame.new(0, 0.35, 0), C.CORAL, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(bot, "ShoulderL", Vector3.new(0.85, 0.85, 1.35), spawnCf * CFrame.new(-1.55, 0.85, 0), C.TITANIUM, Enum.Material.Metal, nil, false)
	ArchKit.MakePart(bot, "ShoulderR", Vector3.new(0.85, 0.85, 1.35), spawnCf * CFrame.new(1.55, 0.85, 0), C.TITANIUM, Enum.Material.Metal, nil, false)
	ArchKit.MakePart(bot, "LegL", Vector3.new(0.82, 2.1, 0.92), spawnCf * CFrame.new(-0.56, -2.25, 0), C.SLATE_DARK, Enum.Material.Metal, nil, false)
	ArchKit.MakePart(bot, "LegR", Vector3.new(0.82, 2.1, 0.92), spawnCf * CFrame.new(0.56, -2.25, 0), C.SLATE_DARK, Enum.Material.Metal, nil, false)
	ArchKit.MakePart(bot, "KneeAccentL", Vector3.new(0.86, 0.25, 0.98), spawnCf * CFrame.new(-0.56, -2.15, 0), C.CORAL, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(bot, "KneeAccentR", Vector3.new(0.86, 0.25, 0.98), spawnCf * CFrame.new(0.56, -2.15, 0), C.CORAL, Enum.Material.Neon, nil, false)

	ArchKit.MakePart(bot, "Head", Vector3.new(1.42, 1.42, 1.42), spawnCf * CFrame.new(0, 2.18, 0), C.CONCRETE, Enum.Material.SmoothPlastic, nil, true)
	ArchKit.MakePart(bot, "HelmetCrown", Vector3.new(1.50, 0.42, 1.50), spawnCf * CFrame.new(0, 2.74, 0), C.SLATE, Enum.Material.Metal, nil, false)
	ArchKit.MakePart(bot, "Visor", Vector3.new(1.26, 0.36, 0.16), spawnCf * CFrame.new(0, 2.22, -0.70), C.CORAL, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(bot, "AntennaFin", Vector3.new(0.14, 0.55, 0.35), spawnCf * CFrame.new(0.55, 3.05, 0.25), C.TITANIUM, Enum.Material.Metal, nil, false)

	local hum = Instance.new("Humanoid")
	hum.MaxHealth = GameConfig.maxHp
	hum.Health = GameConfig.maxHp
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	hum.Parent = bot

	bot.PrimaryPart = hrp
	bot:SetAttribute("IsPracticeBot", true)
	bot:SetAttribute("HomeCFrame", spawnCf)
	CollectionService:AddTag(bot, "PracticeBot")
	bot.Parent = parent
	return bot
end

-- ============================================================================
-- CHAMPIONSHIP LEADERBOARD MONOLITHS (WINS / WIN STREAK / RANKED ELO)
-- ============================================================================

local function buildLeaderboardMonolith(
	L: ArchKit.ArchLayers,
	name: string,
	basePos: Vector3,
	title: string,
	accent: Color3
): SurfaceGui
	ArchKit.MakePart(L.sub, `{name}_Plinth`, Vector3.new(5.5, 2.0, 15.5), CFrame.new(basePos + Vector3.new(0, 1.0, 0)), C.SLATE_MID, Enum.Material.Metal)
	local body = ArchKit.MakePart(L.primary, name, Vector3.new(3.4, 15.5, 13.5), CFrame.new(basePos + Vector3.new(0, 9.75, 0)), C.SLATE_DARK, Enum.Material.SmoothPlastic)
	ArchKit.MakePart(L.joinery, `{name}_FrameN`, Vector3.new(4.0, 16.0, 1.0), CFrame.new(basePos + Vector3.new(0, 9.75, -7.1)), C.TITANIUM, Enum.Material.Metal)
	ArchKit.MakePart(L.joinery, `{name}_FrameS`, Vector3.new(4.0, 16.0, 1.0), CFrame.new(basePos + Vector3.new(0, 9.75, 7.1)), C.TITANIUM, Enum.Material.Metal)
	ArchKit.MakePart(L.joinery, `{name}_Crown`, Vector3.new(4.2, 1.3, 15.5), CFrame.new(basePos + Vector3.new(0, 18.1, 0)), C.CONCRETE, Enum.Material.SmoothPlastic)
	local glow = ArchKit.MakePart(L.micro, `{name}_Glow`, Vector3.new(4.4, 0.45, 13.8), CFrame.new(basePos + Vector3.new(0, 19.0, 0)), accent, Enum.Material.Neon, nil, false)
	ArchKit.AttachPointLight(glow, accent, 1.2, 24)

	local sg = Instance.new("SurfaceGui")
	sg.Name = `{name}_SurfaceGui`
	sg.Face = Enum.NormalId.Left
	sg.CanvasSize = Vector2.new(640, 680)
	sg.LightInfluence = 0.15

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = C.SLATE_DARK
	bg.BorderSizePixel = 0
	bg.Parent = sg

	local header = Instance.new("TextLabel")
	header.Name = "Header"
	header.Size = UDim2.new(1, -32, 0, 82)
	header.Position = UDim2.fromOffset(16, 18)
	header.BackgroundTransparency = 1
	header.Font = Enum.Font.GothamBlack
	header.Text = title
	header.TextColor3 = accent
	header.TextScaled = true
	header.Parent = bg

	local divider = Instance.new("Frame")
	divider.Size = UDim2.new(1, -48, 0, 4)
	divider.Position = UDim2.fromOffset(24, 108)
	divider.BackgroundColor3 = accent
	divider.BorderSizePixel = 0
	divider.Parent = bg

	local entries = Instance.new("TextLabel")
	entries.Name = "Entries"
	entries.Size = UDim2.new(1, -48, 1, -146)
	entries.Position = UDim2.fromOffset(24, 128)
	entries.BackgroundTransparency = 1
	entries.Font = Enum.Font.GothamBold
	entries.Text = "1. Ready to Compete\n2. Step onto a Duel Pad!\n3. 52 Weapons · 18 Maps"
	entries.TextColor3 = Color3.fromRGB(232, 240, 252)
	entries.TextSize = 28
	entries.TextXAlignment = Enum.TextXAlignment.Left
	entries.TextYAlignment = Enum.TextYAlignment.Top
	entries.Parent = bg

	sg.Parent = body
	return sg
end

-- ============================================================================
-- UPGRADED CENTRAL HOLO-SPORT LOBBY (9 DUEL PADS, 3 MONOLITHS, RANGE, RAMP)
-- ============================================================================

local function buildLobby(world: Folder): (CFrame, { PadRef }, { Model }, LeaderboardGuis)
	local lobby = Instance.new("Folder")
	lobby.Name = "Lobby"
	lobby.Parent = world
	local L = ArchKit.CreateLayers(lobby)

	ArchKit.MakePart(L.primary, "LobbyFloor", Vector3.new(230, 4, 230), CFrame.new(0, -2, 0), C.CONCRETE, Enum.Material.Concrete)
	ArchKit.MakePart(L.sub, "CenterEmblemBase", Vector3.new(34, 0.30, 34), CFrame.new(0, 0.15, 22), C.SLATE, Enum.Material.SmoothPlastic)
	ArchKit.MakePart(L.micro, "CenterEmblemRing", Vector3.new(36, 0.18, 36), CFrame.new(0, 0.09, 22), C.CYAN, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(L.micro, "WalkwayMain", Vector3.new(1.5, 0.10, 56), CFrame.new(0, 0.05, -6), C.CYAN, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(L.micro, "WalkwayRow1", Vector3.new(136, 0.10, 1.4), CFrame.new(0, 0.05, -14), C.SKY, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(L.micro, "WalkwayRow2", Vector3.new(104, 0.10, 1.4), CFrame.new(0, 0.05, -36), C.GOLD, Enum.Material.Neon, nil, false)

	local sp = Instance.new("SpawnLocation")
	sp.Name = "LobbySpawn"
	sp.Size = Vector3.new(14, 1, 14)
	sp.CFrame = CFrame.new(0, 0.5, 34)
	sp.Anchored = true
	sp.CanCollide = true
	sp.Transparency = 1
	sp.Neutral = true
	sp.Parent = lobby

	-- Architectural Arena Dome Perimeter + Clerestory Glass + Overhead Trusses
	ArchKit.MakePart(L.primary, "LobbyWallN", Vector3.new(234, 30, 4), CFrame.new(0, 15, -115), C.SLATE, Enum.Material.Concrete)
	ArchKit.MakePart(L.primary, "LobbyWallS", Vector3.new(234, 30, 4), CFrame.new(0, 15, 115), C.SLATE, Enum.Material.Concrete)
	ArchKit.MakePart(L.primary, "LobbyWallW", Vector3.new(4, 12, 234), CFrame.new(-115, 6, 0), C.SLATE, Enum.Material.Concrete)
	ArchKit.MakePart(L.primary, "LobbyWallE", Vector3.new(4, 12, 234), CFrame.new(115, 6, 0), C.SLATE, Enum.Material.Concrete)
	ArchKit.MakePart(L.sub, "LobbyGlassW", Vector3.new(1.2, 20, 226), CFrame.new(-114.5, 22, 0), C.GLASS, Enum.Material.Glass, 0.55)
	ArchKit.MakePart(L.sub, "LobbyGlassE", Vector3.new(1.2, 20, 226), CFrame.new(114.5, 22, 0), C.GLASS, Enum.Material.Glass, 0.55)

	for _, px in { -110, 0, 110 } do
		for _, pz in { -110, 110 } do
			ArchKit.AddArchPillar(L, `LobbyCol_{px}_{pz}`, Vector3.new(px, 0, pz), 36, 6.2, C.CYAN)
		end
	end
	ArchKit.AddOverheadTruss(L, "DomeRibN", Vector3.new(0, 36, -34), 220, C.CYAN)
	ArchKit.AddOverheadTruss(L, "DomeRibS", Vector3.new(0, 36, 34), 220, C.GOLD)

	-- Dedicated Slide-Jump Training Ramp on West Flank
	local lobbyRamps: { BasePart } = {}
	ArchKit.AddSlideRamp(L, "LobbySlideRamp", Vector3.new(20, 9, 24), CFrame.new(-78, 4.5, 26), C.MINT, lobbyRamps)
	ArchKit.MakePart(L.sub, "LobbyRampDeck", Vector3.new(22, 9, 16), CFrame.new(-78, 4.5, 46), C.SLATE_MID, Enum.Material.Concrete)
	ArchKit.AddSign(ArchKit.MakePart(L.micro, "SlideArchSign", Vector3.new(18, 0.5, 0.5), CFrame.new(-78, 11.5, 14), C.MINT, Enum.Material.Neon, nil, false), "SLIDE-JUMP RAMP · C + SPACE", C.MINT, 2.2)

	-- 3 Championship Leaderboard Monoliths along East Promenade (Wins / Win Streak / Ranked ELO)
	local winsGui = buildLeaderboardMonolith(L, "LeaderboardWins", Vector3.new(88, 0, 10), "TOP CAREER WINS", C.CYAN)
	local streakGui = buildLeaderboardMonolith(L, "LeaderboardStreak", Vector3.new(88, 0, 32), "TOP WIN STREAKS", C.GOLD)
	local rankedGui = buildLeaderboardMonolith(L, "LeaderboardRanked", Vector3.new(88, 0, 54), "RANKED ELO LADDER", C.CORAL)
	local leaderboardGuis: LeaderboardGuis = {
		wins = winsGui,
		streak = streakGui,
		ranked = rankedGui,
	}

	-- 9 Physical Holo-Sport Duel & Mode Pads (2 Clean Promenade Rows, ALL tagged DuelPad!)
	local pads: { PadRef } = {}
	local padSpecs = {
		-- Front Row (Standard Competitive Duels: 1v1 Bot, 1v1, 2v2, 3v3, 4v4, 5v5)
		{ mode = "1v1_bot", teamSize = 1, isBotDuel = true, isLtm = false, isRanked = false, isArcade = false, pos = Vector3.new(-60, 0.45, -14), color = C.MINT, title = "1v1 BOT PRACTICE\nStep to Start" },
		{ mode = "1v1", teamSize = 1, isBotDuel = false, isLtm = false, isRanked = false, isArcade = false, pos = Vector3.new(-36, 0.45, -14), color = C.CYAN, title = "1v1 DUEL\n0 / 2" },
		{ mode = "2v2", teamSize = 2, isBotDuel = false, isLtm = false, isRanked = false, isArcade = false, pos = Vector3.new(-12, 0.45, -14), color = C.SKY, title = "2v2 DUEL\n0 / 4" },
		{ mode = "3v3", teamSize = 3, isBotDuel = false, isLtm = false, isRanked = false, isArcade = false, pos = Vector3.new(12, 0.45, -14), color = C.GOLD, title = "3v3 DUEL\n0 / 6" },
		{ mode = "4v4", teamSize = 4, isBotDuel = false, isLtm = false, isRanked = false, isArcade = false, pos = Vector3.new(36, 0.45, -14), color = C.AMBER, title = "4v4 SQUAD\n0 / 8" },
		{ mode = "5v5", teamSize = 5, isBotDuel = false, isLtm = false, isRanked = false, isArcade = false, pos = Vector3.new(60, 0.45, -14), color = C.CORAL, title = "5v5 PRO\n0 / 10" },
		-- Back Showcase Row (Ranked Competitive, Arcade TDM/FFA, Rotating LTM Event)
		{ mode = "ranked_1v1", teamSize = 1, isBotDuel = false, isLtm = false, isRanked = true, isArcade = false, pos = Vector3.new(-36, 0.45, -36), color = C.GOLD, title = "RANKED 1v1\nELO + Ban Phase" },
		{ mode = "arcade_tdm", teamSize = 4, isBotDuel = false, isLtm = false, isRanked = false, isArcade = true, pos = Vector3.new(0, 0.45, -36), color = C.VIOLET, title = "ARCADE TDM / FFA\n100 HP Respawn" },
		{ mode = "ltm_event", teamSize = 2, isBotDuel = false, isLtm = true, isRanked = false, isArcade = false, pos = Vector3.new(36, 0.45, -36), color = C.CORAL, title = "LTM EVENT\nGun Game · Spleef" },
	}
	for _, ps in padSpecs do
		local base = ArchKit.MakePart(L.sub, `PadBase_{ps.mode}`, Vector3.new(15.5, 0.9, 15.5), CFrame.new(ps.pos), C.SLATE, Enum.Material.Metal)
		base:SetAttribute("Mode", ps.mode)
		base:SetAttribute("TeamSize", ps.teamSize)
		base:SetAttribute("IsBotDuel", ps.isBotDuel)
		base:SetAttribute("IsLtm", ps.isLtm)
		base:SetAttribute("IsRanked", ps.isRanked)
		base:SetAttribute("IsArcade", ps.isArcade)
		CollectionService:AddTag(base, "DuelPad")

		for _, bx in { -7.0, 7.0 } do
			for _, bz in { -7.0, 7.0 } do
				ArchKit.MakePart(L.joinery, `PadBollard_{ps.mode}_{bx}_{bz}`, Vector3.new(1.1, 1.7, 1.1), CFrame.new(ps.pos + Vector3.new(bx, 0.6, bz)), C.TITANIUM, Enum.Material.Metal)
			end
		end
		local glow = ArchKit.MakePart(L.micro, `PadGlow_{ps.mode}`, Vector3.new(13.0, 0.25, 13.0), CFrame.new(ps.pos + Vector3.new(0, 0.48, 0)), ps.color, Enum.Material.Neon, 0.25, false)
		ArchKit.AttachPointLight(glow, ps.color, 1.0, 20)
		local lbl = ArchKit.AddSign(base, ps.title, ps.color, 6.6)

		table.insert(pads, {
			mode = ps.mode,
			teamSize = ps.teamSize,
			isBotDuel = ps.isBotDuel,
			isLtm = ps.isLtm,
			isRanked = ps.isRanked,
			isArcade = ps.isArcade,
			part = base :: BasePart,
			label = lbl,
		})
	end

	-- Upgraded Multi-Tier Shooting Range (4 live 150 HP Static & Patrolling Practice Bots)
	local rangeFolder = Instance.new("Folder")
	rangeFolder.Name = "ShootingRange"
	rangeFolder.Parent = lobby
	ArchKit.AddCoverBarricade(L, "RangeCounter", CFrame.new(0, 1.8, -58), Vector3.new(82, 3.6, 2.2), C.CYAN)
	local rangeSignBar = ArchKit.MakePart(L.micro, "RangeSignBar", Vector3.new(28, 0.45, 0.45), CFrame.new(0, 4.4, -58), C.CYAN, Enum.Material.Neon, nil, false)
	ArchKit.AddSign(rangeSignBar, "SHOOTING RANGE · TEST ALL 52 WEAPONS · 150 HP", C.CYAN, 2.8)

	for idx, dz in { -74, -88, -102 } do
		ArchKit.MakePart(L.micro, `RangeMarker_{idx}`, Vector3.new(74, 0.10, 0.55), CFrame.new(0, 0.05, dz), C.AMBER, Enum.Material.Neon, nil, false)
	end
	ArchKit.MakePart(L.sub, "RangeFarTier", Vector3.new(76, 3.2, 14), CFrame.new(0, 1.6, -104), C.SLATE_MID, Enum.Material.Concrete)

	local botNear = WorldBuilder.BuildPracticeBot(rangeFolder, CFrame.new(-26, 3.5, -74), "RangeBot_NearStatic")
	local botMidL = WorldBuilder.BuildPracticeBot(rangeFolder, CFrame.new(-10, 3.5, -88), "RangeBot_MidStrafe")
	botMidL:SetAttribute("PatrolRange", 14)
	botMidL:SetAttribute("PatrolSpeed", 9)

	local botMidR = WorldBuilder.BuildPracticeBot(rangeFolder, CFrame.new(24, 3.5, -78), "RangeBot_NearStrafe")
	botMidR:SetAttribute("PatrolRange", 12)
	botMidR:SetAttribute("PatrolSpeed", 11)

	local botFar = WorldBuilder.BuildPracticeBot(rangeFolder, CFrame.new(0, 6.7, -104), "RangeBot_FarSniper")

	return CFrame.new(0, 5, 34), pads, { botNear, botMidL, botMidR, botFar }, leaderboardGuis
end

-- ============================================================================
-- MASTER WORLD BUILD ENTRY POINT (LOBBY + ALL 18 COMPETITIVE MAPS + SPLEEF)
-- ============================================================================

function WorldBuilder.BuildAll(): WorldData
	local existing = Workspace:FindFirstChild("RisevalsWorld")
	if existing ~= nil then
		existing:Destroy()
	end

	local lightingEffects = WorldBuilder.ConfigureLighting()

	local world = Instance.new("Folder")
	world.Name = "RisevalsWorld"
	world.Parent = Workspace

	local lobbySpawn, pads, rangeBots, leaderboardGuis = buildLobby(world)

	local arenas: { [string]: ArenaRef } = {}
	for _, mapDef in MapRegistry.AllArenas do
		local built = MapsCore5.Build(world, mapDef)
			or MapsEasy.Build(world, mapDef)
			or MapsMedium.Build(world, mapDef)
			or MapsHard.Build(world, mapDef)
		if built ~= nil then
			arenas[mapDef.id] = built
		end
	end

	return {
		lobbySpawn = lobbySpawn,
		pads = pads,
		arenas = arenas,
		rangeBots = rangeBots,
		leaderboardGui = leaderboardGuis.wins,
		leaderboardGuis = leaderboardGuis,
		lightingEffects = lightingEffects,
	}
end

return table.freeze(WorldBuilder)
