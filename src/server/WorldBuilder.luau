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
local MapsBigAndExp = require(MapsFolder:WaitForChild("MapsBigAndExp"))
local MapHoloTower = require(MapsFolder:WaitForChild("MapHoloTower"))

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
	hum.BreakJointsOnDeath = false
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
-- 4-LAYER R15 HOLO-SPORT COMBAT BOT ARCHETYPES (RUSHER / MARKSMAN / TANK)
-- ============================================================================

function WorldBuilder.BuildBotArchetype(parent: Instance, spawnCf: CFrame, name: string, archetype: string): Model
	local normalized = if archetype == "Marksman" or archetype == "Tank" then archetype else "Rusher"
	local bot = Instance.new("Model")
	bot.Name = name

	local isTank = normalized == "Tank"
	local isMarksman = normalized == "Marksman"

	local primaryColor = if isTank then C.OBSIDIAN elseif isMarksman then C.SLATE_DARK else C.SLATE
	local armorColor = if isTank then C.GOLD elseif isMarksman then C.TITANIUM else C.CONCRETE
	local trimColor = if isTank then C.SLATE_MID elseif isMarksman then C.SLATE else C.TITANIUM
	local accentColor = if isTank then C.AMBER elseif isMarksman then C.MINT else C.CYAN

	local torsoW = if isTank then 2.65 elseif isMarksman then 2.15 else 2.25
	local torsoD = if isTank then 1.50 else 1.25

	-- L1: PrimaryFrame (Root Torso, Pelvis, Articulated Limbs & Head)
	local hrp = ArchKit.MakePart(bot, "HumanoidRootPart", Vector3.new(torsoW, 2.6, torsoD), spawnCf, primaryColor, Enum.Material.SmoothPlastic, nil, true)
	ArchKit.MakePart(bot, "PelvisBelt", Vector3.new(torsoW + 0.14, 0.55, torsoD + 0.14), spawnCf * CFrame.new(0, -1.05, 0), trimColor, Enum.Material.Metal, nil, false)
	ArchKit.MakePart(bot, "Head", Vector3.new(1.42, 1.42, 1.42), spawnCf * CFrame.new(0, 2.18, 0), if isTank then C.OBSIDIAN else armorColor, Enum.Material.SmoothPlastic, nil, true)

	local legSpread = if isTank then 0.68 else 0.56
	local legW = if isTank then 0.96 else 0.82
	local armSpread = torsoW * 0.5 + (if isTank then 0.72 else 0.52)
	for _, side in { -1, 1 } do
		local tag = if side < 0 then "L" else "R"
		ArchKit.MakePart(bot, `Leg{tag}`, Vector3.new(legW, 1.85, 0.94), spawnCf * CFrame.new(side * legSpread, -2.18, 0), primaryColor, Enum.Material.Metal, nil, false)
		ArchKit.MakePart(bot, `Boot{tag}`, Vector3.new(legW + 0.10, 0.45, 1.18), spawnCf * CFrame.new(side * legSpread, -3.12, -0.08), trimColor, Enum.Material.SmoothPlastic, nil, false)
		ArchKit.MakePart(bot, `UpperArm{tag}`, Vector3.new(0.76, 1.25, 0.80), spawnCf * CFrame.new(side * armSpread, 0.45, 0), primaryColor, Enum.Material.SmoothPlastic, nil, false)
		ArchKit.MakePart(bot, `Forearm{tag}`, Vector3.new(0.70, 1.10, 0.76), spawnCf * CFrame.new(side * armSpread, -0.58, -0.14) * CFrame.Angles(math.rad(14), 0, 0), armorColor, Enum.Material.Metal, nil, false)
		ArchKit.MakePart(bot, `KneeAccent{tag}`, Vector3.new(legW + 0.08, 0.24, 1.00), spawnCf * CFrame.new(side * legSpread, -2.06, -0.02), accentColor, Enum.Material.Neon, nil, false)
	end

	-- L2, L3 & L4: Archetype-Specific SubAssemblies, Mechanical Joinery & Luminous Micro-Details
	ArchKit.MakePart(bot, "TorsoArmor", Vector3.new(torsoW + 0.22, 2.05, torsoD + 0.18), spawnCf * CFrame.new(0, 0.18, 0), armorColor, Enum.Material.SmoothPlastic, nil, false)
	ArchKit.MakePart(bot, "ChestPlate", Vector3.new(torsoW - 0.30, 1.32, torsoD + 0.30), spawnCf * CFrame.new(0, 0.34, -0.04), trimColor, Enum.Material.Metal, nil, false)
	ArchKit.MakePart(bot, "HoloCore", Vector3.new(0.78, 0.78, torsoD + 0.38), spawnCf * CFrame.new(0, 0.36, -0.04), accentColor, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(bot, "HelmetCrown", Vector3.new(1.52, 0.42, 1.54), spawnCf * CFrame.new(0, 2.75, 0.02), primaryColor, Enum.Material.Metal, nil, false)

	if isTank then
		-- Wide heavy Obsidian/Gold pauldrons, armored gorget collar, Amber slit visor & glowing front energy buckler
		ArchKit.MakePart(bot, "GorgetCollar", Vector3.new(1.95, 0.45, 1.72), spawnCf * CFrame.new(0, 1.38, -0.05), C.GOLD, Enum.Material.Metal, nil, false)
		ArchKit.MakePart(bot, "HeavyChestSlope", Vector3.new(2.25, 1.15, 0.42), spawnCf * CFrame.new(0, 0.36, -0.82) * CFrame.Angles(math.rad(-14), 0, 0), C.OBSIDIAN, Enum.Material.Metal, nil, false)
		ArchKit.MakePart(bot, "Visor", Vector3.new(1.18, 0.24, 0.18), spawnCf * CFrame.new(0, 2.24, -0.71), C.AMBER, Enum.Material.Neon, nil, false)
		ArchKit.MakePart(bot, "HelmetCrest", Vector3.new(0.32, 0.38, 1.58), spawnCf * CFrame.new(0, 3.00, 0.02), C.GOLD, Enum.Material.Metal, nil, false)
		for _, side in { -1, 1 } do
			local tag = if side < 0 then "L" else "R"
			ArchKit.MakePart(bot, `TankPauldron{tag}`, Vector3.new(1.38, 1.18, 1.66), spawnCf * CFrame.new(side * 2.02, 0.96, 0) * CFrame.Angles(0, 0, math.rad(side * -12)), C.OBSIDIAN, Enum.Material.Metal, nil, false)
			ArchKit.MakePart(bot, `PauldronTrim{tag}`, Vector3.new(1.44, 0.26, 1.72), spawnCf * CFrame.new(side * 2.02, 1.24, 0) * CFrame.Angles(0, 0, math.rad(side * -12)), C.GOLD, Enum.Material.Metal, nil, false)
			ArchKit.MakePart(bot, `PauldronGlow{tag}`, Vector3.new(1.46, 0.14, 1.32), spawnCf * CFrame.new(side * 2.04, 0.88, 0) * CFrame.Angles(0, 0, math.rad(side * -12)), C.AMBER, Enum.Material.Neon, nil, false)
		end
		-- Cosmetic Front Energy Buckler mounted cleanly on Left Forearm (CanCollide = false)
		local bucklerCf = spawnCf * CFrame.new(-2.12, -0.42, -0.72) * CFrame.Angles(0, math.rad(22), 0)
		ArchKit.MakePart(bot, "BucklerFrame", Vector3.new(2.05, 2.45, 0.24), bucklerCf, C.OBSIDIAN, Enum.Material.Metal, nil, false)
		ArchKit.MakePart(bot, "BucklerGlass", Vector3.new(1.68, 2.05, 0.18), bucklerCf * CFrame.new(0, 0, -0.06), C.GLASS, Enum.Material.Glass, 0.38, false)
		ArchKit.MakePart(bot, "BucklerRimTop", Vector3.new(2.12, 0.18, 0.28), bucklerCf * CFrame.new(0, 1.24, -0.02), C.AMBER, Enum.Material.Neon, nil, false)
		ArchKit.MakePart(bot, "BucklerRimBot", Vector3.new(2.12, 0.18, 0.28), bucklerCf * CFrame.new(0, -1.24, -0.02), C.AMBER, Enum.Material.Neon, nil, false)
		ArchKit.MakePart(bot, "BucklerCore", Vector3.new(0.55, 0.85, 0.30), bucklerCf * CFrame.new(0, 0, -0.06), C.GOLD, Enum.Material.Neon, nil, false)
	elseif isMarksman then
		-- High-contrast Mint optic mono-visor, targeting rangefinder lens, long recon antenna array & dorsal stabilizer pack
		ArchKit.MakePart(bot, "Visor", Vector3.new(0.96, 0.30, 0.18), spawnCf * CFrame.new(0.10, 2.24, -0.72), C.MINT, Enum.Material.Neon, nil, false)
		ArchKit.MakePart(bot, "OpticLensPod", Vector3.new(0.46, 0.46, 0.42), spawnCf * CFrame.new(-0.34, 2.24, -0.78), C.SLATE, Enum.Material.Metal, nil, false)
		ArchKit.MakePart(bot, "OpticLensGlass", Vector3.new(0.30, 0.30, 0.14), spawnCf * CFrame.new(-0.34, 2.24, -0.96), C.MINT, Enum.Material.Neon, nil, false)
		-- Long Recon Antenna Array (2-stage mast + glowing Mint beacon tip)
		ArchKit.MakePart(bot, "AntennaMount", Vector3.new(0.28, 0.45, 0.32), spawnCf * CFrame.new(0.68, 2.65, 0.36), C.TITANIUM, Enum.Material.Metal, nil, false)
		ArchKit.MakePart(bot, "AntennaWhipLow", Vector3.new(0.10, 1.45, 0.10), spawnCf * CFrame.new(0.72, 3.55, 0.42), C.TITANIUM, Enum.Material.Metal, nil, false)
		ArchKit.MakePart(bot, "AntennaWhipTip", Vector3.new(0.14, 0.26, 0.14), spawnCf * CFrame.new(0.72, 4.38, 0.42), C.MINT, Enum.Material.Neon, nil, false)
		-- Dorsal Stabilizer Pack + Twin Recon Shoulder Pads
		ArchKit.MakePart(bot, "DorsalPack", Vector3.new(1.55, 1.85, 0.68), spawnCf * CFrame.new(0, 0.28, 0.96), C.SLATE, Enum.Material.Metal, nil, false)
		ArchKit.MakePart(bot, "DorsalFinL", Vector3.new(0.14, 1.35, 0.56), spawnCf * CFrame.new(-0.62, 0.62, 1.32) * CFrame.Angles(math.rad(-14), 0, 0), C.TITANIUM, Enum.Material.Metal, nil, false)
		ArchKit.MakePart(bot, "DorsalFinR", Vector3.new(0.14, 1.35, 0.56), spawnCf * CFrame.new(0.62, 0.62, 1.32) * CFrame.Angles(math.rad(-14), 0, 0), C.TITANIUM, Enum.Material.Metal, nil, false)
		ArchKit.MakePart(bot, "DorsalGlow", Vector3.new(0.95, 0.18, 0.16), spawnCf * CFrame.new(0, 0.42, 1.32), C.MINT, Enum.Material.Neon, nil, false)
		for _, side in { -1, 1 } do
			local tag = if side < 0 then "L" else "R"
			ArchKit.MakePart(bot, `ReconShoulder{tag}`, Vector3.new(0.84, 0.72, 1.24), spawnCf * CFrame.new(side * 1.56, 0.88, 0), C.TITANIUM, Enum.Material.Metal, nil, false)
		end
	else
		-- Rusher: Sleek Cyan visor, twin shoulder fin thrusters + glowing cyan nozzles & forearm aero-trim
		ArchKit.MakePart(bot, "Visor", Vector3.new(1.28, 0.34, 0.16), spawnCf * CFrame.new(0, 2.22, -0.71), C.CYAN, Enum.Material.Neon, nil, false)
		ArchKit.MakePart(bot, "HelmetFin", Vector3.new(0.18, 0.44, 1.15), spawnCf * CFrame.new(0, 3.04, 0.12) * CFrame.Angles(math.rad(-18), 0, 0), C.CONCRETE, Enum.Material.SmoothPlastic, nil, false)
		for _, side in { -1, 1 } do
			local tag = if side < 0 then "L" else "R"
			ArchKit.MakePart(bot, `Shoulder{tag}`, Vector3.new(0.88, 0.82, 1.32), spawnCf * CFrame.new(side * 1.58, 0.86, 0), C.TITANIUM, Enum.Material.Metal, nil, false)
			ArchKit.MakePart(bot, `ThrusterFin{tag}`, Vector3.new(0.24, 1.12, 0.86), spawnCf * CFrame.new(side * 1.66, 1.28, 0.38) * CFrame.Angles(math.rad(-26), 0, math.rad(side * -14)), C.CONCRETE, Enum.Material.SmoothPlastic, nil, false)
			ArchKit.MakePart(bot, `ThrusterNozzle{tag}`, Vector3.new(0.30, 0.24, 0.24), spawnCf * CFrame.new(side * 1.66, 0.92, 0.82), C.CYAN, Enum.Material.Neon, nil, false)
			ArchKit.MakePart(bot, `ForearmTrim{tag}`, Vector3.new(0.76, 0.18, 0.80), spawnCf * CFrame.new(side * armSpread, -0.72, -0.16) * CFrame.Angles(math.rad(14), 0, 0), C.CYAN, Enum.Material.Neon, nil, false)
		end
	end

	local hum = Instance.new("Humanoid")
	hum.MaxHealth = GameConfig.maxHp
	hum.Health = GameConfig.maxHp
	hum.BreakJointsOnDeath = false
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	hum.Parent = bot

	bot.PrimaryPart = hrp
	bot:SetAttribute("BotArchetype", normalized)
	bot:SetAttribute("IsCombatBot", true)
	bot:SetAttribute("IsPracticeBot", true)
	bot:SetAttribute("IsDuelBot", true)
	bot:SetAttribute("HomeCFrame", spawnCf)
	-- WHY: Tagging PracticeBot enables AoE explosions, Red Enemy Highlights & Aim Assist on 1v1 Duel/Tournament bots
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
	entries.Text = "1. Ready to Compete\n2. Step onto a Duel Pad!\n3. 55 Weapons · 29 Arenas"
	entries.TextColor3 = Color3.fromRGB(232, 240, 252)
	entries.TextSize = 28
	entries.TextXAlignment = Enum.TextXAlignment.Left
	entries.TextYAlignment = Enum.TextYAlignment.Top
	entries.Parent = bg

	sg.Parent = body
	return sg
end

-- ============================================================================
-- PRIVATE SERVER PRO CONSOLE PLINTH (4-LAYER HOLO TERMINAL NEAR SPAWN)
-- ============================================================================

local function buildPrivateServerConsole(L: ArchKit.ArchLayers): BasePart
	local origin = CFrame.lookAt(Vector3.new(-26, 0, 32), Vector3.new(0, 0, 34))

	-- PrimaryFrame: Stepped plinth, structural column & angled display chassis
	local plinth = ArchKit.MakePart(L.primary, "PrivateServerTerminal", Vector3.new(6.4, 0.70, 5.2), origin * CFrame.new(0, 0.35, 0), C.SLATE, Enum.Material.Metal)
	plinth:SetAttribute("TerminalType", "PrivateServerPro")
	CollectionService:AddTag(plinth, "PrivateServerTerminal")

	ArchKit.MakePart(L.primary, "PSConsolePedestal", Vector3.new(4.4, 0.45, 3.6), origin * CFrame.new(0, 0.925, 0), C.SLATE_MID, Enum.Material.SmoothPlastic)
	ArchKit.MakePart(L.primary, "PSConsoleColumn", Vector3.new(1.9, 2.8, 1.6), origin * CFrame.new(0, 2.55, 0.20), C.SLATE_DARK, Enum.Material.Metal)

	local screenCf = origin * CFrame.new(0, 4.75, -0.15) * CFrame.Angles(math.rad(-22), 0, 0)
	local screenBody = ArchKit.MakePart(L.primary, "PSConsoleScreen", Vector3.new(5.4, 3.1, 0.45), screenCf, C.SLATE_DARK, Enum.Material.SmoothPlastic)

	-- StructuralSubAssemblies: Tactile angled control deck, smoked glass wings & cooling fins
	local deckCf = origin * CFrame.new(0, 3.35, -1.05) * CFrame.Angles(math.rad(-14), 0, 0)
	ArchKit.MakePart(L.sub, "PSConsoleDeck", Vector3.new(4.2, 0.28, 1.55), deckCf, C.SLATE_MID, Enum.Material.Metal)
	ArchKit.MakePart(L.sub, "PSConsoleWingL", Vector3.new(0.18, 2.6, 1.15), origin * CFrame.new(-2.95, 4.65, -0.35), C.GLASS, Enum.Material.Glass, 0.45, false)
	ArchKit.MakePart(L.sub, "PSConsoleWingR", Vector3.new(0.18, 2.6, 1.15), origin * CFrame.new(2.95, 4.65, -0.35), C.GLASS, Enum.Material.Glass, 0.45, false)
	ArchKit.MakePart(L.sub, "PSConsoleRadiator", Vector3.new(2.8, 2.1, 0.35), screenCf * CFrame.new(0, 0, 0.36), C.TITANIUM, Enum.Material.Metal, nil, false)

	-- MechanicalJoinery: Anchor bolts, yoke brackets & screen perimeter bezel rails
	for _, bx in { -2.7, 2.7 } do
		for _, bz in { -2.1, 2.1 } do
			ArchKit.MakePart(L.joinery, `PSConsoleBolt_{bx}_{bz}`, Vector3.new(0.32, 0.22, 0.32), origin * CFrame.new(bx, 0.78, bz), C.TITANIUM, Enum.Material.Metal, nil, false)
		end
	end
	for _, yx in { -1.35, 1.35 } do
		ArchKit.MakePart(L.joinery, `PSConsoleYoke_{yx}`, Vector3.new(0.34, 1.5, 0.85), origin * CFrame.new(yx, 3.75, 0.20), C.TITANIUM, Enum.Material.Metal, nil, false)
	end
	ArchKit.MakePart(L.joinery, "PSBezelTop", Vector3.new(5.7, 0.20, 0.56), screenCf * CFrame.new(0, 1.62, 0), C.TITANIUM, Enum.Material.Metal, nil, false)
	ArchKit.MakePart(L.joinery, "PSBezelBot", Vector3.new(5.7, 0.20, 0.56), screenCf * CFrame.new(0, -1.62, 0), C.TITANIUM, Enum.Material.Metal, nil, false)
	ArchKit.MakePart(L.joinery, "PSBezelL", Vector3.new(0.20, 3.1, 0.56), screenCf * CFrame.new(-2.75, 0, 0), C.TITANIUM, Enum.Material.Metal, nil, false)
	ArchKit.MakePart(L.joinery, "PSBezelR", Vector3.new(0.20, 3.1, 0.56), screenCf * CFrame.new(2.75, 0, 0), C.TITANIUM, Enum.Material.Metal, nil, false)

	-- SurfaceMicroDetails: Floor halo trim, neon LED strips, keypad glows & crisp UI readout
	ArchKit.MakePart(L.micro, "PSFloorHalo", Vector3.new(6.8, 0.12, 5.6), origin * CFrame.new(0, 0.06, 0), C.CYAN, Enum.Material.Neon, nil, false)
	local ledTop = ArchKit.MakePart(L.micro, "PSLedTop", Vector3.new(5.1, 0.10, 0.14), screenCf * CFrame.new(0, 1.76, -0.18), C.CYAN, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(L.micro, "PSLedBot", Vector3.new(5.1, 0.08, 0.14), screenCf * CFrame.new(0, -1.76, -0.18), C.SKY, Enum.Material.Neon, nil, false)
	for idx, kx in { -1.2, 0, 1.2 } do
		ArchKit.MakePart(L.micro, `PSKeyTile_{idx}`, Vector3.new(0.85, 0.06, 0.52), deckCf * CFrame.new(kx, 0.16, -0.10), if idx == 2 then C.CYAN else C.SKY, Enum.Material.Neon, nil, false)
	end
	ArchKit.AttachPointLight(ledTop, C.CYAN, 0.9, 18)
	ArchKit.AddSign(plinth, "PRIVATE SERVER PRO · Press P", C.CYAN, 7.6)

	local sg = Instance.new("SurfaceGui")
	sg.Name = "PrivateServerScreenGui"
	sg.Face = Enum.NormalId.Front
	sg.CanvasSize = Vector2.new(640, 360)
	sg.LightInfluence = 0.12

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = C.SLATE_DARK
	bg.BorderSizePixel = 0
	bg.Parent = sg

	local accentBar = Instance.new("Frame")
	accentBar.Size = UDim2.new(1, 0, 0, 10)
	accentBar.BackgroundColor3 = C.CYAN
	accentBar.BorderSizePixel = 0
	accentBar.Parent = bg

	local heading = Instance.new("TextLabel")
	heading.Size = UDim2.new(1, -32, 0, 90)
	heading.Position = UDim2.fromOffset(16, 26)
	heading.BackgroundTransparency = 1
	heading.Font = Enum.Font.GothamBlack
	heading.Text = "PRIVATE SERVER PRO"
	heading.TextColor3 = C.CYAN
	heading.TextScaled = true
	heading.Parent = bg

	local body = Instance.new("TextLabel")
	body.Size = UDim2.new(1, -40, 1, -138)
	body.Position = UDim2.fromOffset(20, 122)
	body.BackgroundTransparency = 1
	body.Font = Enum.Font.GothamBold
	body.Text = "CUSTOM HP · GRAVITY · SPEED\nINFINITE AMMO · BIG HEAD MODE\nPRESS [P] TO CONFIGURE"
	body.TextColor3 = Color3.fromRGB(232, 240, 252)
	body.TextSize = 26
	body.TextWrapped = true
	body.Parent = bg

	sg.Parent = screenBody
	return plinth :: BasePart
end

-- ============================================================================
-- VIP HOLO ARCHWAY & SOLAR GOLD AURA PODIUM (EAST PROMENADE BY LEADERBOARDS)
-- ============================================================================

local function buildVipLoungeArch(L: ArchKit.ArchLayers): ()
	local center = Vector3.new(66, 0, 32)

	-- PrimaryFrame: 2-tier VIP Aura Podium, twin grand archway piers & spanning lintel
	ArchKit.MakePart(L.primary, "VipPodiumBase", Vector3.new(16.4, 0.65, 18.4), CFrame.new(center + Vector3.new(0, 0.325, 0)), C.SLATE, Enum.Material.Metal)
	local podiumCrown = ArchKit.MakePart(L.primary, "VipAuraPodium", Vector3.new(12.8, 0.45, 13.6), CFrame.new(center + Vector3.new(0, 0.875, 0)), C.MARBLE, Enum.Material.Marble)
	CollectionService:AddTag(podiumCrown, "VipLoungePodium")

	for _, side in { -1, 1 } do
		local pz = center.Z + side * 8.2
		ArchKit.MakePart(L.primary, `VipArchPier_{side}`, Vector3.new(3.2, 16.5, 3.2), CFrame.new(center.X, 8.8, pz), C.SLATE, Enum.Material.SmoothPlastic)
		ArchKit.MakePart(L.sub, `VipPierPlinth_{side}`, Vector3.new(4.2, 1.8, 4.2), CFrame.new(center.X, 1.55, pz), C.SLATE_MID, Enum.Material.Metal)
		ArchKit.MakePart(L.sub, `VipPierCapital_{side}`, Vector3.new(4.4, 1.4, 4.4), CFrame.new(center.X, 16.0, pz), C.CONCRETE, Enum.Material.SmoothPlastic)
		-- MechanicalJoinery: Collar straps & diagonal soffit knee-braces
		ArchKit.MakePart(L.joinery, `VipCollarLow_{side}`, Vector3.new(3.5, 0.32, 3.5), CFrame.new(center.X, 6.5, pz), C.TITANIUM, Enum.Material.Metal, nil, false)
		ArchKit.MakePart(L.joinery, `VipCollarHigh_{side}`, Vector3.new(3.5, 0.32, 3.5), CFrame.new(center.X, 11.8, pz), C.TITANIUM, Enum.Material.Metal, nil, false)
		ArchKit.MakePart(
			L.joinery,
			`VipSoffitBrace_{side}`,
			Vector3.new(1.2, 0.55, 4.0),
			CFrame.new(center.X, 14.9, center.Z + side * 5.8) * CFrame.Angles(math.rad(side * 42), 0, 0),
			C.TITANIUM,
			Enum.Material.Metal,
			nil,
			false
		)
		-- SurfaceMicroDetails: Vertical Solar Gold light inlays on inner & west pier faces
		ArchKit.MakePart(L.micro, `VipPierGlowW_{side}`, Vector3.new(0.20, 12.8, 0.24), CFrame.new(center.X - 1.62, 8.8, pz), C.GOLD, Enum.Material.Neon, nil, false)
		ArchKit.MakePart(L.micro, `VipPierGlowIn_{side}`, Vector3.new(0.24, 12.8, 0.20), CFrame.new(center.X, 8.8, pz - side * 1.62), C.GOLD, Enum.Material.Neon, nil, false)
	end

	ArchKit.MakePart(L.primary, "VipArchLintel", Vector3.new(4.2, 2.4, 20.6), CFrame.new(center.X, 17.6, center.Z), C.CONCRETE, Enum.Material.SmoothPlastic)
	ArchKit.MakePart(L.sub, "VipArchCrownFrieze", Vector3.new(4.8, 1.0, 21.8), CFrame.new(center.X, 19.25, center.Z), C.TITANIUM, Enum.Material.Metal)
	local keystone = ArchKit.MakePart(L.sub, "VipArchKeystone", Vector3.new(3.6, 2.1, 5.4), CFrame.new(center.X, 20.2, center.Z), C.SLATE_DARK, Enum.Material.Metal)

	-- Approach steps & flanking smoked glass privacy rails
	for _, sx in { -8.6, 8.6 } do
		ArchKit.MakePart(L.sub, `VipStep_{sx}`, Vector3.new(1.6, 0.34, 10.6), CFrame.new(center.X + sx, 0.17, center.Z), C.SLATE_MID, Enum.Material.Concrete)
	end
	for _, gx in { -5.4, 5.4 } do
		for _, gz in { -6.0, 6.0 } do
			ArchKit.MakePart(L.sub, `VipGlassFin_{gx}_{gz}`, Vector3.new(2.8, 2.4, 0.20), CFrame.new(center.X + gx, 2.3, center.Z + gz), C.GLASS, Enum.Material.Glass, 0.45, false)
			ArchKit.MakePart(L.joinery, `VipAnchorCap_{gx}_{gz}`, Vector3.new(0.65, 0.22, 0.65), CFrame.new(center.X + gx * 1.38, 0.72, center.Z + gz * 1.42), C.TITANIUM, Enum.Material.Metal, nil, false)
		end
	end

	-- SurfaceMicroDetails: Solar Gold floor halo collar, central diamond crest, overhead soffit bar & warm aura light
	ArchKit.MakePart(L.micro, "VipFloorHalo", Vector3.new(13.5, 0.14, 14.3), CFrame.new(center + Vector3.new(0, 0.72, 0)), C.GOLD, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(L.micro, "VipCenterCrest", Vector3.new(5.4, 0.08, 5.4), CFrame.new(center + Vector3.new(0, 1.14, 0)) * CFrame.Angles(0, math.rad(45), 0), C.GOLD, Enum.Material.Neon, 0.15, false)
	ArchKit.MakePart(L.micro, "VipKeystoneGlow", Vector3.new(3.8, 0.22, 4.8), CFrame.new(center.X, 21.32, center.Z), C.GOLD, Enum.Material.Neon, nil, false)
	local soffitGlow = ArchKit.MakePart(L.micro, "VipSoffitBar", Vector3.new(1.2, 0.22, 13.4), CFrame.new(center.X, 16.32, center.Z), C.GOLD, Enum.Material.Neon, nil, false)
	ArchKit.AttachPointLight(soffitGlow, C.GOLD, 1.35, 30)
	ArchKit.AddSign(keystone, "VIP HOLO LOUNGE · 149 R$ · +20% COINS & XP", C.GOLD, 3.0)
end

-- ============================================================================
-- INTERACTIVE HOLO AIM-TRAINER ARENA + FREE 52-WEAPON TRIAL ZONE
-- ============================================================================

local function buildAimTrainerArena(
	L: ArchKit.ArchLayers,
	rangeFolder: Folder
): (BasePart, BasePart, TextLabel)
	-- Invisible non-colliding TrainingZone covering entrance lane + full Shooting Range (Z in [-112, -45])
	local trainingZone = Instance.new("Part")
	trainingZone.Name = "TrainingZone"
	trainingZone.Size = Vector3.new(104, 26, 67)
	trainingZone.CFrame = CFrame.new(0, 13, -78.5)
	trainingZone.Transparency = 1
	trainingZone.CanCollide = false
	trainingZone.CanQuery = false
	trainingZone.CanTouch = false
	trainingZone.Anchored = true
	trainingZone.CastShadow = false
	CollectionService:AddTag(trainingZone, "TrainingZone")
	trainingZone.Parent = rangeFolder

	-- Visual floor threshold & flanking entry pylons marking Free 52-Weapon Trial boundary
	ArchKit.MakePart(L.micro, "TrainingZoneThreshold", Vector3.new(96, 0.10, 0.55), CFrame.new(0, 0.05, -45), C.MINT, Enum.Material.Neon, nil, false)
	for _, px in { -48, 48 } do
		ArchKit.MakePart(L.sub, `TrainingEntryPylon_{px}`, Vector3.new(2.0, 6.4, 2.0), CFrame.new(px, 3.2, -45), C.SLATE, Enum.Material.Metal)
		ArchKit.MakePart(L.joinery, `TrainingEntryCap_{px}`, Vector3.new(2.4, 0.45, 2.4), CFrame.new(px, 6.6, -45), C.TITANIUM, Enum.Material.Metal, nil, false)
		ArchKit.MakePart(L.micro, `TrainingEntryGlow_{px}`, Vector3.new(2.15, 4.6, 0.24), CFrame.new(px, 3.4, -44.0), C.MINT, Enum.Material.Neon, nil, false)
	end

	-- 3 Physical 4-Layer Aim-Trainer Mode Pads at Shooting Range Entrance (Gridshot / Tracking / Headshot)
	local aimPadSpecs = {
		{ name = "AimPad_Gridshot", drillMode = "Gridshot", pos = Vector3.new(-18, 0.35, -51.5), color = C.CYAN, title = "GRIDSHOT 30s\nStep to Start" },
		{ name = "AimPad_Tracking", drillMode = "Tracking", pos = Vector3.new(0, 0.35, -51.5), color = C.MINT, title = "TRACKING 30s\nStep to Start" },
		{ name = "AimPad_Headshot", drillMode = "Headshot", pos = Vector3.new(18, 0.35, -51.5), color = C.AMBER, title = "HEADSHOT 30s\nStep to Start" },
	}
	for _, spec in aimPadSpecs do
		local padBase = ArchKit.MakePart(L.sub, spec.name, Vector3.new(9.6, 0.70, 7.6), CFrame.new(spec.pos), C.SLATE, Enum.Material.Metal)
		padBase:SetAttribute("DrillMode", spec.drillMode)
		CollectionService:AddTag(padBase, "AimTrainerPad")

		ArchKit.MakePart(L.sub, `{spec.name}_Deck`, Vector3.new(8.6, 0.16, 6.6), CFrame.new(spec.pos + Vector3.new(0, 0.36, 0)), C.CONCRETE, Enum.Material.SmoothPlastic, nil, false)
		for _, bx in { -4.4, 4.4 } do
			for _, bz in { -3.4, 3.4 } do
				ArchKit.MakePart(L.joinery, `{spec.name}_Pin_{bx}_{bz}`, Vector3.new(0.65, 0.95, 0.65), CFrame.new(spec.pos + Vector3.new(bx, 0.20, bz)), C.TITANIUM, Enum.Material.Metal, nil, false)
			end
		end
		local padGlow = ArchKit.MakePart(L.micro, `{spec.name}_Glow`, Vector3.new(7.8, 0.14, 5.8), CFrame.new(spec.pos + Vector3.new(0, 0.45, 0)), spec.color, Enum.Material.Neon, 0.22, false)
		ArchKit.AttachPointLight(padGlow, spec.color, 0.85, 14)
		ArchKit.AddSign(padBase, spec.title, spec.color, 4.6)
	end

	-- 4-Layer Architectural Aim-Trainer Backwall Frame (flush against North Wall at Z = -112.2)
	ArchKit.MakePart(L.primary, "AimBackwallPanel", Vector3.new(56, 20.4, 1.4), CFrame.new(0, 12.6, -112.2), C.SLATE_DARK, Enum.Material.SmoothPlastic)
	for _, wx in { -29.6, 29.6 } do
		ArchKit.MakePart(L.primary, `AimBackwallPier_{wx}`, Vector3.new(3.2, 22.8, 3.4), CFrame.new(wx, 12.6, -111.5), C.SLATE, Enum.Material.Concrete)
		ArchKit.MakePart(L.joinery, `AimBackwallTrim_{wx}`, Vector3.new(0.35, 22.2, 3.7), CFrame.new(wx, 12.6, -111.5), C.TITANIUM, Enum.Material.Metal, nil, false)
	end
	ArchKit.MakePart(L.sub, "AimBackwallRailTop", Vector3.new(58, 1.2, 2.4), CFrame.new(0, 22.8, -111.4), C.TITANIUM, Enum.Material.Metal)
	ArchKit.MakePart(L.sub, "AimBackwallRailBot", Vector3.new(58, 1.2, 2.4), CFrame.new(0, 2.4, -111.4), C.TITANIUM, Enum.Material.Metal)
	ArchKit.MakePart(L.sub, "AimBackwallHood", Vector3.new(58, 0.85, 4.4), CFrame.new(0, 23.6, -109.7), C.SLATE_MID, Enum.Material.Metal)
	for _, mx in { -16, 0, 16 } do
		ArchKit.MakePart(L.sub, `AimGridMullion_{mx}`, Vector3.new(0.42, 19.2, 0.42), CFrame.new(mx, 12.6, -111.35), C.SLATE_MID, Enum.Material.Metal, nil, false)
	end
	ArchKit.MakePart(L.joinery, "AimGridHorizBar", Vector3.new(54.8, 0.36, 0.36), CFrame.new(0, 12.6, -111.35), C.TITANIUM, Enum.Material.Metal, nil, false)
	for _, gx in { -27.2, 27.2 } do
		for _, gy in { 3.5, 21.7 } do
			ArchKit.MakePart(L.joinery, `AimGusset_{gx}_{gy}`, Vector3.new(1.8, 1.8, 1.6), CFrame.new(gx, gy, -111.2), C.TITANIUM, Enum.Material.Metal, nil, false)
		end
	end
	-- SurfaceMicroDetails: Calibrated 48x18 Holo-Cyan target-zone perimeter & overhead wash light
	ArchKit.MakePart(L.micro, "AimFrameTop", Vector3.new(48.6, 0.22, 0.22), CFrame.new(0, 21.8, -111.02), C.CYAN, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(L.micro, "AimFrameBot", Vector3.new(48.6, 0.22, 0.22), CFrame.new(0, 3.8, -111.02), C.CYAN, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(L.micro, "AimFrameL", Vector3.new(0.22, 18.2, 0.22), CFrame.new(-24.2, 12.8, -111.02), C.CYAN, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(L.micro, "AimFrameR", Vector3.new(0.22, 18.2, 0.22), CFrame.new(24.2, 12.8, -111.02), C.CYAN, Enum.Material.Neon, nil, false)
	local hoodWash = ArchKit.MakePart(L.micro, "AimHoodLight", Vector3.new(42, 0.20, 0.45), CFrame.new(0, 23.1, -108.4), C.CYAN, Enum.Material.Neon, nil, false)
	ArchKit.AttachPointLight(hoodWash, C.CYAN, 0.95, 36)

	-- Invisible non-colliding AimTrainerBounds volume (48 x 18 x 14 studs facing player lane)
	local aimTrainerBounds = Instance.new("Part")
	aimTrainerBounds.Name = "AimTrainerBounds"
	aimTrainerBounds.Size = Vector3.new(48, 18, 14)
	aimTrainerBounds.CFrame = CFrame.new(0, 13.0, -96.0)
	aimTrainerBounds.Transparency = 1
	aimTrainerBounds.CanCollide = false
	aimTrainerBounds.CanQuery = false
	aimTrainerBounds.CanTouch = false
	aimTrainerBounds.Anchored = true
	aimTrainerBounds.CastShadow = false
	CollectionService:AddTag(aimTrainerBounds, "AimTrainerBounds")
	aimTrainerBounds.Parent = rangeFolder

	-- 4-Layer Overhead Live Aim-Trainer Scoreboard Display facing player lane (+Z = NormalId.Back)
	local boardChassis = ArchKit.MakePart(L.primary, "AimScoreboardBody", Vector3.new(36, 5.4, 1.5), CFrame.new(0, 26.8, -110.2), C.SLATE_DARK, Enum.Material.SmoothPlastic)
	ArchKit.MakePart(L.joinery, "AimScoreClampL", Vector3.new(1.2, 6.0, 2.1), CFrame.new(-18.6, 26.8, -110.2), C.TITANIUM, Enum.Material.Metal, nil, false)
	ArchKit.MakePart(L.joinery, "AimScoreClampR", Vector3.new(1.2, 6.0, 2.1), CFrame.new(18.6, 26.8, -110.2), C.TITANIUM, Enum.Material.Metal, nil, false)
	ArchKit.MakePart(L.sub, "AimScoreCrown", Vector3.new(38.4, 0.75, 2.2), CFrame.new(0, 29.85, -110.2), C.CONCRETE, Enum.Material.SmoothPlastic, nil, false)
	local boardGlow = ArchKit.MakePart(L.micro, "AimScoreGlow", Vector3.new(36.4, 0.24, 0.32), CFrame.new(0, 30.35, -109.5), C.CYAN, Enum.Material.Neon, nil, false)
	ArchKit.AttachPointLight(boardGlow, C.CYAN, 0.85, 22)

	local scoreGui = Instance.new("SurfaceGui")
	scoreGui.Name = "AimTrainerScoreGui"
	scoreGui.Face = Enum.NormalId.Back
	scoreGui.CanvasSize = Vector2.new(1280, 220)
	scoreGui.LightInfluence = 0.12

	local scoreBg = Instance.new("Frame")
	scoreBg.Size = UDim2.fromScale(1, 1)
	scoreBg.BackgroundColor3 = C.SLATE_DARK
	scoreBg.BorderSizePixel = 0
	scoreBg.Parent = scoreGui

	local scoreStripe = Instance.new("Frame")
	scoreStripe.Size = UDim2.new(1, 0, 0, 8)
	scoreStripe.BackgroundColor3 = C.CYAN
	scoreStripe.BorderSizePixel = 0
	scoreStripe.Parent = scoreBg

	local scoreLabel = Instance.new("TextLabel")
	scoreLabel.Name = "ScoreReadout"
	scoreLabel.Size = UDim2.new(1, -48, 1, -28)
	scoreLabel.Position = UDim2.fromOffset(24, 18)
	scoreLabel.BackgroundTransparency = 1
	scoreLabel.Font = Enum.Font.GothamBlack
	scoreLabel.Text = "AIM TRAINER READY · STEP ON GRIDSHOT / TRACKING / HEADSHOT\nFREE 55-WEAPON TRIAL ACTIVE INSIDE RANGE"
	scoreLabel.TextColor3 = Color3.fromRGB(236, 244, 255)
	scoreLabel.TextScaled = true
	scoreLabel.Parent = scoreBg

	scoreGui.Parent = boardChassis
	return trainingZone :: BasePart, aimTrainerBounds :: BasePart, scoreLabel
end

-- ============================================================================
-- WAVE-7: HOLO-ESPORTS BROADCAST STAGE, 3-STEP PODIUM & 8-PLAYER TOURNAMENT PAD
-- ============================================================================

local function addSurfacePlaque(
	part: BasePart,
	name: string,
	face: Enum.NormalId,
	canvas: Vector2,
	title: string,
	subtitle: string,
	accent: Color3
): SurfaceGui
	local sg = Instance.new("SurfaceGui")
	sg.Name = name
	sg.Face = face
	sg.CanvasSize = canvas
	sg.LightInfluence = 0.14

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = C.SLATE_DARK
	bg.BorderSizePixel = 0
	bg.Parent = sg

	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(1, 0, 0, 8)
	bar.BackgroundColor3 = accent
	bar.BorderSizePixel = 0
	bar.Parent = bg

	local heading = Instance.new("TextLabel")
	heading.Name = "Header"
	heading.Size = UDim2.new(1, -28, 0.56, 0)
	heading.Position = UDim2.fromOffset(14, 14)
	heading.BackgroundTransparency = 1
	heading.Font = Enum.Font.GothamBlack
	heading.Text = title
	heading.TextColor3 = accent
	heading.TextScaled = true
	heading.Parent = bg

	local sub = Instance.new("TextLabel")
	sub.Name = "Subtext"
	sub.Size = UDim2.new(1, -28, 0.34, 0)
	sub.Position = UDim2.new(0, 14, 0.60, 0)
	sub.BackgroundTransparency = 1
	sub.Font = Enum.Font.GothamBold
	sub.Text = subtitle
	sub.TextColor3 = Color3.fromRGB(232, 240, 252)
	sub.TextScaled = true
	sub.Parent = bg

	sg.Parent = part
	return sg
end

local function buildTournamentStage(L: ArchKit.ArchLayers): BasePart
	local stageCf = CFrame.new(0, 0, 80)

	-- L1: PrimaryFrame (44x24 Championship Stage Deck facing North -Z + Rear Broadcast Wall)
	ArchKit.MakePart(L.primary, "StageDeckBase", Vector3.new(44, 1.4, 24), stageCf * CFrame.new(0, 0.7, 0), C.SLATE, Enum.Material.Concrete)
	ArchKit.MakePart(L.primary, "StageDeckCrown", Vector3.new(42.4, 0.6, 22.4), stageCf * CFrame.new(0, 1.7, 0), C.MARBLE, Enum.Material.Marble)
	ArchKit.MakePart(L.primary, "StageBackdropWall", Vector3.new(38, 17.0, 2.2), stageCf * CFrame.new(0, 10.5, 10.6), C.SLATE_DARK, Enum.Material.SmoothPlastic)

	-- L2: StructuralSubAssemblies (Front Approach Steps, Twin Gantry Trusses, Overhead Broadcast Header, 3-Step Podium)
	ArchKit.MakePart(L.sub, "StageStepLow", Vector3.new(22, 0.65, 1.4), stageCf * CFrame.new(0, 0.325, -12.7), C.SLATE_MID, Enum.Material.Concrete)
	ArchKit.MakePart(L.sub, "StageStepHigh", Vector3.new(22, 1.30, 1.2), stageCf * CFrame.new(0, 0.65, -11.9), C.CONCRETE_MID, Enum.Material.SmoothPlastic)

	for _, side in { -1, 1 } do
		local gx = side * 21.4
		ArchKit.MakePart(L.sub, `StageGantryTower_{side}`, Vector3.new(2.8, 22.0, 3.2), stageCf * CFrame.new(gx, 11.0, 8.6), C.SLATE, Enum.Material.Metal)
		ArchKit.MakePart(L.joinery, `StageGantryPlinth_{side}`, Vector3.new(3.8, 1.8, 4.2), stageCf * CFrame.new(gx, 0.9, 8.6), C.TITANIUM, Enum.Material.Metal)
		ArchKit.MakePart(L.joinery, `StageGantryRib_{side}`, Vector3.new(0.45, 20.6, 3.6), stageCf * CFrame.new(gx - side * 1.45, 11.2, 8.6), C.TITANIUM, Enum.Material.Metal, nil, false)
		ArchKit.MakePart(L.micro, `StageTowerGlow_{side}`, Vector3.new(0.28, 18.2, 0.28), stageCf * CFrame.new(gx - side * 1.48, 11.2, 6.95), if side < 0 then C.CYAN else C.GOLD, Enum.Material.Neon, nil, false)
	end

	local gantryHeader = ArchKit.MakePart(L.primary, "StageBroadcastHeader", Vector3.new(44.8, 4.2, 2.8), stageCf * CFrame.new(0, 22.4, 8.2), C.SLATE_DARK, Enum.Material.SmoothPlastic)
	ArchKit.MakePart(L.joinery, "StageHeaderCrown", Vector3.new(46.2, 0.85, 3.4), stageCf * CFrame.new(0, 24.85, 8.2), C.TITANIUM, Enum.Material.Metal)
	ArchKit.MakePart(L.micro, "StageHeaderGlowTop", Vector3.new(44.0, 0.24, 0.35), stageCf * CFrame.new(0, 25.4, 6.7), C.GOLD, Enum.Material.Neon, nil, false)
	addSurfacePlaque(
		gantryHeader,
		"StageBroadcastGui",
		Enum.NormalId.Front,
		Vector2.new(1280, 220),
		"RISEVALS CHAMPIONSHIP STAGE",
		"8-PLAYER KNOCKOUT TOURNAMENT · LIVE ARENA BRACKET",
		C.GOLD
	)

	-- Overhead Spotlight Rig illuminating the 3-Step Championship Podium
	ArchKit.MakePart(L.joinery, "StageSpotTruss", Vector3.new(34.0, 0.8, 1.2), stageCf * CFrame.new(0, 19.6, -2.5), C.TITANIUM, Enum.Material.Metal, nil, false)
	for _, sx in { -10, 0, 10 } do
		ArchKit.MakePart(L.joinery, `StageSpotArm_{sx}`, Vector3.new(0.65, 0.65, 10.5), stageCf * CFrame.new(sx, 20.0, 2.8), C.SLATE_MID, Enum.Material.Metal, nil, false)
		local spotCan = ArchKit.MakePart(L.sub, `StageSpotCan_{sx}`, Vector3.new(1.8, 1.2, 1.8), stageCf * CFrame.new(sx, 18.8, -2.5) * CFrame.Angles(math.rad(14), 0, 0), C.SLATE_DARK, Enum.Material.Metal, nil, false)
		local lensCol = if sx == 0 then C.GOLD elseif sx < 0 then C.CYAN else C.CORAL
		local spotLens = ArchKit.MakePart(L.micro, `StageSpotLens_{sx}`, Vector3.new(1.3, 0.2, 1.3), spotCan.CFrame * CFrame.new(0, -0.62, 0), lensCol, Enum.Material.Neon, nil, false)
		ArchKit.AttachSurfaceLight(spotLens, Enum.NormalId.Bottom, lensCol, 1.65, 42)
	end

	-- 3-Step Championship Podium (1st Gold Center, 2nd Cyan West, 3rd Coral East)
	local podiumSpecs = {
		{ name = "Podium_1st", x = 0, z = -1.0, w = 8.4, h = 3.6, d = 7.2, color = C.GOLD, rank = "1ST", sub = "CHAMPION" },
		{ name = "Podium_2nd", x = -8.6, z = 0.4, w = 7.4, h = 2.6, d = 6.6, color = C.CYAN, rank = "2ND", sub = "FINALIST" },
		{ name = "Podium_3rd", x = 8.6, z = 0.4, w = 7.4, h = 1.8, d = 6.6, color = C.CORAL, rank = "3RD", sub = "SEMI-FINALIST" },
	}
	for _, ps in podiumSpecs do
		local baseY = 2.0
		local block = ArchKit.MakePart(L.primary, ps.name, Vector3.new(ps.w, ps.h, ps.d), stageCf * CFrame.new(ps.x, baseY + ps.h * 0.5, ps.z), C.SLATE, Enum.Material.SmoothPlastic)
		ArchKit.MakePart(L.sub, `{ps.name}_TopDeck`, Vector3.new(ps.w + 0.35, 0.28, ps.d + 0.35), stageCf * CFrame.new(ps.x, baseY + ps.h + 0.14, ps.z), C.MARBLE, Enum.Material.Marble)
		ArchKit.MakePart(L.joinery, `{ps.name}_Plinth`, Vector3.new(ps.w + 0.55, 0.42, ps.d + 0.55), stageCf * CFrame.new(ps.x, baseY + 0.21, ps.z), C.TITANIUM, Enum.Material.Metal)
		ArchKit.MakePart(L.micro, `{ps.name}_NeonRim`, Vector3.new(ps.w + 0.44, 0.16, ps.d + 0.44), stageCf * CFrame.new(ps.x, baseY + ps.h - 0.12, ps.z), ps.color, Enum.Material.Neon, nil, false)
		addSurfacePlaque(block, `{ps.name}_Plaque`, Enum.NormalId.Front, Vector2.new(320, 220), ps.rank, ps.sub, ps.color)
	end

	-- L4: Stage Perimeter Trim & Glowing Walkway Strip connecting Spawn -> Tournament Pad
	ArchKit.MakePart(L.micro, "StageDeckTrimFront", Vector3.new(43.2, 0.22, 0.28), stageCf * CFrame.new(0, 1.92, -11.9), C.GOLD, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(L.micro, "StageDeckTrimL", Vector3.new(0.28, 0.22, 23.6), stageCf * CFrame.new(-21.9, 1.92, 0), C.CYAN, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(L.micro, "StageDeckTrimR", Vector3.new(0.28, 0.22, 23.6), stageCf * CFrame.new(21.9, 1.92, 0), C.CORAL, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(L.micro, "WalkwayTournament", Vector3.new(1.5, 0.10, 16.0), CFrame.new(0, 0.05, 46.0), C.GOLD, Enum.Material.Neon, nil, false)

	-- Dedicated 8-Player Tournament Pad at (0, 0.45, 58) — tagged ONLY "TournamentPad" (NEVER "DuelPad")
	local padPos = Vector3.new(0, 0.45, 58)
	local tournamentPad = ArchKit.MakePart(L.sub, "TournamentPad", Vector3.new(13.6, 0.9, 13.6), CFrame.new(padPos), C.SLATE, Enum.Material.Metal)
	tournamentPad:SetAttribute("Mode", "tournament_8p")
	tournamentPad:SetAttribute("MaxEntrants", 8)
	CollectionService:AddTag(tournamentPad, "TournamentPad")

	for _, bx in { -6.1, 6.1 } do
		for _, bz in { -6.1, 6.1 } do
			ArchKit.MakePart(L.joinery, `TourneyBollard_{bx}_{bz}`, Vector3.new(1.05, 1.65, 1.05), CFrame.new(padPos + Vector3.new(bx, 0.55, bz)), C.TITANIUM, Enum.Material.Metal)
			ArchKit.MakePart(L.micro, `TourneyBollardTip_{bx}_{bz}`, Vector3.new(1.12, 0.20, 1.12), CFrame.new(padPos + Vector3.new(bx, 1.42, bz)), C.GOLD, Enum.Material.Neon, nil, false)
		end
	end
	local padGlow = ArchKit.MakePart(L.micro, "TournamentPadGlow", Vector3.new(11.4, 0.24, 11.4), CFrame.new(padPos + Vector3.new(0, 0.48, 0)), C.GOLD, Enum.Material.Neon, 0.22, false)
	ArchKit.AttachPointLight(padGlow, C.GOLD, 1.25, 24)
	ArchKit.AddSign(tournamentPad, "8-PLAYER TOURNAMENT\nStep to Enter Bracket", C.GOLD, 6.6)

	return tournamentPad :: BasePart
end

-- ============================================================================
-- WAVE-7: 4-LAYER CLAN BANNER SHOWCASE PILLARS (FLANKING ESPORTS STAGE)
-- ============================================================================

local function buildClanBannerPillars(L: ArchKit.ArchLayers): ()
	local specs = {
		{ name = "ClanBannerPillarW", pos = Vector3.new(-32, 0, 68), accent = C.CYAN, subtitle = "WEEKLY CLAN XP LADDER\nPRESS [J] TO JOIN A CLAN" },
		{ name = "ClanBannerPillarE", pos = Vector3.new(32, 0, 68), accent = C.GOLD, subtitle = "CHAMPION CREW TAGS\nWIN DUELS TO EARN CLAN XP" },
	}
	for _, spec in specs do
		local p = spec.pos
		-- L1: PrimaryFrame
		ArchKit.MakePart(L.primary, `{spec.name}_Shaft`, Vector3.new(4.4, 15.8, 4.4), CFrame.new(p + Vector3.new(0, 8.9, 0)), C.SLATE, Enum.Material.Concrete)
		-- L2: StructuralSubAssemblies (Plinth, Capital & Suspended Banner Frame)
		ArchKit.MakePart(L.sub, `{spec.name}_Plinth`, Vector3.new(6.4, 1.2, 6.4), CFrame.new(p + Vector3.new(0, 0.6, 0)), C.SLATE_MID, Enum.Material.Metal)
		ArchKit.MakePart(L.sub, `{spec.name}_Capital`, Vector3.new(5.8, 1.3, 5.8), CFrame.new(p + Vector3.new(0, 17.3, 0)), C.CONCRETE, Enum.Material.SmoothPlastic)
		local plaqueBody = ArchKit.MakePart(L.sub, `{spec.name}_PlaqueBoard`, Vector3.new(5.4, 7.6, 0.55), CFrame.new(p + Vector3.new(0, 11.4, -2.45)), C.SLATE_DARK, Enum.Material.SmoothPlastic)
		-- L3: MechanicalJoinery (Vertical Corner Ribs & Mounting Brackets)
		for _, cx in { -2.25, 2.25 } do
			ArchKit.MakePart(L.joinery, `{spec.name}_Rib_{cx}`, Vector3.new(0.45, 15.2, 4.75), CFrame.new(p + Vector3.new(cx, 8.9, 0)), C.TITANIUM, Enum.Material.Metal, nil, false)
		end
		ArchKit.MakePart(L.joinery, `{spec.name}_BracketTop`, Vector3.new(5.8, 0.35, 0.85), CFrame.new(p + Vector3.new(0, 15.35, -2.45)), C.TITANIUM, Enum.Material.Metal, nil, false)
		ArchKit.MakePart(L.joinery, `{spec.name}_BracketBot`, Vector3.new(5.8, 0.35, 0.85), CFrame.new(p + Vector3.new(0, 7.45, -2.45)), C.TITANIUM, Enum.Material.Metal, nil, false)
		-- L4: SurfaceMicroDetails (Holo Diamond Crest Inlay, Crown Glow & SurfaceGui Header)
		ArchKit.MakePart(L.micro, `{spec.name}_CrestOuter`, Vector3.new(2.2, 2.2, 0.25), CFrame.new(p + Vector3.new(0, 4.3, -2.28)) * CFrame.Angles(0, 0, math.rad(45)), spec.accent, Enum.Material.Neon, nil, false)
		ArchKit.MakePart(L.micro, `{spec.name}_CrestInner`, Vector3.new(1.15, 1.15, 0.34), CFrame.new(p + Vector3.new(0, 4.3, -2.30)) * CFrame.Angles(0, 0, math.rad(45)), C.SLATE_DARK, Enum.Material.Metal, nil, false)
		local crownGlow = ArchKit.MakePart(L.micro, `{spec.name}_CrownGlow`, Vector3.new(5.2, 0.32, 5.2), CFrame.new(p + Vector3.new(0, 18.12, 0)), spec.accent, Enum.Material.Neon, nil, false)
		ArchKit.AttachPointLight(crownGlow, spec.accent, 1.0, 22)
		addSurfacePlaque(plaqueBody, `{spec.name}_Gui`, Enum.NormalId.Front, Vector2.new(480, 640), "TOP CLANS", spec.subtitle, spec.accent)
	end
end

-- ============================================================================
-- WAVE-7: 4-LAYER TROPHY DISPLAY CASE (SYMMETRIC TO PRIVATE SERVER CONSOLE)
-- ============================================================================

local function buildTrophyDisplayCase(L: ArchKit.ArchLayers): ()
	local origin = CFrame.lookAt(Vector3.new(28, 0, 32), Vector3.new(0, 0, 34))

	-- L1: PrimaryFrame (Stepped Titanium Plinth, Pedestal Core & Marble Showcase Deck)
	local plinth = ArchKit.MakePart(L.primary, "TrophyCasePlinth", Vector3.new(6.4, 0.70, 5.2), origin * CFrame.new(0, 0.35, 0), C.SLATE, Enum.Material.Metal)
	ArchKit.MakePart(L.primary, "TrophyCaseMid", Vector3.new(5.0, 1.45, 4.0), origin * CFrame.new(0, 1.425, 0), C.SLATE_MID, Enum.Material.SmoothPlastic)
	ArchKit.MakePart(L.primary, "TrophyCaseDeck", Vector3.new(4.6, 0.25, 3.6), origin * CFrame.new(0, 2.275, 0), C.MARBLE, Enum.Material.Marble)

	-- L2: StructuralSubAssemblies (Smoked Glass Showcase Enclosure + Overhead Canopy Arch)
	ArchKit.MakePart(L.sub, "TrophyGlassFront", Vector3.new(4.4, 3.8, 0.14), origin * CFrame.new(0, 4.3, -1.72), C.GLASS, Enum.Material.Glass, 0.45, true)
	ArchKit.MakePart(L.sub, "TrophyGlassBack", Vector3.new(4.4, 3.8, 0.14), origin * CFrame.new(0, 4.3, 1.72), C.GLASS, Enum.Material.Glass, 0.45, true)
	ArchKit.MakePart(L.sub, "TrophyGlassL", Vector3.new(0.14, 3.8, 3.4), origin * CFrame.new(-2.18, 4.3, 0), C.GLASS, Enum.Material.Glass, 0.45, true)
	ArchKit.MakePart(L.sub, "TrophyGlassR", Vector3.new(0.14, 3.8, 3.4), origin * CFrame.new(2.18, 4.3, 0), C.GLASS, Enum.Material.Glass, 0.45, true)
	ArchKit.MakePart(L.sub, "TrophyCanopy", Vector3.new(5.2, 0.48, 4.2), origin * CFrame.new(0, 6.44, 0), C.SLATE, Enum.Material.Metal)

	-- L3: MechanicalJoinery (4 Corner Mullions, Base Anchor Feet & Bezel Trim)
	for _, cx in { -2.22, 2.22 } do
		for _, cz in { -1.74, 1.74 } do
			ArchKit.MakePart(L.joinery, `TrophyMullion_{cx}_{cz}`, Vector3.new(0.24, 4.05, 0.24), origin * CFrame.new(cx, 4.32, cz), C.TITANIUM, Enum.Material.Metal, nil, false)
			ArchKit.MakePart(L.joinery, `TrophyFoot_{cx}_{cz}`, Vector3.new(0.45, 0.24, 0.45), origin * CFrame.new(cx * 1.24, 0.78, cz * 1.24), C.TITANIUM, Enum.Material.Metal, nil, false)
		end
	end
	ArchKit.MakePart(L.joinery, "TrophyTopFrame", Vector3.new(4.8, 0.22, 3.8), origin * CFrame.new(0, 6.12, 0), C.TITANIUM, Enum.Material.Metal, nil, false)

	-- L4: SurfaceMicroDetails (Gold Championship Cup + Dual Crossed Blade Trophy + Cyan Overhead Bar)
	-- Gleaming Gold Championship Cup (Center-Left inside glass)
	local cupBase = origin * CFrame.new(-0.75, 2.40, 0)
	ArchKit.MakePart(L.micro, "CupPlinth", Vector3.new(1.15, 0.34, 1.15), cupBase * CFrame.new(0, 0.17, 0), C.SLATE_DARK, Enum.Material.Metal, nil, false)
	ArchKit.MakePart(L.micro, "CupStem", Vector3.new(0.32, 0.82, 0.32), cupBase * CFrame.new(0, 0.75, 0), C.GOLD, Enum.Material.Metal, nil, false)
	ArchKit.MakePart(L.micro, "CupCollar", Vector3.new(0.56, 0.16, 0.56), cupBase * CFrame.new(0, 1.12, 0), C.TITANIUM, Enum.Material.Metal, nil, false)
	ArchKit.MakePart(L.micro, "CupBowl", Vector3.new(1.18, 1.05, 1.18), cupBase * CFrame.new(0, 1.72, 0), C.GOLD, Enum.Material.Metal, nil, false)
	ArchKit.MakePart(L.micro, "CupRim", Vector3.new(1.30, 0.16, 1.30), cupBase * CFrame.new(0, 2.26, 0), C.GOLD, Enum.Material.Neon, 0.15, false)
	ArchKit.MakePart(L.micro, "CupHandleL", Vector3.new(0.18, 0.72, 0.20), cupBase * CFrame.new(-0.76, 1.74, 0) * CFrame.Angles(0, 0, math.rad(14)), C.GOLD, Enum.Material.Metal, nil, false)
	ArchKit.MakePart(L.micro, "CupHandleR", Vector3.new(0.18, 0.72, 0.20), cupBase * CFrame.new(0.76, 1.74, 0) * CFrame.Angles(0, 0, math.rad(-14)), C.GOLD, Enum.Material.Metal, nil, false)
	ArchKit.MakePart(L.micro, "CupJewel", Vector3.new(0.42, 0.42, 0.42), cupBase * CFrame.new(0, 2.52, 0) * CFrame.Angles(math.rad(45), math.rad(45), 0), C.CYAN, Enum.Material.Neon, nil, false)

	-- Dual Crossed Holo-Blade Trophy (Center-Right inside glass)
	local bladeBase = origin * CFrame.new(0.95, 2.40, 0.05)
	ArchKit.MakePart(L.micro, "BladePlinth", Vector3.new(1.05, 0.30, 0.90), bladeBase * CFrame.new(0, 0.15, 0), C.SLATE_DARK, Enum.Material.Metal, nil, false)
	for _, side in { -1, 1 } do
		local bCf = bladeBase * CFrame.new(0, 1.45, 0) * CFrame.Angles(0, 0, math.rad(side * 28))
		ArchKit.MakePart(L.micro, `TrophyBladeSpine_{side}`, Vector3.new(0.18, 2.15, 0.14), bCf, C.TITANIUM, Enum.Material.Metal, nil, false)
		ArchKit.MakePart(L.micro, `TrophyBladeEdge_{side}`, Vector3.new(0.08, 2.05, 0.18), bCf * CFrame.new(side * 0.10, 0.05, 0), C.CYAN, Enum.Material.Neon, nil, false)
		ArchKit.MakePart(L.micro, `TrophyBladeGuard_{side}`, Vector3.new(0.56, 0.14, 0.22), bCf * CFrame.new(0, -0.78, 0), C.GOLD, Enum.Material.Metal, nil, false)
	end

	-- Floor Halo & Overhead Cyan Accent Bar
	ArchKit.MakePart(L.micro, "TrophyFloorHalo", Vector3.new(6.8, 0.12, 5.6), origin * CFrame.new(0, 0.06, 0), C.GOLD, Enum.Material.Neon, nil, false)
	local accentBar = ArchKit.MakePart(L.micro, "TrophyOverheadCyan", Vector3.new(4.6, 0.14, 0.22), origin * CFrame.new(0, 6.74, -1.78), C.CYAN, Enum.Material.Neon, nil, false)
	ArchKit.AttachPointLight(accentBar, C.CYAN, 1.0, 20)
	ArchKit.AddSign(plinth, "CHAMPIONSHIP TROPHIES · SEASON 1", C.GOLD, 8.2)
end

-- ============================================================================
-- WAVE-7: DYNAMIC 3D LOBBY SEASONAL PROPS (5 SWAP GROUPS UNDER LobbySeasonalProps)
-- ============================================================================

local function stampSeasonalGroup(groupFolder: Folder, startVisible: boolean): ()
	for _, desc in groupFolder:GetDescendants() do
		if desc:IsA("BasePart") then
			desc:SetAttribute("BaseTransparency", desc.Transparency)
			desc:SetAttribute("BaseCanCollide", desc.CanCollide)
			if not startVisible then
				desc.Transparency = 1
				desc.CanCollide = false
			end
		else
			if desc:IsA("Light") then
				desc.Enabled = startVisible
			end
			if desc:IsA("ParticleEmitter") then
				desc.Enabled = startVisible
			end
		end
	end
end

local function makeSeasonalEmitter(
	parent: BasePart,
	name: string,
	color: Color3,
	rate: number,
	size: number,
	speedMin: number,
	speedMax: number
): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = name
	emitter.Color = ColorSequence.new(color)
	emitter.Rate = rate
	emitter.Lifetime = NumberRange.new(2.2, 4.0)
	emitter.Speed = NumberRange.new(speedMin, speedMax)
	emitter.Size = NumberSequence.new(size, size * 0.35)
	emitter.Transparency = NumberSequence.new(0.15, 1.0)
	emitter.LightEmission = 0.6
	emitter.Parent = parent
	return emitter
end

local function buildLobbySeasonalProps(lobby: Folder): Folder
	local root = Instance.new("Folder")
	root.Name = "LobbySeasonalProps"
	root.Parent = lobby

	-- Perimeter anchor spots completely clear of all pads, walkways, Spawn, Terminals, SlideRamp, VIP Arch & Stage
	local perimeterSpots = {
		Vector3.new(-98, 0, -24),
		Vector3.new(-98, 0, 0),
		Vector3.new(-98, 0, 60),
		Vector3.new(-98, 0, 92),
		Vector3.new(98, 0, -24),
		Vector3.new(98, 0, 76),
		Vector3.new(98, 0, 96),
		Vector3.new(-58, 0, 96),
		Vector3.new(58, 0, 96),
	}
	local stageWings = {
		Vector3.new(-58, 0, 82),
		Vector3.new(58, 0, 82),
		Vector3.new(-94, 0, -92),
		Vector3.new(94, 0, -92),
	}

	-- 1. DefaultProps: Sleek Holo-Cyan perimeter beacons & floor corner pylons
	local defaultFolder = Instance.new("Folder")
	defaultFolder.Name = "DefaultProps"
	defaultFolder.Parent = root
	for idx, pos in perimeterSpots do
		ArchKit.MakePart(defaultFolder, `DefBeaconBase_{idx}`, Vector3.new(3.4, 0.7, 3.4), CFrame.new(pos + Vector3.new(0, 0.35, 0)), C.SLATE_MID, Enum.Material.Metal)
		ArchKit.MakePart(defaultFolder, `DefBeaconPost_{idx}`, Vector3.new(1.4, 7.6, 1.4), CFrame.new(pos + Vector3.new(0, 4.5, 0)), C.SLATE, Enum.Material.SmoothPlastic)
		ArchKit.MakePart(defaultFolder, `DefBeaconTrim_{idx}`, Vector3.new(1.7, 0.35, 1.7), CFrame.new(pos + Vector3.new(0, 8.3, 0)), C.TITANIUM, Enum.Material.Metal, nil, false)
		local orb = ArchKit.MakePart(defaultFolder, `DefBeaconOrb_{idx}`, Vector3.new(1.05, 1.05, 1.05), CFrame.new(pos + Vector3.new(0, 9.45, 0)) * CFrame.Angles(math.rad(45), math.rad(45), 0), C.CYAN, Enum.Material.Neon, nil, false)
		ArchKit.MakePart(defaultFolder, `DefBeaconSpine_{idx}`, Vector3.new(0.24, 6.2, 1.56), CFrame.new(pos + Vector3.new(0, 4.5, 0)), C.CYAN, Enum.Material.Neon, nil, false)
		if idx % 2 == 1 then
			ArchKit.AttachPointLight(orb, C.CYAN, 0.85, 22)
		end
	end

	-- 2. WinterProps: White-Pine cyber trees, faceted Holo-Snow drifts & frost crystal clusters
	local winterFolder = Instance.new("Folder")
	winterFolder.Name = "WinterProps"
	winterFolder.Parent = root
	for idx, pos in perimeterSpots do
		if idx <= 6 then
			-- White-Pine Cyber Tree (3 tiered frosted Snow/Ice canopy + Sky-Blue star crown)
			ArchKit.MakePart(winterFolder, `WinterTreePlinth_{idx}`, Vector3.new(5.4, 0.65, 5.4), CFrame.new(pos + Vector3.new(0, 0.325, 0)), C.SNOW, Enum.Material.Snow)
			ArchKit.MakePart(winterFolder, `WinterTreeTrunk_{idx}`, Vector3.new(1.3, 3.6, 1.3), CFrame.new(pos + Vector3.new(0, 2.4, 0)), C.SLATE, Enum.Material.Metal)
			ArchKit.MakePart(winterFolder, `WinterTier1_{idx}`, Vector3.new(6.8, 3.2, 6.8), CFrame.new(pos + Vector3.new(0, 5.2, 0)) * CFrame.Angles(0, math.rad(22), 0), C.SNOW, Enum.Material.Snow)
			ArchKit.MakePart(winterFolder, `WinterTier2_{idx}`, Vector3.new(4.9, 3.0, 4.9), CFrame.new(pos + Vector3.new(0, 8.2, 0)) * CFrame.Angles(0, math.rad(45), 0), C.ICE, Enum.Material.Ice)
			ArchKit.MakePart(winterFolder, `WinterTier3_{idx}`, Vector3.new(2.8, 2.6, 2.8), CFrame.new(pos + Vector3.new(0, 10.9, 0)), C.SNOW, Enum.Material.Snow)
			ArchKit.MakePart(winterFolder, `WinterRing_{idx}`, Vector3.new(5.2, 0.24, 5.2), CFrame.new(pos + Vector3.new(0, 6.7, 0)) * CFrame.Angles(0, math.rad(45), 0), C.SKY, Enum.Material.Neon, nil, false)
			local star = ArchKit.MakePart(winterFolder, `WinterStar_{idx}`, Vector3.new(1.25, 1.25, 1.25), CFrame.new(pos + Vector3.new(0, 13.0, 0)) * CFrame.Angles(math.rad(45), math.rad(45), 0), C.SKY, Enum.Material.Neon, nil, false)
			ArchKit.AttachPointLight(star, C.SKY, 1.0, 26)
			if idx <= 2 then
				makeSeasonalEmitter(star, `Snowfall_{idx}`, C.SNOW, 10, 0.45, 1.2, 2.8)
			end
		else
			-- Faceted Holo-Snow Drift & Frost Crystal Cluster
			ArchKit.MakePart(winterFolder, `SnowDrift_{idx}`, Vector3.new(8.2, 1.4, 6.4), CFrame.new(pos + Vector3.new(0, 0.7, 0)), C.SNOW, Enum.Material.Snow)
			ArchKit.MakePart(winterFolder, `FrostCrystalMain_{idx}`, Vector3.new(1.6, 6.2, 1.6), CFrame.new(pos + Vector3.new(0, 4.1, 0)) * CFrame.Angles(math.rad(8), math.rad(35), math.rad(-6)), C.ICE, Enum.Material.Ice, 0.20, true)
			ArchKit.MakePart(winterFolder, `FrostCrystalSide_{idx}`, Vector3.new(1.1, 4.0, 1.1), CFrame.new(pos + Vector3.new(1.8, 2.8, 0.9)) * CFrame.Angles(math.rad(-14), 0, math.rad(18)), C.SKY, Enum.Material.Neon, 0.25, false)
		end
	end
	ArchKit.MakePart(winterFolder, "WinterTrussFrostN", Vector3.new(180, 0.35, 1.2), CFrame.new(0, 34.4, -34), C.SKY, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(winterFolder, "WinterTrussFrostS", Vector3.new(180, 0.35, 1.2), CFrame.new(0, 34.4, 34), C.ICE, Enum.Material.Neon, nil, false)

	-- 3. SpookyProps: Glowing Amber Holo-Lanterns, twisted dark arches & floating Violet wisp pedestals
	local spookyFolder = Instance.new("Folder")
	spookyFolder.Name = "SpookyProps"
	spookyFolder.Parent = root
	for idx, pos in perimeterSpots do
		if idx <= 6 then
			-- Glowing Amber Holo-Lantern Pillar
			ArchKit.MakePart(spookyFolder, `LanternPlinth_{idx}`, Vector3.new(3.8, 1.0, 3.8), CFrame.new(pos + Vector3.new(0, 0.5, 0)), C.OBSIDIAN, Enum.Material.Concrete)
			ArchKit.MakePart(spookyFolder, `LanternShaft_{idx}`, Vector3.new(1.6, 6.4, 1.6), CFrame.new(pos + Vector3.new(0, 4.2, 0)), C.SLATE_DARK, Enum.Material.Metal)
			ArchKit.MakePart(spookyFolder, `LanternCageTop_{idx}`, Vector3.new(2.8, 0.35, 2.8), CFrame.new(pos + Vector3.new(0, 9.6, 0)), C.OBSIDIAN, Enum.Material.Metal)
			ArchKit.MakePart(spookyFolder, `LanternCageBot_{idx}`, Vector3.new(2.8, 0.35, 2.8), CFrame.new(pos + Vector3.new(0, 7.4, 0)), C.OBSIDIAN, Enum.Material.Metal)
			local core = ArchKit.MakePart(spookyFolder, `LanternAmberCore_{idx}`, Vector3.new(1.85, 1.85, 1.85), CFrame.new(pos + Vector3.new(0, 8.5, 0)) * CFrame.Angles(0, math.rad(45), 0), C.AMBER, Enum.Material.Neon, nil, false)
			ArchKit.AttachPointLight(core, C.AMBER, 1.2, 26)
		else
			-- Floating Violet Wisp Pedestal
			ArchKit.MakePart(spookyFolder, `WispPedestal_{idx}`, Vector3.new(4.2, 2.6, 4.2), CFrame.new(pos + Vector3.new(0, 1.3, 0)), C.OBSIDIAN, Enum.Material.Concrete)
			ArchKit.MakePart(spookyFolder, `WispRuneRing_{idx}`, Vector3.new(4.6, 0.24, 4.6), CFrame.new(pos + Vector3.new(0, 2.65, 0)), C.VIOLET, Enum.Material.Neon, nil, false)
			local orb = ArchKit.MakePart(spookyFolder, `WispOrb_{idx}`, Vector3.new(2.0, 2.0, 2.0), CFrame.new(pos + Vector3.new(0, 5.4, 0)) * CFrame.Angles(math.rad(35), math.rad(45), 0), C.VIOLET, Enum.Material.Neon, 0.18, false)
			ArchKit.AttachPointLight(orb, C.VIOLET, 1.15, 24)
			makeSeasonalEmitter(orb, `VioletWisp_{idx}`, C.VIOLET, 8, 0.55, 0.8, 2.2)
		end
	end
	for idx, wPos in stageWings do
		ArchKit.MakePart(spookyFolder, `SpookyArchPierL_{idx}`, Vector3.new(1.6, 11.2, 1.6), CFrame.new(wPos + Vector3.new(-4.8, 5.6, 0)) * CFrame.Angles(0, 0, math.rad(-8)), C.OBSIDIAN, Enum.Material.Metal)
		ArchKit.MakePart(spookyFolder, `SpookyArchPierR_{idx}`, Vector3.new(1.6, 11.2, 1.6), CFrame.new(wPos + Vector3.new(4.8, 5.6, 0)) * CFrame.Angles(0, 0, math.rad(8)), C.OBSIDIAN, Enum.Material.Metal)
		ArchKit.MakePart(spookyFolder, `SpookyArchCrown_{idx}`, Vector3.new(9.2, 1.4, 1.8), CFrame.new(wPos + Vector3.new(0, 11.4, 0)), C.SLATE_DARK, Enum.Material.Metal)
		ArchKit.MakePart(spookyFolder, `SpookyArchGlow_{idx}`, Vector3.new(7.4, 0.26, 1.95), CFrame.new(wPos + Vector3.new(0, 10.6, 0)), C.VIOLET, Enum.Material.Neon, nil, false)
	end

	-- 4. AnniversaryProps: Metallic Gold celebratory arches, confetti prism columns & cake/ribbon pylons
	local anniFolder = Instance.new("Folder")
	anniFolder.Name = "AnniversaryProps"
	anniFolder.Parent = root
	local confettiPalette = { C.GOLD, C.CYAN, C.CORAL, C.MINT }
	for idx, pos in perimeterSpots do
		local accent = confettiPalette[((idx - 1) % #confettiPalette) + 1]
		ArchKit.MakePart(anniFolder, `PrismBase_{idx}`, Vector3.new(4.2, 1.2, 4.2), CFrame.new(pos + Vector3.new(0, 0.6, 0)), C.MARBLE, Enum.Material.Marble)
		ArchKit.MakePart(anniFolder, `PrismCore_{idx}`, Vector3.new(1.8, 8.8, 1.8), CFrame.new(pos + Vector3.new(0, 5.6, 0)), C.GOLD, Enum.Material.Metal)
		for ringIdx = 1, 3 do
			local ringCol = confettiPalette[((idx + ringIdx - 1) % #confettiPalette) + 1]
			ArchKit.MakePart(anniFolder, `PrismRing_{idx}_{ringIdx}`, Vector3.new(3.1, 0.34, 3.1), CFrame.new(pos + Vector3.new(0, 2.6 + ringIdx * 2.1, 0)) * CFrame.Angles(0, math.rad(ringIdx * 30), 0), ringCol, Enum.Material.Neon, nil, false)
		end
		local finial = ArchKit.MakePart(anniFolder, `PrismFinial_{idx}`, Vector3.new(1.5, 1.5, 1.5), CFrame.new(pos + Vector3.new(0, 11.0, 0)) * CFrame.Angles(math.rad(45), math.rad(45), 0), accent, Enum.Material.Neon, nil, false)
		if idx <= 3 then
			ArchKit.AttachPointLight(finial, C.GOLD, 1.1, 24)
			makeSeasonalEmitter(finial, `ConfettiBurst_{idx}`, accent, 12, 0.42, 1.5, 3.6)
		end
	end
	for idx, wPos in stageWings do
		ArchKit.MakePart(anniFolder, `GoldArchPierL_{idx}`, Vector3.new(1.8, 12.0, 1.8), CFrame.new(wPos + Vector3.new(-5.2, 6.0, 0)), C.GOLD, Enum.Material.Metal)
		ArchKit.MakePart(anniFolder, `GoldArchPierR_{idx}`, Vector3.new(1.8, 12.0, 1.8), CFrame.new(wPos + Vector3.new(5.2, 6.0, 0)), C.GOLD, Enum.Material.Metal)
		ArchKit.MakePart(anniFolder, `GoldArchBeam_{idx}`, Vector3.new(12.2, 1.6, 2.0), CFrame.new(wPos + Vector3.new(0, 12.6, 0)), C.MARBLE, Enum.Material.Marble)
		ArchKit.MakePart(anniFolder, `GoldArchRibbon_{idx}`, Vector3.new(11.4, 0.36, 2.2), CFrame.new(wPos + Vector3.new(0, 13.5, 0)), C.GOLD, Enum.Material.Neon, nil, false)
	end

	-- 5. SummerProps: Stylized AquaHolo palms, sunlit Gold/White beach parasols & lifeguard beacon towers
	local summerFolder = Instance.new("Folder")
	summerFolder.Name = "SummerProps"
	summerFolder.Parent = root
	for idx, pos in perimeterSpots do
		if idx <= 5 then
			-- Stylized AquaHolo Palm
			ArchKit.MakePart(summerFolder, `PalmPlanter_{idx}`, Vector3.new(4.8, 0.8, 4.8), CFrame.new(pos + Vector3.new(0, 0.4, 0)), C.SANDSTONE, Enum.Material.Concrete)
			ArchKit.MakePart(summerFolder, `PalmTrunkLow_{idx}`, Vector3.new(1.3, 4.4, 1.3), CFrame.new(pos + Vector3.new(0, 2.8, 0)) * CFrame.Angles(0, 0, math.rad(6)), C.SAND_DARK, Enum.Material.SmoothPlastic)
			ArchKit.MakePart(summerFolder, `PalmTrunkHigh_{idx}`, Vector3.new(1.05, 4.6, 1.05), CFrame.new(pos + Vector3.new(-0.45, 7.0, 0)) * CFrame.Angles(0, 0, math.rad(-8)), C.SANDSTONE, Enum.Material.SmoothPlastic)
			local crownPos = pos + Vector3.new(-0.2, 9.4, 0)
			for fIdx = 0, 4 do
				local ang = math.rad(fIdx * 72)
				local frondCf = CFrame.new(crownPos) * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0.2, -2.5) * CFrame.Angles(math.rad(-22), 0, 0)
				ArchKit.MakePart(summerFolder, `PalmFrond_{idx}_{fIdx}`, Vector3.new(1.5, 0.22, 4.8), frondCf, if fIdx % 2 == 0 then C.MINT else C.CYAN, Enum.Material.Neon, 0.12, false)
			end
			ArchKit.MakePart(summerFolder, `PalmCrownOrb_{idx}`, Vector3.new(1.1, 1.1, 1.1), CFrame.new(crownPos), C.GOLD, Enum.Material.Neon, nil, false)
		elseif idx <= 7 then
			-- Sunlit Gold/White Beach Parasol on Marble Deck Pad
			ArchKit.MakePart(summerFolder, `ParasolDeck_{idx}`, Vector3.new(7.4, 0.45, 7.4), CFrame.new(pos + Vector3.new(0, 0.225, 0)), C.MARBLE, Enum.Material.Marble)
			ArchKit.MakePart(summerFolder, `ParasolPole_{idx}`, Vector3.new(0.45, 8.6, 0.45), CFrame.new(pos + Vector3.new(0, 4.5, 0)), C.TITANIUM, Enum.Material.Metal)
			ArchKit.MakePart(summerFolder, `ParasolCanopyMain_{idx}`, Vector3.new(8.2, 0.55, 8.2), CFrame.new(pos + Vector3.new(0, 8.9, 0)), C.CONCRETE, Enum.Material.SmoothPlastic)
			ArchKit.MakePart(summerFolder, `ParasolCanopyGold_{idx}`, Vector3.new(8.4, 0.30, 3.2), CFrame.new(pos + Vector3.new(0, 9.25, 0)), C.GOLD, Enum.Material.SmoothPlastic, nil, false)
			ArchKit.MakePart(summerFolder, `ParasolCanopyGoldX_{idx}`, Vector3.new(3.2, 0.30, 8.4), CFrame.new(pos + Vector3.new(0, 9.25, 0)), C.GOLD, Enum.Material.SmoothPlastic, nil, false)
			local lantern = ArchKit.MakePart(summerFolder, `ParasolGlow_{idx}`, Vector3.new(1.2, 0.30, 1.2), CFrame.new(pos + Vector3.new(0, 8.45, 0)), C.GOLD, Enum.Material.Neon, nil, false)
			ArchKit.AttachPointLight(lantern, C.GOLD, 0.95, 22)
		else
			-- Lifeguard Holo-Beacon Tower on South-West / South-East Stage Wings
			ArchKit.MakePart(summerFolder, `LifeguardBase_{idx}`, Vector3.new(5.6, 0.9, 5.6), CFrame.new(pos + Vector3.new(0, 0.45, 0)), C.CONCRETE, Enum.Material.Concrete)
			for _, lx in { -2.0, 2.0 } do
				for _, lz in { -2.0, 2.0 } do
					ArchKit.MakePart(summerFolder, `LifeguardLeg_{idx}_{lx}_{lz}`, Vector3.new(0.55, 7.8, 0.55), CFrame.new(pos + Vector3.new(lx, 4.6, lz)), C.TITANIUM, Enum.Material.Metal)
				end
			end
			ArchKit.MakePart(summerFolder, `LifeguardCab_{idx}`, Vector3.new(5.0, 3.2, 5.0), CFrame.new(pos + Vector3.new(0, 9.8, 0)), C.CONCRETE, Enum.Material.SmoothPlastic)
			ArchKit.MakePart(summerFolder, `LifeguardStripe_{idx}`, Vector3.new(5.2, 0.75, 5.2), CFrame.new(pos + Vector3.new(0, 9.2, 0)), C.CORAL, Enum.Material.Neon, nil, false)
			local beacon = ArchKit.MakePart(summerFolder, `LifeguardBeacon_{idx}`, Vector3.new(2.2, 0.65, 2.2), CFrame.new(pos + Vector3.new(0, 11.8, 0)), C.CYAN, Enum.Material.Neon, nil, false)
			ArchKit.AttachPointLight(beacon, C.CYAN, 1.15, 28)
		end
	end

	-- Stamp BaseTransparency & BaseCanCollide on EVERY BasePart across all 5 sub-folders!
	-- DefaultProps starts visible; seasonal themes start hidden until EventDirectorService activates them.
	stampSeasonalGroup(defaultFolder, true)
	stampSeasonalGroup(winterFolder, false)
	stampSeasonalGroup(spookyFolder, false)
	stampSeasonalGroup(anniFolder, false)
	stampSeasonalGroup(summerFolder, false)

	return root
end

-- ============================================================================
-- UPGRADED CENTRAL HOLO-SPORT LOBBY (10 DUEL PADS, TOURNAMENT STAGE, TROPHY, SEASONAL)
-- ============================================================================

local function buildLobby(world: Folder): (CFrame, { PadRef }, { Model }, LeaderboardGuis, BasePart, BasePart, TextLabel, Folder, BasePart)
	local lobby = Instance.new("Folder")
	lobby.Name = "Lobby"
	lobby.Parent = world
	local L = ArchKit.CreateLayers(lobby)

	ArchKit.MakePart(L.primary, "LobbyFloor", Vector3.new(230, 4, 230), CFrame.new(0, -2, 0), C.CONCRETE, Enum.Material.Concrete)
	ArchKit.MakePart(L.sub, "CenterEmblemBase", Vector3.new(34, 0.30, 34), CFrame.new(0, 0.15, 22), C.SLATE, Enum.Material.SmoothPlastic)
	ArchKit.MakePart(L.micro, "CenterEmblemRing", Vector3.new(36, 0.18, 36), CFrame.new(0, 0.09, 22), C.CYAN, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(L.micro, "WalkwayMain", Vector3.new(1.5, 0.10, 56), CFrame.new(0, 0.05, -6), C.CYAN, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(L.micro, "WalkwayRow1", Vector3.new(136, 0.10, 1.4), CFrame.new(0, 0.05, -14), C.SKY, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(L.micro, "WalkwayRow2", Vector3.new(124, 0.10, 1.4), CFrame.new(0, 0.05, -36), C.GOLD, Enum.Material.Neon, nil, false)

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

	-- 10 Physical Holo-Sport Duel & Mode Pads (2 Clean Promenade Rows, ALL tagged DuelPad!)
	local pads: { PadRef } = {}
	local padSpecs = {
		-- Front Row (Standard Competitive Duels: 1v1 Bot, 1v1, 2v2, 3v3, 4v4, 5v5)
		{ mode = "1v1_bot", teamSize = 1, isBotDuel = true, isLtm = false, isRanked = false, isArcade = false, isPveTower = false, pos = Vector3.new(-60, 0.45, -14), color = C.MINT, title = "1v1 BOT PRACTICE\nStep to Start" },
		{ mode = "1v1", teamSize = 1, isBotDuel = false, isLtm = false, isRanked = false, isArcade = false, isPveTower = false, pos = Vector3.new(-36, 0.45, -14), color = C.CYAN, title = "1v1 DUEL\n0 / 2" },
		{ mode = "2v2", teamSize = 2, isBotDuel = false, isLtm = false, isRanked = false, isArcade = false, isPveTower = false, pos = Vector3.new(-12, 0.45, -14), color = C.SKY, title = "2v2 DUEL\n0 / 4" },
		{ mode = "3v3", teamSize = 3, isBotDuel = false, isLtm = false, isRanked = false, isArcade = false, isPveTower = false, pos = Vector3.new(12, 0.45, -14), color = C.GOLD, title = "3v3 DUEL\n0 / 6" },
		{ mode = "4v4", teamSize = 4, isBotDuel = false, isLtm = false, isRanked = false, isArcade = false, isPveTower = false, pos = Vector3.new(36, 0.45, -14), color = C.AMBER, title = "4v4 SQUAD\n0 / 8" },
		{ mode = "5v5", teamSize = 5, isBotDuel = false, isLtm = false, isRanked = false, isArcade = false, isPveTower = false, pos = Vector3.new(60, 0.45, -14), color = C.CORAL, title = "5v5 PRO\n0 / 10" },
		-- Back Showcase Row (Ranked Competitive, Arcade TDM/FFA, Rotating LTM Event, Co-Op PvE Holo-Tower)
		{ mode = "ranked_1v1", teamSize = 1, isBotDuel = false, isLtm = false, isRanked = true, isArcade = false, isPveTower = false, pos = Vector3.new(-54, 0.45, -36), color = C.GOLD, title = "RANKED 1v1\nELO + Ban Phase" },
		{ mode = "arcade_tdm", teamSize = 4, isBotDuel = false, isLtm = false, isRanked = false, isArcade = true, isPveTower = false, pos = Vector3.new(-18, 0.45, -36), color = C.SKY, title = "ARCADE TDM / FFA\n100 HP · Big Maps" },
		{ mode = "ltm_event", teamSize = 2, isBotDuel = false, isLtm = true, isRanked = false, isArcade = false, isPveTower = false, pos = Vector3.new(18, 0.45, -36), color = C.CORAL, title = "LTM EVENT\nGun Game · Spleef" },
		{ mode = "pve_tower", teamSize = 4, isBotDuel = false, isLtm = false, isRanked = false, isArcade = false, isPveTower = true, pos = Vector3.new(54, 0.45, -36), color = C.VIOLET, title = "PvE HOLO-TOWER CO-OP\n1–4 Players · 10 Waves" },
	}
	for _, ps in padSpecs do
		local base = ArchKit.MakePart(L.sub, `PadBase_{ps.mode}`, Vector3.new(15.5, 0.9, 15.5), CFrame.new(ps.pos), C.SLATE, Enum.Material.Metal)
		base:SetAttribute("Mode", ps.mode)
		base:SetAttribute("TeamSize", ps.teamSize)
		base:SetAttribute("IsBotDuel", ps.isBotDuel)
		base:SetAttribute("IsLtm", ps.isLtm)
		base:SetAttribute("IsRanked", ps.isRanked)
		base:SetAttribute("IsArcade", ps.isArcade)
		base:SetAttribute("IsPveTower", ps.isPveTower)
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
			isPveTower = ps.isPveTower,
			part = base :: BasePart,
			label = lbl,
		})
	end

	-- Private Server Pro Console Plinth + Symmetric Trophy Display Case + VIP Holo Archway
	buildPrivateServerConsole(L)
	buildTrophyDisplayCase(L)
	buildVipLoungeArch(L)

	-- Wave-7: Holo-Esports Broadcast Stage + 3-Step Podium + 8-Player Tournament Pad + Clan Pillars + 3D Seasonal Props
	local tournamentPad = buildTournamentStage(L)
	buildClanBannerPillars(L)
	local seasonalPropsFolder = buildLobbySeasonalProps(lobby)

	-- Upgraded Interactive Holo Aim-Trainer Zone + Multi-Tier Shooting Range (4 live 150 HP Bots)
	local rangeFolder = Instance.new("Folder")
	rangeFolder.Name = "ShootingRange"
	rangeFolder.Parent = lobby
	ArchKit.AddCoverBarricade(L, "RangeCounter", CFrame.new(0, 1.8, -58), Vector3.new(82, 3.6, 2.2), C.CYAN)
	local rangeSignBar = ArchKit.MakePart(L.micro, "RangeSignBar", Vector3.new(34, 0.45, 0.45), CFrame.new(0, 4.4, -58), C.CYAN, Enum.Material.Neon, nil, false)
	ArchKit.AddSign(rangeSignBar, "SHOOTING RANGE & AIM TRAINER · FREE 55-WEAPON TRIAL", C.CYAN, 2.8)

	local trainingZone, aimTrainerBounds, aimTrainerScoreLabel = buildAimTrainerArena(L, rangeFolder)

	for idx, dz in { -74, -88, -102 } do
		ArchKit.MakePart(L.micro, `RangeMarker_{idx}`, Vector3.new(74, 0.10, 0.55), CFrame.new(0, 0.05, dz), C.AMBER, Enum.Material.Neon, nil, false)
	end
	ArchKit.MakePart(L.sub, "RangeFarTier", Vector3.new(76, 3.2, 14), CFrame.new(0, 1.6, -104), C.SLATE_MID, Enum.Material.Concrete)

	-- Flank lanes host 4 armored 150 HP bots while center 48x18 gallery stays unobstructed for Aim-Trainer drills
	local botNear = WorldBuilder.BuildPracticeBot(rangeFolder, CFrame.new(-34, 3.5, -74), "RangeBot_NearStatic")
	local botMidL = WorldBuilder.BuildPracticeBot(rangeFolder, CFrame.new(-32, 3.5, -88), "RangeBot_MidStrafe")
	botMidL:SetAttribute("PatrolRange", 8)
	botMidL:SetAttribute("PatrolSpeed", 9)

	local botMidR = WorldBuilder.BuildPracticeBot(rangeFolder, CFrame.new(32, 3.5, -78), "RangeBot_NearStrafe")
	botMidR:SetAttribute("PatrolRange", 8)
	botMidR:SetAttribute("PatrolSpeed", 11)

	local botFar = WorldBuilder.BuildPracticeBot(rangeFolder, CFrame.new(34, 6.7, -104), "RangeBot_FarSniper")

	return CFrame.new(0, 5, 34), pads, { botNear, botMidL, botMidR, botFar }, leaderboardGuis, trainingZone, aimTrainerBounds, aimTrainerScoreLabel, seasonalPropsFolder, tournamentPad
end

-- ============================================================================
-- MASTER WORLD BUILD ENTRY POINT (LOBBY + ALL 29 PLAYABLE ARENAS)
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

	local lobbySpawn, pads, rangeBots, leaderboardGuis, trainingZone, aimTrainerBounds, aimTrainerScoreLabel, seasonalPropsFolder, tournamentPad = buildLobby(world)

	local arenas: { [string]: ArenaRef } = {}
	for _, mapDef in MapRegistry.AllArenas do
		local built = MapsCore5.Build(world, mapDef)
			or MapsEasy.Build(world, mapDef)
			or MapsMedium.Build(world, mapDef)
			or MapsHard.Build(world, mapDef)
			or MapsBigAndExp.Build(world, mapDef)
			or MapHoloTower.Build(world, mapDef)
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
		trainingZone = trainingZone,
		aimTrainerBounds = aimTrainerBounds,
		aimTrainerScoreLabel = aimTrainerScoreLabel,
		seasonalPropsFolder = seasonalPropsFolder,
		tournamentPad = tournamentPad,
	}
end

return table.freeze(WorldBuilder)
