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
-- UPGRADED CENTRAL HOLO-SPORT LOBBY (9 DUEL PADS, 3 MONOLITHS, AIM-TRAINER, VIP)
-- ============================================================================

local function buildLobby(world: Folder): (CFrame, { PadRef }, { Model }, LeaderboardGuis, BasePart, BasePart, TextLabel)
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

	-- Private Server Pro Console Plinth near Spawn + VIP Holo Archway & Aura Podium
	buildPrivateServerConsole(L)
	buildVipLoungeArch(L)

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

	return CFrame.new(0, 5, 34), pads, { botNear, botMidL, botMidR, botFar }, leaderboardGuis, trainingZone, aimTrainerBounds, aimTrainerScoreLabel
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

	local lobbySpawn, pads, rangeBots, leaderboardGuis, trainingZone, aimTrainerBounds, aimTrainerScoreLabel = buildLobby(world)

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
	}
end

return table.freeze(WorldBuilder)
