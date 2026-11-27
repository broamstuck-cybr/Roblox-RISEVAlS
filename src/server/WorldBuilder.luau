--!strict

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local MapRegistry = require(Shared:WaitForChild("MapRegistry"))

export type PadRef = {
	mode: string,
	teamSize: number,
	isBotDuel: boolean,
	isLtm: boolean,
	part: BasePart,
	label: TextLabel,
}

export type ArenaRef = {
	id: string,
	folder: Folder,
	teamASpawns: { CFrame },
	teamBSpawns: { CFrame },
	barriers: { BasePart },
	jumpPads: { BasePart },
	slideRamps: { BasePart },
	canisters: { BasePart },
	explosiveCanisters: { Model },
	hazardFloor: BasePart?,
}

export type LightingEffectNames = {
	atmosphere: string,
	colorCorrection: string,
	bloom: string,
	sunRays: string,
}

export type WorldData = {
	lobbySpawn: CFrame,
	pads: { PadRef },
	arenas: { [string]: ArenaRef },
	rangeBots: { Model },
	leaderboardGui: SurfaceGui?,
	lightingEffects: LightingEffectNames,
}

type ArchLayers = {
	primary: Folder,
	sub: Folder,
	joinery: Folder,
	micro: Folder,
}

-- Cohesive Holo-Sport Architectural Palette (10-25% disciplined tonal value shifts)
local COL_SLATE = Color3.fromRGB(22, 27, 38)
local COL_SLATE_MID = Color3.fromRGB(36, 44, 60)
local COL_SLATE_DARK = Color3.fromRGB(14, 18, 26)
local COL_CONCRETE = Color3.fromRGB(230, 236, 245)
local COL_CONCRETE_MID = Color3.fromRGB(202, 210, 224)
local COL_WARM_CONCRETE = Color3.fromRGB(218, 222, 230)
local COL_TITANIUM = Color3.fromRGB(109, 120, 140)
local COL_GLASS = Color3.fromRGB(26, 44, 64)
local COL_ASPHALT = Color3.fromRGB(32, 37, 48)
local COL_WATER = Color3.fromRGB(10, 68, 108)

local COL_CYAN = Color3.fromRGB(0, 229, 255)
local COL_SKY = Color3.fromRGB(56, 189, 248)
local COL_AMBER = Color3.fromRGB(255, 152, 32)
local COL_GOLD = Color3.fromRGB(255, 200, 32)
local COL_MINT = Color3.fromRGB(54, 242, 154)
local COL_CORAL = Color3.fromRGB(255, 84, 68)

local LIGHTING_NAMES: LightingEffectNames = {
	atmosphere = "RisevalsAtmosphere",
	colorCorrection = "RisevalsColorCorrection",
	bloom = "RisevalsBloom",
	sunRays = "RisevalsSunRays",
}

local WorldBuilder = {}

-- ============================================================================
-- LOW-LEVEL & 4-LAYER ARCHITECTURAL HELPERS
-- ============================================================================

local function createLayers(parent: Instance): ArchLayers
	local primary = Instance.new("Folder")
	primary.Name = "PrimaryFrame"
	primary.Parent = parent

	local sub = Instance.new("Folder")
	sub.Name = "StructuralSubAssemblies"
	sub.Parent = parent

	local joinery = Instance.new("Folder")
	joinery.Name = "MechanicalJoinery"
	joinery.Parent = parent

	local micro = Instance.new("Folder")
	micro.Name = "SurfaceMicroDetails"
	micro.Parent = parent

	return {
		primary = primary,
		sub = sub,
		joinery = joinery,
		micro = micro,
	}
end

local function makePart(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?,
	transparency: number?,
	canCollide: boolean?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = if canCollide ~= nil then canCollide else true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if transparency ~= nil then
		p.Transparency = transparency
	end
	p.Parent = parent
	return p
end

local function makeWedge(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?
): WedgePart
	local w = Instance.new("WedgePart")
	w.Name = name
	w.Size = size
	w.CFrame = cf
	w.Color = color
	w.Material = material or Enum.Material.SmoothPlastic
	w.Anchored = true
	w.CanCollide = true
	w.TopSurface = Enum.SurfaceType.Smooth
	w.BottomSurface = Enum.SurfaceType.Smooth
	w.Parent = parent
	return w
end

local function attachPointLight(parent: BasePart, color: Color3, brightness: number, range: number): PointLight
	local light = Instance.new("PointLight")
	light.Name = "FixtureLight"
	light.Color = color
	light.Brightness = brightness
	light.Range = range
	light.Shadows = false
	CollectionService:AddTag(light, "ArenaLight")
	light.Parent = parent
	return light
end

local function attachSurfaceLight(parent: BasePart, face: Enum.NormalId, color: Color3, brightness: number, range: number): SurfaceLight
	local light = Instance.new("SurfaceLight")
	light.Name = "CourtFloodLight"
	light.Face = face
	light.Color = color
	light.Brightness = brightness
	light.Range = range
	light.Angle = 110
	light.Shadows = false
	CollectionService:AddTag(light, "ArenaLight")
	light.Parent = parent
	return light
end

local function addSign(adorn: BasePart, text: string, accent: Color3, studsUp: number?): TextLabel
	local bb = Instance.new("BillboardGui")
	bb.Name = "Sign"
	bb.Size = UDim2.fromOffset(240, 70)
	bb.StudsOffset = Vector3.new(0, studsUp or 6.0, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 140

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = COL_SLATE_DARK
	bg.BackgroundTransparency = 0.12
	bg.BorderSizePixel = 0
	bg.Parent = bb

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = bg

	local stroke = Instance.new("UIStroke")
	stroke.Color = accent
	stroke.Thickness = 2
	stroke.Parent = bg

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = Color3.fromRGB(244, 248, 255)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.Parent = bg

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 6)
	pad.Parent = lbl

	bb.Parent = adorn
	return lbl
end

local function addArchPillar(layers: ArchLayers, name: string, basePos: Vector3, height: number, width: number, accent: Color3)
	-- L1: Main structural column shaft
	makePart(layers.primary, `{name}_Shaft`, Vector3.new(width, height, width), CFrame.new(basePos + Vector3.new(0, height * 0.5, 0)), COL_SLATE, Enum.Material.Concrete)
	-- L2: Stepped Plinth base + Architectural Capital crown
	makePart(layers.sub, `{name}_Plinth`, Vector3.new(width + 1.4, 1.8, width + 1.4), CFrame.new(basePos + Vector3.new(0, 0.9, 0)), COL_SLATE_MID, Enum.Material.Metal)
	makePart(layers.sub, `{name}_Capital`, Vector3.new(width + 1.6, 1.6, width + 1.6), CFrame.new(basePos + Vector3.new(0, height - 0.8, 0)), COL_CONCRETE_MID, Enum.Material.SmoothPlastic)
	-- L3: Brushed titanium mid collar & corner flange brackets
	makePart(layers.joinery, `{name}_MidCollar`, Vector3.new(width + 0.5, 0.8, width + 0.5), CFrame.new(basePos + Vector3.new(0, height * 0.52, 0)), COL_TITANIUM, Enum.Material.Metal)
	makePart(layers.joinery, `{name}_TopCollar`, Vector3.new(width + 0.6, 0.5, width + 0.6), CFrame.new(basePos + Vector3.new(0, height - 1.85, 0)), COL_TITANIUM, Enum.Material.Metal)
	-- L4: Flush luminous accent trim band near crown (0.20 stud proud, zero z-fighting)
	makePart(layers.micro, `{name}_GlowBand`, Vector3.new(width + 0.3, 0.45, width + 0.3), CFrame.new(basePos + Vector3.new(0, height - 2.45, 0)), accent, Enum.Material.Neon, nil, false)
end

local function addCoverBarricade(layers: ArchLayers, name: string, cf: CFrame, size: Vector3, accent: Color3)
	-- L1: Matte carbon core wall
	makePart(layers.primary, `{name}_Core`, size, cf, COL_SLATE, Enum.Material.Concrete)
	-- L2: Stepped floor curb + beveled off-white upper fascia cap
	makePart(layers.sub, `{name}_Curb`, Vector3.new(size.X + 0.6, 0.9, size.Z + 0.6), cf * CFrame.new(0, -size.Y * 0.5 + 0.45, 0), COL_SLATE_DARK, Enum.Material.Metal)
	makePart(layers.sub, `{name}_Cap`, Vector3.new(size.X + 0.35, 0.65, size.Z + 0.35), cf * CFrame.new(0, size.Y * 0.5 + 0.32, 0), COL_CONCRETE, Enum.Material.SmoothPlastic)
	-- L3: Titanium end-cap vertical ribs
	for _, side in { -1, 1 } do
		makePart(layers.joinery, `{name}_Rib{side}`, Vector3.new(0.5, size.Y - 0.8, size.Z + 0.25), cf * CFrame.new(side * (size.X * 0.5 - 0.1), 0, 0), COL_TITANIUM, Enum.Material.Metal)
	end
	-- L4: Recessed luminous neon alignment strip just below cap
	makePart(layers.micro, `{name}_NeonRail`, Vector3.new(size.X - 0.8, 0.24, size.Z + 0.22), cf * CFrame.new(0, size.Y * 0.5 - 0.25, 0), accent, Enum.Material.Neon, nil, false)
end

local function addSlideRamp(layers: ArchLayers, name: string, size: Vector3, cf: CFrame, accent: Color3, outRamps: { BasePart })
	-- Flush smooth WedgePart tagged SlideRamp for zero-snag super momentum!
	local ramp = makeWedge(layers.primary, name, size, cf, COL_CONCRETE_MID, Enum.Material.SmoothPlastic)
	ramp:SetAttribute("RampBoostMultiplier", GameConfig.rampSlideMultiplier or 1.38)
	CollectionService:AddTag(ramp, "SlideRamp")
	table.insert(outRamps, ramp)

	-- Beveled non-snagging side curbs & glowing speed guide strips outside ramp surface
	local slopeLen = math.sqrt(size.Y * size.Y + size.Z * size.Z)
	local slopePitch = math.atan2(size.Y, size.Z)
	for _, side in { -1, 1 } do
		local curbX = side * (size.X * 0.5 + 0.45)
		makeWedge(layers.sub, `{name}_Curb{side}`, Vector3.new(0.9, size.Y + 0.5, size.Z), cf * CFrame.new(curbX, 0.25, 0), COL_SLATE_MID, Enum.Material.Metal)
		makePart(
			layers.micro,
			`{name}_GlowRail{side}`,
			Vector3.new(0.25, 0.22, slopeLen - 0.8),
			cf * CFrame.new(curbX, 0.55, 0) * CFrame.Angles(slopePitch, 0, 0),
			accent,
			Enum.Material.Neon,
			nil,
			false
		)
	end
end

local function addJumpPad(layers: ArchLayers, name: string, floorPos: Vector3, accent: Color3, boost: number, outJumpPads: { BasePart }): BasePart
	-- L1 & L2: Recessed beveled carbon housing + titanium corner brackets
	makePart(layers.sub, `{name}_Housing`, Vector3.new(9.6, 0.65, 9.6), CFrame.new(floorPos + Vector3.new(0, 0.32, 0)), COL_SLATE, Enum.Material.Metal)
	for _, cx in { -4.4, 4.4 } do
		for _, cz in { -4.4, 4.4 } do
			makePart(layers.joinery, `{name}_Clamp_{cx}_{cz}`, Vector3.new(1.2, 0.85, 1.2), CFrame.new(floorPos + Vector3.new(cx, 0.42, cz)), COL_TITANIUM, Enum.Material.Metal)
		end
	end
	-- L3 & L4: Glowing Neon Bounce Plate tagged JumpPad
	local pad = makePart(layers.micro, name, Vector3.new(7.8, 0.40, 7.8), CFrame.new(floorPos + Vector3.new(0, 0.72, 0)), accent, Enum.Material.Neon)
	pad:SetAttribute("JumpBoost", boost)
	CollectionService:AddTag(pad, "JumpPad")
	attachPointLight(pad, accent, 1.2, 20)
	table.insert(outJumpPads, pad)
	return pad
end

local function addSupplyCrate(layers: ArchLayers, name: string, cf: CFrame, size: Vector3, accent: Color3)
	makePart(layers.primary, `{name}_Body`, size, cf, COL_SLATE_MID, Enum.Material.Metal)
	makePart(layers.sub, `{name}_Panel`, Vector3.new(size.X - 0.8, size.Y - 1.2, size.Z + 0.25), cf, COL_CONCRETE, Enum.Material.SmoothPlastic, nil, false)
	makePart(layers.sub, `{name}_PanelSide`, Vector3.new(size.X + 0.25, size.Y - 1.2, size.Z - 0.8), cf, COL_CONCRETE, Enum.Material.SmoothPlastic, nil, false)
	makePart(layers.joinery, `{name}_TopRim`, Vector3.new(size.X + 0.35, 0.55, size.Z + 0.35), cf * CFrame.new(0, size.Y * 0.5 - 0.2, 0), COL_TITANIUM, Enum.Material.Metal)
	makePart(layers.micro, `{name}_Latch`, Vector3.new(size.X * 0.45, 0.26, size.Z + 0.38), cf * CFrame.new(0, size.Y * 0.22, 0), accent, Enum.Material.Neon, nil, false)
end

local function addOverheadTruss(layers: ArchLayers, name: string, centerPos: Vector3, spanX: number, accent: Color3)
	-- Twin steel chords + vertical web spacers + court floodlight strip
	makePart(layers.joinery, `{name}_BotChord`, Vector3.new(spanX, 1.1, 1.6), CFrame.new(centerPos), COL_SLATE_MID, Enum.Material.Metal, nil, false)
	makePart(layers.joinery, `{name}_TopChord`, Vector3.new(spanX, 1.1, 1.6), CFrame.new(centerPos + Vector3.new(0, 4.2, 0)), COL_TITANIUM, Enum.Material.Metal, nil, false)
	local strutCount = math.max(3, math.floor(spanX / 24))
	for i = 0, strutCount do
		local x = -spanX * 0.46 + (spanX * 0.92) * (i / strutCount)
		makePart(layers.joinery, `{name}_Web_{i}`, Vector3.new(0.8, 4.2, 1.2), CFrame.new(centerPos + Vector3.new(x, 2.1, 0)), COL_TITANIUM, Enum.Material.Metal, nil, false)
	end
	local lamp = makePart(layers.micro, `{name}_LampBar`, Vector3.new(spanX * 0.58, 0.35, 1.0), CFrame.new(centerPos + Vector3.new(0, -0.68, 0)), Color3.fromRGB(238, 246, 255), Enum.Material.Neon, nil, false)
	attachSurfaceLight(lamp, Enum.NormalId.Bottom, Color3.fromRGB(235, 245, 255), 1.4, 55)
	makePart(layers.micro, `{name}_AccentBar`, Vector3.new(spanX * 0.28, 0.28, 1.85), CFrame.new(centerPos + Vector3.new(0, 4.85, 0)), accent, Enum.Material.Neon, nil, false)
end

local function addExplosiveCanister(
	layers: ArchLayers,
	name: string,
	basePos: Vector3,
	hp: number,
	damage: number,
	outCanisterParts: { BasePart },
	outCanisterModels: { Model }
)
	local m = Instance.new("Model")
	m.Name = name
	local cf = CFrame.new(basePos + Vector3.new(0, 2.3, 0))

	-- Primary hitbox cylinder (direct child, tagged ExplosiveCanister for CombatService raycasts!)
	local body = Instance.new("Part")
	body.Name = "CanisterCore"
	body.Shape = Enum.PartType.Cylinder
	body.Size = Vector3.new(4.2, 2.6, 2.6)
	body.CFrame = cf * CFrame.Angles(0, 0, math.rad(90))
	body.Color = COL_CORAL
	body.Material = Enum.Material.Metal
	body.Anchored = true
	body.CanCollide = true
	body.TopSurface = Enum.SurfaceType.Smooth
	body.BottomSurface = Enum.SurfaceType.Smooth
	body:SetAttribute("Hp", hp)
	body:SetAttribute("MaxHp", hp)
	body:SetAttribute("Health", hp)
	body:SetAttribute("MaxHealth", hp)
	body:SetAttribute("Damage", damage)
	body:SetAttribute("ExplosionDamage", damage)
	body:SetAttribute("Radius", 16)
	body:SetAttribute("ExplosionRadius", 16)
	body:SetAttribute("HomeCFrame", cf)
	body.Parent = m

	-- Top/Bottom titanium armored caps + glowing amber energy band + 4 protective ribs
	local capTop = makePart(m, "CapTop", Vector3.new(0.55, 2.95, 2.95), cf * CFrame.new(0, 2.0, 0) * CFrame.Angles(0, 0, math.rad(90)), COL_SLATE, Enum.Material.Metal)
	capTop.Shape = Enum.PartType.Cylinder
	local capBot = makePart(m, "CapBot", Vector3.new(0.55, 2.95, 2.95), cf * CFrame.new(0, -2.0, 0) * CFrame.Angles(0, 0, math.rad(90)), COL_SLATE, Enum.Material.Metal)
	capBot.Shape = Enum.PartType.Cylinder
	local glow = makePart(m, "HazardRing", Vector3.new(0.75, 2.82, 2.82), cf * CFrame.Angles(0, 0, math.rad(90)), COL_AMBER, Enum.Material.Neon, nil, false)
	glow.Shape = Enum.PartType.Cylinder
	attachPointLight(glow, COL_AMBER, 1.1, 14)

	for i = 0, 3 do
		local ang = math.rad(i * 90 + 45)
		makePart(m, `CageRib_{i}`, Vector3.new(0.28, 4.1, 0.28), cf * CFrame.new(math.cos(ang) * 1.42, 0, math.sin(ang) * 1.42), COL_TITANIUM, Enum.Material.Metal, nil, false)
	end

	m.PrimaryPart = body
	m:SetAttribute("Hp", hp)
	m:SetAttribute("MaxHp", hp)
	m:SetAttribute("Damage", damage)
	m:SetAttribute("Radius", 16)
	CollectionService:AddTag(body, "ExplosiveCanister")
	CollectionService:AddTag(m, "ExplosiveCanister")
	m.Parent = layers.sub

	table.insert(outCanisterParts, body)
	table.insert(outCanisterModels, m)
end

local function makeArenaBarrier(layers: ArchLayers, name: string, size: Vector3, cf: CFrame, color: Color3): BasePart
	local bar = makePart(layers.micro, name, size, cf, color, Enum.Material.ForceField, 0.42, true)
	CollectionService:AddTag(bar, "ArenaBarrier")
	return bar
end

-- ============================================================================
-- LIGHTING & ATMOSPHERE CONFIGURATION (FUTURE + NAMED EFFECTS FOR LOW-GFX)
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

	-- Clean any stale post-processing effects cleanly before recreating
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

	-- All BaseParts kept direct children of Model so PivotTo AND descendant/child strafe work cleanly!
	local hrp = makePart(bot, "HumanoidRootPart", Vector3.new(2.2, 2.6, 1.25), spawnCf, COL_SLATE, Enum.Material.SmoothPlastic, nil, true)
	makePart(bot, "TorsoArmor", Vector3.new(2.4, 2.2, 1.38), spawnCf * CFrame.new(0, 0.15, 0), COL_CONCRETE, Enum.Material.SmoothPlastic, nil, false)
	makePart(bot, "ChestPlate", Vector3.new(1.8, 1.3, 1.48), spawnCf * CFrame.new(0, 0.35, 0), COL_SLATE_MID, Enum.Material.Metal, nil, false)
	makePart(bot, "HoloCore", Vector3.new(0.85, 0.85, 1.54), spawnCf * CFrame.new(0, 0.35, 0), COL_CORAL, Enum.Material.Neon, nil, false)
	-- Beveled shoulder pauldrons & leg pedestals
	makePart(bot, "ShoulderL", Vector3.new(0.85, 0.85, 1.35), spawnCf * CFrame.new(-1.55, 0.85, 0), COL_TITANIUM, Enum.Material.Metal, nil, false)
	makePart(bot, "ShoulderR", Vector3.new(0.85, 0.85, 1.35), spawnCf * CFrame.new(1.55, 0.85, 0), COL_TITANIUM, Enum.Material.Metal, nil, false)
	makePart(bot, "LegL", Vector3.new(0.82, 2.1, 0.92), spawnCf * CFrame.new(-0.56, -2.25, 0), COL_SLATE_DARK, Enum.Material.Metal, nil, false)
	makePart(bot, "LegR", Vector3.new(0.82, 2.1, 0.92), spawnCf * CFrame.new(0.56, -2.25, 0), COL_SLATE_DARK, Enum.Material.Metal, nil, false)
	makePart(bot, "KneeAccentL", Vector3.new(0.86, 0.25, 0.98), spawnCf * CFrame.new(-0.56, -2.15, 0), COL_CORAL, Enum.Material.Neon, nil, false)
	makePart(bot, "KneeAccentR", Vector3.new(0.86, 0.25, 0.98), spawnCf * CFrame.new(0.56, -2.15, 0), COL_CORAL, Enum.Material.Neon, nil, false)

	-- Sculpted Head hitbox (for crisp headshot training!) + glowing visor + antenna fin
	makePart(bot, "Head", Vector3.new(1.42, 1.42, 1.42), spawnCf * CFrame.new(0, 2.18, 0), COL_CONCRETE, Enum.Material.SmoothPlastic, nil, true)
	makePart(bot, "HelmetCrown", Vector3.new(1.50, 0.42, 1.50), spawnCf * CFrame.new(0, 2.74, 0), COL_SLATE, Enum.Material.Metal, nil, false)
	makePart(bot, "Visor", Vector3.new(1.26, 0.36, 0.16), spawnCf * CFrame.new(0, 2.22, -0.70), COL_CORAL, Enum.Material.Neon, nil, false)
	makePart(bot, "AntennaFin", Vector3.new(0.14, 0.55, 0.35), spawnCf * CFrame.new(0.55, 3.05, 0.25), COL_TITANIUM, Enum.Material.Metal, nil, false)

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
-- MAP 1: SKY COURT (RIVALS: ARENA — BALANCED COMPETITIVE COURT)
-- ============================================================================

local function buildSkyCourt(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = createLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local slideRamps: { BasePart } = {}

	-- L1 & L4: Off-white competitive deck + recessed 10-stud dark carbon grid channels + cyan midfield line
	makePart(L.primary, "CourtDeck", Vector3.new(140, 4, 180), CFrame.new(ox, oy - 2, oz), COL_CONCRETE, Enum.Material.Concrete)
	for gx = -60, 60, 20 do
		makePart(L.micro, `GridX_{gx}`, Vector3.new(0.35, 0.08, 176), CFrame.new(ox + gx, oy + 0.03, oz), COL_SLATE_MID, Enum.Material.SmoothPlastic, nil, false)
	end
	for gz = -80, 80, 20 do
		if gz ~= 0 then
			makePart(L.micro, `GridZ_{gz}`, Vector3.new(136, 0.08, 0.35), CFrame.new(ox, oy + 0.03, oz + gz), COL_SLATE_MID, Enum.Material.SmoothPlastic, nil, false)
		end
	end
	makePart(L.micro, "MidfieldLine", Vector3.new(136, 0.14, 1.6), CFrame.new(ox, oy + 0.06, oz), COL_CYAN, Enum.Material.Neon, nil, false)
	makePart(L.micro, "CenterRing", Vector3.new(20, 0.12, 20), CFrame.new(ox, oy + 0.05, oz), COL_SLATE, Enum.Material.SmoothPlastic, nil, false)

	-- Perimeter smoked-glass spectator walls + concrete lower apron + 6 structural corner/mid columns
	makePart(L.primary, "WallApronW", Vector3.new(4, 10, 184), CFrame.new(ox - 72, oy + 5, oz), COL_SLATE, Enum.Material.Concrete)
	makePart(L.primary, "WallApronE", Vector3.new(4, 10, 184), CFrame.new(ox + 72, oy + 5, oz), COL_SLATE, Enum.Material.Concrete)
	makePart(L.primary, "WallN", Vector3.new(148, 36, 4), CFrame.new(ox, oy + 18, oz - 92), COL_SLATE, Enum.Material.Concrete)
	makePart(L.primary, "WallS", Vector3.new(148, 36, 4), CFrame.new(ox, oy + 18, oz + 92), COL_SLATE, Enum.Material.Concrete)
	makePart(L.sub, "SpectatorGlassW", Vector3.new(1.2, 24, 180), CFrame.new(ox - 71.5, oy + 22, oz), COL_GLASS, Enum.Material.Glass, 0.58)
	makePart(L.sub, "SpectatorGlassE", Vector3.new(1.2, 24, 180), CFrame.new(ox + 71.5, oy + 22, oz), COL_GLASS, Enum.Material.Glass, 0.58)
	makePart(L.micro, "TeamTrimN", Vector3.new(132, 0.75, 0.8), CFrame.new(ox, oy + 24, oz - 89.6), COL_CYAN, Enum.Material.Neon, nil, false)
	makePart(L.micro, "TeamTrimS", Vector3.new(132, 0.75, 0.8), CFrame.new(ox, oy + 24, oz + 89.6), COL_AMBER, Enum.Material.Neon, nil, false)

	for _, px in { -70, 70 } do
		for _, pz in { -88, 0, 88 } do
			local acc = if pz < 0 then COL_CYAN elseif pz > 0 then COL_AMBER else COL_SKY
			addArchPillar(L, `Pillar_{px}_{pz}`, Vector3.new(ox + px, oy, oz + pz), 36, 5.2, acc)
		end
	end
	addOverheadTruss(L, "TrussMid", Vector3.new(ox, oy + 36, oz), 144, COL_CYAN)
	addOverheadTruss(L, "TrussN", Vector3.new(ox, oy + 36, oz - 54), 144, COL_CYAN)
	addOverheadTruss(L, "TrussS", Vector3.new(ox, oy + 36, oz + 54), 144, COL_AMBER)

	-- Elevated Central Showcase Platform + Twin Flush North/South Slide Ramps
	makePart(L.primary, "CenterDeck", Vector3.new(34, 10, 30), CFrame.new(ox, oy + 5, oz), COL_SLATE_MID, Enum.Material.SmoothPlastic)
	makePart(L.sub, "CenterCap", Vector3.new(35, 0.8, 31), CFrame.new(ox, oy + 10.2, oz), COL_CONCRETE, Enum.Material.Concrete)
	makePart(L.micro, "CenterEdgeN", Vector3.new(34.6, 0.35, 0.45), CFrame.new(ox, oy + 9.75, oz - 15.2), COL_CYAN, Enum.Material.Neon, nil, false)
	makePart(L.micro, "CenterEdgeS", Vector3.new(34.6, 0.35, 0.45), CFrame.new(ox, oy + 9.75, oz + 15.2), COL_AMBER, Enum.Material.Neon, nil, false)
	addSlideRamp(L, "CenterRampN", Vector3.new(16, 10.4, 24), CFrame.new(ox, oy + 5.2, oz - 27), COL_CYAN, slideRamps)
	addSlideRamp(L, "CenterRampS", Vector3.new(16, 10.4, 24), CFrame.new(ox, oy + 5.2, oz + 27) * CFrame.Angles(0, math.pi, 0), COL_AMBER, slideRamps)

	-- Twin East/West High-Ground Catwalks (+14 studs) with Smooth 22deg Slide-Jump Ramps & L-Shaped Cover Monoliths
	for _, side in { -1, 1 } do
		local sx = ox + side * 54
		makePart(L.primary, `SideCatwalk_{side}`, Vector3.new(24, 14, 48), CFrame.new(sx, oy + 7, oz), COL_SLATE_MID, Enum.Material.Concrete)
		makePart(L.sub, `SideDeckTop_{side}`, Vector3.new(24.6, 0.8, 48.6), CFrame.new(sx, oy + 14.2, oz), COL_CONCRETE, Enum.Material.SmoothPlastic)
		makePart(L.micro, `SideRail_{side}`, Vector3.new(0.45, 0.45, 48), CFrame.new(sx - side * 12.1, oy + 13.8, oz), COL_SKY, Enum.Material.Neon, nil, false)
		addSlideRamp(L, `SideRampN_{side}`, Vector3.new(20, 14.4, 30), CFrame.new(sx, oy + 7.2, oz - 39), COL_CYAN, slideRamps)
		addSlideRamp(L, `SideRampS_{side}`, Vector3.new(20, 14.4, 30), CFrame.new(sx, oy + 7.2, oz + 39) * CFrame.Angles(0, math.pi, 0), COL_AMBER, slideRamps)

		-- Symmetrical L-shaped mid cover monoliths (head-glitch peeks + clean flanking)
		addCoverBarricade(L, `MidMonolithN_{side}`, CFrame.new(ox + side * 24, oy + 4.2, oz - 48), Vector3.new(13, 8.4, 4.2), COL_CYAN)
		addCoverBarricade(L, `MidWingN_{side}`, CFrame.new(ox + side * 30, oy + 3.2, oz - 42), Vector3.new(3.8, 6.4, 10), COL_CYAN)
		addCoverBarricade(L, `MidMonolithS_{side}`, CFrame.new(ox + side * 24, oy + 4.2, oz + 48), Vector3.new(13, 8.4, 4.2), COL_AMBER)
		addCoverBarricade(L, `MidWingS_{side}`, CFrame.new(ox + side * 30, oy + 3.2, oz + 42), Vector3.new(3.8, 6.4, 10), COL_AMBER)
	end

	local barA = makeArenaBarrier(L, "BarrierA", Vector3.new(136, 26, 1.5), CFrame.new(ox, oy + 13, oz - 64), COL_CYAN)
	local barB = makeArenaBarrier(L, "BarrierB", Vector3.new(136, 26, 1.5), CFrame.new(ox, oy + 13, oz + 64), COL_AMBER)

	return {
		id = def.id,
		folder = f,
		teamASpawns = {
			CFrame.new(ox, oy + 4, oz - 78),
			CFrame.new(ox - 16, oy + 4, oz - 78),
			CFrame.new(ox + 16, oy + 4, oz - 78),
		},
		teamBSpawns = {
			CFrame.new(ox, oy + 4, oz + 78) * CFrame.Angles(0, math.pi, 0),
			CFrame.new(ox - 16, oy + 4, oz + 78) * CFrame.Angles(0, math.pi, 0),
			CFrame.new(ox + 16, oy + 4, oz + 78) * CFrame.Angles(0, math.pi, 0),
		},
		barriers = { barA, barB },
		jumpPads = {},
		slideRamps = slideRamps,
		canisters = {},
		explosiveCanisters = {},
		hazardFloor = nil,
	}
end

-- ============================================================================
-- MAP 2: NEON BLOCKS (RIVALS: PLAYGROUND + BACKROOMS CQB MAZE)
-- ============================================================================

local function buildNeonBlocks(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = createLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local jumpPads: { BasePart } = {}

	-- L1: Dark carbon-slate court floor + glowing CQB lane strips
	makePart(L.primary, "CqbFloor", Vector3.new(120, 4, 136), CFrame.new(ox, oy - 2, oz), COL_SLATE, Enum.Material.SmoothPlastic)
	for _, lx in { -32, 0, 32 } do
		makePart(L.micro, `LaneStrip_{lx}`, Vector3.new(0.45, 0.08, 128), CFrame.new(ox + lx, oy + 0.04, oz), COL_MINT, Enum.Material.Neon, nil, false)
	end

	-- Perimeter Arena Walls + Architectural Columns + Recessed Overhead Light Beams
	makePart(L.primary, "WallW", Vector3.new(4, 32, 140), CFrame.new(ox - 62, oy + 16, oz), COL_SLATE_DARK, Enum.Material.Concrete)
	makePart(L.primary, "WallE", Vector3.new(4, 32, 140), CFrame.new(ox + 62, oy + 16, oz), COL_SLATE_DARK, Enum.Material.Concrete)
	makePart(L.primary, "WallN", Vector3.new(128, 32, 4), CFrame.new(ox, oy + 16, oz - 70), COL_SLATE_DARK, Enum.Material.Concrete)
	makePart(L.primary, "WallS", Vector3.new(128, 32, 4), CFrame.new(ox, oy + 16, oz + 70), COL_SLATE_DARK, Enum.Material.Concrete)

	for _, px in { -58, 58 } do
		for _, pz in { -66, 0, 66 } do
			addArchPillar(L, `CqbPillar_{px}_{pz}`, Vector3.new(ox + px, oy, oz + pz), 32, 4.4, if pz <= 0 then COL_MINT else COL_AMBER)
		end
	end
	addOverheadTruss(L, "CqbTrussN", Vector3.new(ox, oy + 30, oz - 28), 122, COL_MINT)
	addOverheadTruss(L, "CqbTrussS", Vector3.new(ox, oy + 30, oz + 28), 122, COL_AMBER)

	-- Mirrored Partition Maze (11 studs tall — climbable via JumpPads!)
	local partitions = {
		{ x = 0, z = 0, sx = 18, sy = 11, sz = 16, acc = COL_CYAN },
		{ x = -28, z = -22, sx = 16, sy = 11, sz = 4, acc = COL_MINT },
		{ x = 28, z = -22, sx = 16, sy = 11, sz = 4, acc = COL_MINT },
		{ x = -28, z = 22, sx = 16, sy = 11, sz = 4, acc = COL_AMBER },
		{ x = 28, z = 22, sx = 16, sy = 11, sz = 4, acc = COL_AMBER },
		{ x = -38, z = 0, sx = 4, sy = 11, sz = 24, acc = COL_CYAN },
		{ x = 38, z = 0, sx = 4, sy = 11, sz = 24, acc = COL_CYAN },
	}
	for i, pt in partitions do
		local cf = CFrame.new(ox + pt.x, oy + pt.sy * 0.5, oz + pt.z)
		makePart(L.primary, `Partition_{i}`, Vector3.new(pt.sx, pt.sy, pt.sz), cf, COL_WARM_CONCRETE, Enum.Material.Concrete)
		makePart(L.sub, `PartBase_{i}`, Vector3.new(pt.sx + 0.5, 1.0, pt.sz + 0.5), CFrame.new(ox + pt.x, oy + 0.5, oz + pt.z), COL_SLATE_MID, Enum.Material.Metal)
		makePart(L.sub, `PartCap_{i}`, Vector3.new(pt.sx + 0.4, 0.7, pt.sz + 0.4), CFrame.new(ox + pt.x, oy + pt.sy + 0.35, oz + pt.z), COL_SLATE, Enum.Material.Metal)
		makePart(L.micro, `PartNeon_{i}`, Vector3.new(pt.sx + 0.25, 0.25, pt.sz + 0.25), CFrame.new(ox + pt.x, oy + pt.sy - 0.2, oz + pt.z), pt.acc, Enum.Material.Neon, nil, false)
	end

	-- 2 Symmetrical Corner Box Rooms (Playground iconic flank chambers with doorways)
	for _, corner in { { sx = -44, sz = -44, acc = COL_MINT }, { sx = 44, sz = 44, acc = COL_AMBER } } do
		local rx, rz = ox + corner.sx, oz + corner.sz
		local inwardX = if corner.sx < 0 then 1 else -1
		local inwardZ = if corner.sz < 0 then 1 else -1
		makePart(L.sub, `BoxRoomRoof_{corner.sx}`, Vector3.new(22, 1.2, 22), CFrame.new(rx, oy + 11.4, rz), COL_SLATE_MID, Enum.Material.Metal)
		makePart(L.primary, `BoxWallA_{corner.sx}`, Vector3.new(3, 11, 12), CFrame.new(rx + inwardX * 10, oy + 5.5, rz - inwardZ * 5), COL_CONCRETE, Enum.Material.Concrete)
		makePart(L.primary, `BoxWallB_{corner.sx}`, Vector3.new(12, 11, 3), CFrame.new(rx - inwardX * 5, oy + 5.5, rz + inwardZ * 10), COL_CONCRETE, Enum.Material.Concrete)
		makePart(L.micro, `BoxTrim_{corner.sx}`, Vector3.new(22.4, 0.35, 22.4), CFrame.new(rx, oy + 12.1, rz), corner.acc, Enum.Material.Neon, nil, false)
	end

	-- 4 Symmetrical Holo-Bounce Jump Pads tucked beside partitions (vault onto 11-stud partition roofs!)
	addJumpPad(L, "JumpPad_NW", Vector3.new(ox - 18, oy, oz - 14), COL_MINT, 78, jumpPads)
	addJumpPad(L, "JumpPad_NE", Vector3.new(ox + 18, oy, oz - 14), COL_CYAN, 78, jumpPads)
	addJumpPad(L, "JumpPad_SW", Vector3.new(ox - 18, oy, oz + 14), COL_AMBER, 78, jumpPads)
	addJumpPad(L, "JumpPad_SE", Vector3.new(ox + 18, oy, oz + 14), COL_CORAL, 78, jumpPads)

	-- Modular 4-Layer Supply Crate Clusters for CQB Shotgun/SMG peeks
	addSupplyCrate(L, "Crate_N1", CFrame.new(ox - 10, oy + 2.8, oz - 34), Vector3.new(6, 5.6, 6), COL_MINT)
	addSupplyCrate(L, "Crate_N2", CFrame.new(ox + 10, oy + 2.8, oz - 34), Vector3.new(6, 5.6, 6), COL_MINT)
	addSupplyCrate(L, "Crate_S1", CFrame.new(ox - 10, oy + 2.8, oz + 34), Vector3.new(6, 5.6, 6), COL_AMBER)
	addSupplyCrate(L, "Crate_S2", CFrame.new(ox + 10, oy + 2.8, oz + 34), Vector3.new(6, 5.6, 6), COL_AMBER)

	local barA = makeArenaBarrier(L, "BarrierA", Vector3.new(116, 24, 1.5), CFrame.new(ox, oy + 12, oz - 46), COL_MINT)
	local barB = makeArenaBarrier(L, "BarrierB", Vector3.new(116, 24, 1.5), CFrame.new(ox, oy + 12, oz + 46), COL_AMBER)

	return {
		id = def.id,
		folder = f,
		teamASpawns = {
			CFrame.new(ox, oy + 4, oz - 58),
			CFrame.new(ox - 12, oy + 4, oz - 58),
			CFrame.new(ox + 12, oy + 4, oz - 58),
		},
		teamBSpawns = {
			CFrame.new(ox, oy + 4, oz + 58) * CFrame.Angles(0, math.pi, 0),
			CFrame.new(ox - 12, oy + 4, oz + 58) * CFrame.Angles(0, math.pi, 0),
			CFrame.new(ox + 12, oy + 4, oz + 58) * CFrame.Angles(0, math.pi, 0),
		},
		barriers = { barA, barB },
		jumpPads = jumpPads,
		slideRamps = {},
		canisters = {},
		explosiveCanisters = {},
		hazardFloor = nil,
	}
end

-- ============================================================================
-- MAP 3: VISTA BRIDGE (RIVALS: BRIDGE — SEOUL HANGANG WITH CENTRAL BUS)
-- ============================================================================

local function buildVistaBridge(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = createLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]

	-- L1: Long 240-stud Asphalt Highway Deck + Raised Pedestrian Sidewalks (+1.5 studs)
	makePart(L.primary, "RoadwayDeck", Vector3.new(76, 4, 240), CFrame.new(ox, oy - 2, oz), COL_ASPHALT, Enum.Material.Concrete)
	makePart(L.sub, "SidewalkW", Vector3.new(17, 5.5, 240), CFrame.new(ox - 46.5, oy - 1.25, oz), COL_CONCRETE_MID, Enum.Material.Concrete)
	makePart(L.sub, "SidewalkE", Vector3.new(17, 5.5, 240), CFrame.new(ox + 46.5, oy - 1.25, oz), COL_CONCRETE_MID, Enum.Material.Concrete)
	-- Crisp Holo-Lane Dashed Road Markings
	for zOff = -100, 100, 20 do
		makePart(L.micro, `LaneDashC_{zOff}`, Vector3.new(1.1, 0.08, 10), CFrame.new(ox, oy + 0.04, oz + zOff), COL_GOLD, Enum.Material.Neon, nil, false)
		makePart(L.micro, `LaneEdgeW_{zOff}`, Vector3.new(0.55, 0.08, 18), CFrame.new(ox - 34, oy + 0.04, oz + zOff), COL_CONCRETE, Enum.Material.SmoothPlastic, nil, false)
		makePart(L.micro, `LaneEdgeE_{zOff}`, Vector3.new(0.55, 0.08, 18), CFrame.new(ox + 34, oy + 0.04, oz + zOff), COL_CONCRETE, Enum.Material.SmoothPlastic, nil, false)
	end

	-- Iconic Centerpiece: 4-Layer Climbable Holo-Sport Electric Transit Shuttle Bus (14 x 34 x 12)
	local busCf = CFrame.new(ox, oy + 6.2, oz) * CFrame.Angles(0, math.rad(14), 0)
	makePart(L.primary, "BusChassis", Vector3.new(14, 10.6, 34), busCf, COL_AMBER, Enum.Material.SmoothPlastic)
	makePart(L.sub, "BusLowerSkirt", Vector3.new(14.4, 2.6, 34.4), busCf * CFrame.new(0, -4.1, 0), COL_SLATE, Enum.Material.Metal)
	makePart(L.sub, "BusRoofDeck", Vector3.new(13.6, 1.0, 33.4), busCf * CFrame.new(0, 5.6, 0), COL_CONCRETE, Enum.Material.SmoothPlastic)
	makePart(L.sub, "BusCabinGlass", Vector3.new(14.3, 4.2, 26.5), busCf * CFrame.new(0, 1.2, 0), COL_GLASS, Enum.Material.Glass, 0.35, false)
	makePart(L.sub, "BusWindshieldF", Vector3.new(12.2, 4.5, 0.6), busCf * CFrame.new(0, 1.2, -16.9), COL_GLASS, Enum.Material.Glass, 0.30, false)
	makePart(L.sub, "BusWindshieldR", Vector3.new(12.2, 4.5, 0.6), busCf * CFrame.new(0, 1.2, 16.9), COL_GLASS, Enum.Material.Glass, 0.30, false)
	-- Roof AC pods (extra rooftop cover!) + wheel arches + headlights/taillights
	makePart(L.joinery, "BusAC_1", Vector3.new(6.8, 1.6, 5.8), busCf * CFrame.new(0, 6.7, -6.5), COL_TITANIUM, Enum.Material.Metal)
	makePart(L.joinery, "BusAC_2", Vector3.new(6.8, 1.6, 5.8), busCf * CFrame.new(0, 6.7, 6.5), COL_TITANIUM, Enum.Material.Metal)
	for _, wx in { -6.8, 6.8 } do
		for _, wz in { -10.5, 10.5 } do
			local wheel = makePart(L.joinery, `BusWheel_{wx}_{wz}`, Vector3.new(1.8, 3.6, 3.6), busCf * CFrame.new(wx, -4.4, wz), COL_SLATE_DARK, Enum.Material.SmoothPlastic)
			wheel.Shape = Enum.PartType.Cylinder
		end
	end
	makePart(L.micro, "BusHeadlightL", Vector3.new(2.2, 0.85, 0.4), busCf * CFrame.new(-4.5, -2.5, -17.15), COL_CYAN, Enum.Material.Neon, nil, false)
	makePart(L.micro, "BusHeadlightR", Vector3.new(2.2, 0.85, 0.4), busCf * CFrame.new(4.5, -2.5, -17.15), COL_CYAN, Enum.Material.Neon, nil, false)
	makePart(L.micro, "BusTaillightL", Vector3.new(2.2, 0.85, 0.4), busCf * CFrame.new(-4.5, -2.5, 17.15), COL_CORAL, Enum.Material.Neon, nil, false)
	makePart(L.micro, "BusTaillightR", Vector3.new(2.2, 0.85, 0.4), busCf * CFrame.new(4.5, -2.5, 17.15), COL_CORAL, Enum.Material.Neon, nil, false)

	-- Symmetrical Jersey Barriers, Spawn Cover Pillars, Flank Kiosks, Twin Suspension Pylons & Team Gantries
	for _, dir in { -1, 1 } do
		local teamCol = if dir < 0 then COL_CYAN else COL_CORAL
		-- Roadside Jersey Barriers & Angled Crossing Cover
		addCoverBarricade(L, `JerseyIn_{dir}`, CFrame.new(ox - dir * 18, oy + 2.8, oz + dir * 38), Vector3.new(14, 5.6, 3.6), teamCol)
		addCoverBarricade(L, `JerseyOut_{dir}`, CFrame.new(ox + dir * 22, oy + 2.8, oz + dir * 56), Vector3.new(14, 5.6, 3.6), teamCol)
		addCoverBarricade(L, `SpawnCover_{dir}`, CFrame.new(ox, oy + 4.4, oz + dir * 82), Vector3.new(20, 8.8, 4.4), teamCol)
		-- Sidewalk Flank Kiosks (with roof cover)
		for _, side in { -1, 1 } do
			addSupplyCrate(L, `Kiosk_{dir}_{side}`, CFrame.new(ox + side * 44, oy + 5.2, oz + dir * 32), Vector3.new(8, 7.6, 12), teamCol)
		end

		-- Towering Brushed Titanium Suspension Pylons + Diagonal Stay Cables
		for _, sx in { -53, 53 } do
			local pylonZ = oz + dir * 68
			addArchPillar(L, `BridgePylon_{dir}_{sx}`, Vector3.new(ox + sx, oy, pylonZ), 52, 5.6, teamCol)
			for _, cableOff in { -32, 32 } do
				local pTop = Vector3.new(ox + sx, oy + 48, pylonZ)
				local pDeck = Vector3.new(ox + sx, oy + 2, pylonZ + cableOff)
				local diff = pDeck - pTop
				local cable = makePart(L.joinery, `StayCable_{dir}_{sx}_{cableOff}`, Vector3.new(0.45, 0.45, diff.Magnitude), CFrame.lookAt(pTop + diff * 0.5, pDeck), COL_TITANIUM, Enum.Material.Metal, nil, false)
				cable.CastShadow = false
			end
		end

		-- Overhead Team Highway Gantry Arch
		addOverheadTruss(L, `HighwayGantry_{dir}`, Vector3.new(ox, oy + 26, oz + dir * 68), 108, teamCol)
	end

	-- Side Safety Parapets + Translucent Containment Glass + End Walls
	makePart(L.sub, "GuardRailW", Vector3.new(2.2, 6, 242), CFrame.new(ox - 55, oy + 3, oz), COL_SLATE_MID, Enum.Material.Metal)
	makePart(L.sub, "GuardRailE", Vector3.new(2.2, 6, 242), CFrame.new(ox + 55, oy + 3, oz), COL_SLATE_MID, Enum.Material.Metal)
	makePart(L.sub, "SideGlassW", Vector3.new(1.0, 28, 242), CFrame.new(ox - 55.2, oy + 20, oz), COL_GLASS, Enum.Material.Glass, 0.62)
	makePart(L.sub, "SideGlassE", Vector3.new(1.0, 28, 242), CFrame.new(ox + 55.2, oy + 20, oz), COL_GLASS, Enum.Material.Glass, 0.62)
	makePart(L.primary, "BridgeEndN", Vector3.new(114, 34, 4), CFrame.new(ox, oy + 17, oz - 122), COL_SLATE, Enum.Material.Concrete)
	makePart(L.primary, "BridgeEndS", Vector3.new(114, 34, 4), CFrame.new(ox, oy + 17, oz + 122), COL_SLATE, Enum.Material.Concrete)

	local barA = makeArenaBarrier(L, "BarrierA", Vector3.new(108, 28, 1.5), CFrame.new(ox, oy + 14, oz - 92), COL_CYAN)
	local barB = makeArenaBarrier(L, "BarrierB", Vector3.new(108, 28, 1.5), CFrame.new(ox, oy + 14, oz + 92), COL_CORAL)

	return {
		id = def.id,
		folder = f,
		teamASpawns = {
			CFrame.new(ox, oy + 4, oz - 108),
			CFrame.new(ox - 14, oy + 4, oz - 108),
			CFrame.new(ox + 14, oy + 4, oz - 108),
		},
		teamBSpawns = {
			CFrame.new(ox, oy + 4, oz + 108) * CFrame.Angles(0, math.pi, 0),
			CFrame.new(ox - 14, oy + 4, oz + 108) * CFrame.Angles(0, math.pi, 0),
			CFrame.new(ox + 14, oy + 4, oz + 108) * CFrame.Angles(0, math.pi, 0),
		},
		barriers = { barA, barB },
		jumpPads = {},
		slideRamps = {},
		canisters = {},
		explosiveCanisters = {},
		hazardFloor = nil,
	}
end

-- ============================================================================
-- MAP 4: HARBOR DOCKS (RIVALS: DOCKS — 4 WAREHOUSES, CANISTERS & HAZARD WATER)
-- ============================================================================

local function buildWarehouse(layers: ArchLayers, name: string, centerPos: Vector3, rampFacingZ: number, accent: Color3, slideRamps: { BasePart })
	-- 2-Story Walkable Cargo Warehouse (28 x 32 x 22 studs) with open doors, upper sniper windows & roof ramp!
	local wX, wZ, h = 28, 32, 22
	-- Ground floor slab + Second-story floor deck + Rooftop deck with parapet curb
	makePart(layers.primary, `{name}_Floor2`, Vector3.new(wX - 2, 1.2, wZ - 2), CFrame.new(centerPos + Vector3.new(0, 11, 0)), COL_SLATE_MID, Enum.Material.Concrete)
	makePart(layers.primary, `{name}_Roof`, Vector3.new(wX + 1.2, 1.5, wZ + 1.2), CFrame.new(centerPos + Vector3.new(0, h, 0)), COL_CONCRETE_MID, Enum.Material.Concrete)
	-- Low rooftop parapet rails (head-glitch cover on roof!)
	makePart(layers.sub, `{name}_ParapetN`, Vector3.new(wX + 1.2, 3.2, 1.4), CFrame.new(centerPos + Vector3.new(0, h + 2.2, -wZ * 0.5)), COL_SLATE, Enum.Material.Concrete)
	makePart(layers.sub, `{name}_ParapetS`, Vector3.new(wX + 1.2, 3.2, 1.4), CFrame.new(centerPos + Vector3.new(0, h + 2.2, wZ * 0.5)), COL_SLATE, Enum.Material.Concrete)
	makePart(layers.micro, `{name}_RoofTrim`, Vector3.new(wX + 1.5, 0.35, wZ + 1.5), CFrame.new(centerPos + Vector3.new(0, h + 0.85, 0)), accent, Enum.Material.Neon, nil, false)

	-- 4 Corner Architectural Columns
	for _, cx in { -wX * 0.5 + 1.2, wX * 0.5 - 1.2 } do
		for _, cz in { -wZ * 0.5 + 1.2, wZ * 0.5 - 1.2 } do
			makePart(layers.joinery, `{name}_Col_{cx}_{cz}`, Vector3.new(2.4, h, 2.4), CFrame.new(centerPos + Vector3.new(cx, h * 0.5, cz)), COL_SLATE, Enum.Material.Metal)
		end
	end

	-- Outer Side Walls with Wide Ground Doorways (walkable interior!) & Framed Upper Sniper Windows
	for _, side in { -1, 1 } do
		local sx = side * (wX * 0.5 - 0.75)
		-- Ground wall segments leaving 10-stud center doorway open
		makePart(layers.primary, `{name}_WallG1_{side}`, Vector3.new(1.5, 10.4, 9), CFrame.new(centerPos + Vector3.new(sx, 5.2, -10)), COL_CONCRETE, Enum.Material.Concrete)
		makePart(layers.primary, `{name}_WallG2_{side}`, Vector3.new(1.5, 10.4, 9), CFrame.new(centerPos + Vector3.new(sx, 5.2, 10)), COL_CONCRETE, Enum.Material.Concrete)
		-- Second-floor wall with crisp framed open sniper window (height +14.5 to +19.5)
		makePart(layers.primary, `{name}_WallU_Bot_{side}`, Vector3.new(1.5, 3.4, wZ - 3), CFrame.new(centerPos + Vector3.new(sx, 13.2, 0)), COL_WARM_CONCRETE, Enum.Material.Concrete)
		makePart(layers.primary, `{name}_WallU_Top_{side}`, Vector3.new(1.5, 2.6, wZ - 3), CFrame.new(centerPos + Vector3.new(sx, 20.2, 0)), COL_SLATE_MID, Enum.Material.Metal)
		makePart(layers.joinery, `{name}_WinMullion1_{side}`, Vector3.new(1.8, 5.0, 1.4), CFrame.new(centerPos + Vector3.new(sx, 17.0, -7)), COL_TITANIUM, Enum.Material.Metal)
		makePart(layers.joinery, `{name}_WinMullion2_{side}`, Vector3.new(1.8, 5.0, 1.4), CFrame.new(centerPos + Vector3.new(sx, 17.0, 7)), COL_TITANIUM, Enum.Material.Metal)
	end

	-- Exterior Smooth Slide-Ramp Stairs climbing cleanly to the rooftop (+22 studs)!
	local rampSideX = if centerPos.X >= 0 then -(wX * 0.5 + 5.2) else (wX * 0.5 + 5.2)
	local rampRot = if rampFacingZ > 0 then CFrame.Angles(0, math.pi, 0) else CFrame.new()
	addSlideRamp(
		layers,
		`{name}_RoofRamp`,
		Vector3.new(8.5, h, 30),
		CFrame.new(centerPos + Vector3.new(rampSideX, h * 0.5, 0)) * rampRot,
		accent,
		slideRamps
	)
	-- Interior light
	local lamp = makePart(layers.micro, `{name}_IntLamp`, Vector3.new(8, 0.35, 10), CFrame.new(centerPos + Vector3.new(0, 10.2, 0)), Color3.fromRGB(235, 246, 255), Enum.Material.Neon, nil, false)
	attachPointLight(lamp, Color3.fromRGB(220, 238, 255), 0.9, 26)
end

local function buildHarborDocks(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = createLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local slideRamps: { BasePart } = {}
	local canisterParts: { BasePart } = {}
	local canisterModels: { Model } = {}

	-- L1: Weathered Concrete Maritime Pier Deck + Safety Hazard Curb Border
	makePart(L.primary, "PierDeck", Vector3.new(180, 5, 220), CFrame.new(ox, oy - 2.5, oz), COL_CONCRETE_MID, Enum.Material.Concrete)
	for _, cx in { -89.2, 89.2 } do
		makePart(L.sub, `PierCurbX_{cx}`, Vector3.new(1.6, 1.2, 220), CFrame.new(ox + cx, oy + 0.4, oz), COL_AMBER, Enum.Material.Metal)
	end
	for _, cz in { -109.2, 109.2 } do
		makePart(L.sub, `PierCurbZ_{cz}`, Vector3.new(180, 1.2, 1.6), CFrame.new(ox, oy + 0.4, oz + cz), COL_AMBER, Enum.Material.Metal)
	end

	-- Lethal Luminous Cyan-Navy Hazard Water Plane beneath the Pier (Y = 104, tagged HazardWater!)
	local water = makePart(L.micro, "HarborHazardWater", Vector3.new(340, 2, 380), CFrame.new(ox, oy - 16, oz), COL_WATER, Enum.Material.Glass, 0.18, true)
	water:SetAttribute("InstantEliminate", true)
	CollectionService:AddTag(water, "HazardWater")

	-- 4 Symmetrical 2-Story Cargo Warehouses in the 4 Quadrants
	buildWarehouse(L, "Warehouse_NW", Vector3.new(ox - 54, oy, oz - 50), -1, COL_CYAN, slideRamps)
	buildWarehouse(L, "Warehouse_NE", Vector3.new(ox + 54, oy, oz - 50), -1, COL_CYAN, slideRamps)
	buildWarehouse(L, "Warehouse_SW", Vector3.new(ox - 54, oy, oz + 50), 1, COL_AMBER, slideRamps)
	buildWarehouse(L, "Warehouse_SE", Vector3.new(ox + 54, oy, oz + 50), 1, COL_AMBER, slideRamps)

	-- Central Cargo Yard: Ribbed Corrugated Shipping Containers
	local containers = {
		{ x = 0, z = 0, sx = 12, sy = 10, sz = 28, col = COL_SLATE_MID, acc = COL_SKY },
		{ x = -22, z = -14, sx = 24, sy = 9.5, sz = 10, col = COL_SLATE, acc = COL_CYAN },
		{ x = 22, z = 14, sx = 24, sy = 9.5, sz = 10, col = COL_SLATE, acc = COL_AMBER },
		{ x = 0, z = 0, yOff = 10, sx = 11.4, sy = 9.5, sz = 18, col = COL_CONCRETE, acc = COL_GOLD },
	}
	for i, c in containers do
		local cy = oy + (c.yOff or 0) + c.sy * 0.5
		makePart(L.primary, `Container_{i}`, Vector3.new(c.sx, c.sy, c.sz), CFrame.new(ox + c.x, cy, oz + c.z), c.col, Enum.Material.DiamondPlate)
		makePart(L.joinery, `ContFrameT_{i}`, Vector3.new(c.sx + 0.5, 0.7, c.sz + 0.5), CFrame.new(ox + c.x, cy + c.sy * 0.5 - 0.2, oz + c.z), COL_TITANIUM, Enum.Material.Metal)
		makePart(L.micro, `ContStrip_{i}`, Vector3.new(c.sx + 0.3, 0.35, c.sz * 0.65), CFrame.new(ox + c.x, cy + 1.5, oz + c.z), c.acc, Enum.Material.Neon, nil, false)
	end

	-- 4 Symmetrically Placed Explosive Holo-Energy Canisters (Wiki exact: 50 HP -> 75 AoE damage!)
	local canisterHp = if def.canisterHp > 0 then def.canisterHp else 50
	local canisterDmg = if def.canisterDamage > 0 then def.canisterDamage else 75
	addExplosiveCanister(L, "ExplosiveCanister_NW", Vector3.new(ox - 16, oy, oz - 24), canisterHp, canisterDmg, canisterParts, canisterModels)
	addExplosiveCanister(L, "ExplosiveCanister_NE", Vector3.new(ox + 16, oy, oz - 24), canisterHp, canisterDmg, canisterParts, canisterModels)
	addExplosiveCanister(L, "ExplosiveCanister_SW", Vector3.new(ox - 16, oy, oz + 24), canisterHp, canisterDmg, canisterParts, canisterModels)
	addExplosiveCanister(L, "ExplosiveCanister_SE", Vector3.new(ox + 16, oy, oz + 24), canisterHp, canisterDmg, canisterParts, canisterModels)

	-- Framing Maritime Port Gantry Cranes on East/West outer piers (non-obstructing skyline craft!)
	for _, side in { -1, 1 } do
		local gx = ox + side * 98
		addArchPillar(L, `CraneLegN_{side}`, Vector3.new(gx, oy - 16, oz - 34), 68, 4.8, COL_AMBER)
		addArchPillar(L, `CraneLegS_{side}`, Vector3.new(gx, oy - 16, oz + 34), 68, 4.8, COL_AMBER)
		makePart(L.joinery, `CraneBoom_{side}`, Vector3.new(44, 3.2, 74), CFrame.new(gx - side * 12, oy + 52, oz), COL_SLATE_MID, Enum.Material.Metal, nil, false)
		makePart(L.micro, `CraneBeacon_{side}`, Vector3.new(3.0, 1.2, 74.5), CFrame.new(gx - side * 12, oy + 54.2, oz), COL_AMBER, Enum.Material.Neon, nil, false)
	end

	local barA = makeArenaBarrier(L, "BarrierA", Vector3.new(172, 34, 1.5), CFrame.new(ox, oy + 17, oz - 78), COL_CYAN)
	local barB = makeArenaBarrier(L, "BarrierB", Vector3.new(172, 34, 1.5), CFrame.new(ox, oy + 17, oz + 78), COL_AMBER)

	return {
		id = def.id,
		folder = f,
		teamASpawns = {
			CFrame.new(ox, oy + 4, oz - 94),
			CFrame.new(ox - 18, oy + 4, oz - 94),
			CFrame.new(ox + 18, oy + 4, oz - 94),
		},
		teamBSpawns = {
			CFrame.new(ox, oy + 4, oz + 94) * CFrame.Angles(0, math.pi, 0),
			CFrame.new(ox - 18, oy + 4, oz + 94) * CFrame.Angles(0, math.pi, 0),
			CFrame.new(ox + 18, oy + 4, oz + 94) * CFrame.Angles(0, math.pi, 0),
		},
		barriers = { barA, barB },
		jumpPads = {},
		slideRamps = slideRamps,
		canisters = canisterParts,
		explosiveCanisters = canisterModels,
		hazardFloor = water,
	}
end

-- ============================================================================
-- MAP 5: CROSS PLAZA (RIVALS: CROSSROADS — 4 QUADRANTS, TOWER, JUMP PADS)
-- ============================================================================

local function buildCrossPlaza(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = createLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local jumpPads: { BasePart } = {}
	local slideRamps: { BasePart } = {}

	-- L1: Recessed Lower Crossroads Floor (-6 studs below upper terraces)
	makePart(L.primary, "CrossroadsBase", Vector3.new(200, 4, 200), CFrame.new(ox, oy - 8, oz), COL_SLATE, Enum.Material.Concrete)
	makePart(L.micro, "CrossAvenueX", Vector3.new(194, 0.14, 1.8), CFrame.new(ox, oy - 5.9, oz), COL_CYAN, Enum.Material.Neon, nil, false)
	makePart(L.micro, "CrossAvenueZ", Vector3.new(1.8, 0.14, 194), CFrame.new(ox, oy - 5.9, oz), COL_MINT, Enum.Material.Neon, nil, false)

	-- 4 Symmetrical Elevated Concrete-and-Slate Terrace Quadrants (+6 studs above sunken crossroads = Y = oy)
	for _, qx in { -1, 1 } do
		for _, qz in { -1, 1 } do
			local acc = if qz < 0 then COL_CYAN else COL_MINT
			local cx, cz = ox + qx * 56, oz + qz * 56
			makePart(L.primary, `Quadrant_{qx}_{qz}`, Vector3.new(72, 6, 72), CFrame.new(cx, oy - 3, cz), COL_CONCRETE, Enum.Material.Concrete)
			makePart(L.sub, `QuadCurb_{qx}_{qz}`, Vector3.new(73, 1.0, 73), CFrame.new(cx, oy - 0.4, cz), COL_SLATE_MID, Enum.Material.Metal)
			makePart(L.micro, `QuadTrim_{qx}_{qz}`, Vector3.new(72.6, 0.30, 72.6), CFrame.new(cx, oy - 0.1, cz), acc, Enum.Material.Neon, nil, false)

			-- Stepped Corner Battlements + Beacon Spire with ArenaLight
			addArchPillar(L, `BeaconSpire_{qx}_{qz}`, Vector3.new(ox + qx * 88, oy, oz + qz * 88), 34, 5.4, acc)
			addCoverBarricade(L, `BattlementA_{qx}_{qz}`, CFrame.new(cx - qx * 16, oy + 3.4, cz - qz * 26), Vector3.new(16, 6.8, 3.8), acc)
			addCoverBarricade(L, `BattlementB_{qx}_{qz}`, CFrame.new(cx - qx * 26, oy + 3.4, cz - qz * 16), Vector3.new(3.8, 6.8, 16), acc)

			-- Corner Directional Jump Pad launching onto upper battlements / central tower!
			addJumpPad(L, `CrossJump_{qx}_{qz}`, Vector3.new(ox + qx * 32, oy - 6, oz + qz * 32), acc, 86, jumpPads)

			-- Sweeping Diagonal Slide-Ramp connecting sunken crossroads back up to quadrant terrace!
			local rampCf = CFrame.lookAt(Vector3.new(ox + qx * 26, oy - 3, oz + qz * 52), Vector3.new(cx, oy - 3, oz + qz * 52))
			addSlideRamp(L, `QuadRamp_{qx}_{qz}`, Vector3.new(14, 6.2, 16), rampCf, acc, slideRamps)
		end
	end

	-- 4 Sleek Sky-Walkways (width = 16 studs) bridging the quadrants at Y = oy
	makePart(L.sub, "SkyBridgeN", Vector3.new(40, 2.2, 16), CFrame.new(ox, oy - 1.1, oz - 54), COL_CONCRETE_MID, Enum.Material.SmoothPlastic)
	makePart(L.sub, "SkyBridgeS", Vector3.new(40, 2.2, 16), CFrame.new(ox, oy - 1.1, oz + 54), COL_CONCRETE_MID, Enum.Material.SmoothPlastic)
	makePart(L.sub, "SkyBridgeW", Vector3.new(16, 2.2, 40), CFrame.new(ox - 54, oy - 1.1, oz), COL_CONCRETE_MID, Enum.Material.SmoothPlastic)
	makePart(L.sub, "SkyBridgeE", Vector3.new(16, 2.2, 40), CFrame.new(ox + 54, oy - 1.1, oz), COL_CONCRETE_MID, Enum.Material.SmoothPlastic)

	-- Central Open-Framed 2-Tier Holo-Sport Citadel Overlook Tower (height = 24 studs)
	local towerY = oy - 6
	makePart(L.primary, "TowerTier1", Vector3.new(26, 2.2, 26), CFrame.new(ox, towerY + 12, oz), COL_SLATE_MID, Enum.Material.Metal)
	makePart(L.primary, "TowerTier2", Vector3.new(20, 2.0, 20), CFrame.new(ox, towerY + 24, oz), COL_CONCRETE, Enum.Material.Concrete)
	makePart(L.micro, "TowerCrownTrim", Vector3.new(20.6, 0.45, 20.6), CFrame.new(ox, towerY + 25.1, oz), COL_GOLD, Enum.Material.Neon, nil, false)
	for _, tx in { -11, 11 } do
		for _, tz in { -11, 11 } do
			addArchPillar(L, `TowerLeg_{tx}_{tz}`, Vector3.new(ox + tx, towerY, oz + tz), 26, 3.2, COL_GOLD)
		end
	end
	local towerLamp = makePart(L.micro, "TowerCoreBeacon", Vector3.new(6, 0.5, 6), CFrame.new(ox, towerY + 22.7, oz), COL_CYAN, Enum.Material.Neon, nil, false)
	attachPointLight(towerLamp, COL_CYAN, 1.6, 48)

	-- Perimeter Containment Walls
	makePart(L.primary, "CrossWallW", Vector3.new(4, 34, 204), CFrame.new(ox - 102, oy + 11, oz), COL_SLATE_DARK, Enum.Material.Concrete)
	makePart(L.primary, "CrossWallE", Vector3.new(4, 34, 204), CFrame.new(ox + 102, oy + 11, oz), COL_SLATE_DARK, Enum.Material.Concrete)
	makePart(L.primary, "CrossWallN", Vector3.new(208, 34, 4), CFrame.new(ox, oy + 11, oz - 102), COL_SLATE_DARK, Enum.Material.Concrete)
	makePart(L.primary, "CrossWallS", Vector3.new(208, 34, 4), CFrame.new(ox, oy + 11, oz + 102), COL_SLATE_DARK, Enum.Material.Concrete)

	local barA = makeArenaBarrier(L, "BarrierA", Vector3.new(196, 34, 1.5), CFrame.new(ox, oy + 15, oz - 68), COL_CYAN)
	local barB = makeArenaBarrier(L, "BarrierB", Vector3.new(196, 34, 1.5), CFrame.new(ox, oy + 15, oz + 68), COL_MINT)

	return {
		id = def.id,
		folder = f,
		teamASpawns = {
			CFrame.new(ox - 54, oy + 4, oz - 80),
			CFrame.new(ox, oy + 4, oz - 84),
			CFrame.new(ox + 54, oy + 4, oz - 80),
		},
		teamBSpawns = {
			CFrame.new(ox - 54, oy + 4, oz + 80) * CFrame.Angles(0, math.pi, 0),
			CFrame.new(ox, oy + 4, oz + 84) * CFrame.Angles(0, math.pi, 0),
			CFrame.new(ox + 54, oy + 4, oz + 80) * CFrame.Angles(0, math.pi, 0),
		},
		barriers = { barA, barB },
		jumpPads = jumpPads,
		slideRamps = slideRamps,
		canisters = {},
		explosiveCanisters = {},
		hazardFloor = nil,
	}
end

-- ============================================================================
-- CENTRAL HOLO-SPORT LOBBY (4-LAYER ARENA DOME, 5 PADS, RANGE, MONOLITH)
-- ============================================================================

local function buildLeaderboardMonolith(layers: ArchLayers, basePos: Vector3): SurfaceGui
	-- Stepped Plinth + Brushed Titanium Display Stele + Luminous Crown
	makePart(layers.sub, "MonoPlinth", Vector3.new(18, 2.0, 7.5), CFrame.new(basePos + Vector3.new(0, 1.0, 0)), COL_SLATE_MID, Enum.Material.Metal)
	local body = makePart(layers.primary, "LeaderboardMonolith", Vector3.new(15.5, 16, 3.6), CFrame.new(basePos + Vector3.new(0, 10.0, 0)), COL_SLATE_DARK, Enum.Material.SmoothPlastic)
	makePart(layers.joinery, "MonoFrameL", Vector3.new(1.1, 16.4, 4.2), CFrame.new(basePos + Vector3.new(-8.1, 10.0, 0)), COL_TITANIUM, Enum.Material.Metal)
	makePart(layers.joinery, "MonoFrameR", Vector3.new(1.1, 16.4, 4.2), CFrame.new(basePos + Vector3.new(8.1, 10.0, 0)), COL_TITANIUM, Enum.Material.Metal)
	makePart(layers.joinery, "MonoCrown", Vector3.new(17.5, 1.4, 4.4), CFrame.new(basePos + Vector3.new(0, 18.6, 0)), COL_CONCRETE, Enum.Material.SmoothPlastic)
	local glow = makePart(layers.micro, "MonoGlowBar", Vector3.new(15.8, 0.45, 4.6), CFrame.new(basePos + Vector3.new(0, 19.5, 0)), COL_GOLD, Enum.Material.Neon, nil, false)
	attachPointLight(glow, COL_GOLD, 1.4, 28)

	local sg = Instance.new("SurfaceGui")
	sg.Name = "LeaderboardSurfaceGui"
	sg.Face = Enum.NormalId.Left
	sg.CanvasSize = Vector2.new(640, 680)
	sg.LightInfluence = 0.15

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = COL_SLATE_DARK
	bg.BorderSizePixel = 0
	bg.Parent = sg

	local header = Instance.new("TextLabel")
	header.Name = "Header"
	header.Size = UDim2.new(1, -32, 0, 86)
	header.Position = UDim2.fromOffset(16, 18)
	header.BackgroundTransparency = 1
	header.Font = Enum.Font.GothamBlack
	header.Text = "RISEVALS · TOP STREAKS"
	header.TextColor3 = COL_GOLD
	header.TextScaled = true
	header.Parent = bg

	local divider = Instance.new("Frame")
	divider.Size = UDim2.new(1, -48, 0, 4)
	divider.Position = UDim2.fromOffset(24, 110)
	divider.BackgroundColor3 = COL_CYAN
	divider.BorderSizePixel = 0
	divider.Parent = bg

	local entries = Instance.new("TextLabel")
	entries.Name = "Entries"
	entries.Size = UDim2.new(1, -48, 1, -148)
	entries.Position = UDim2.fromOffset(24, 130)
	entries.BackgroundTransparency = 1
	entries.Font = Enum.Font.GothamBold
	entries.Text = "1. Ready to Duel — 0 Wins\n2. Step onto a Duel Pad!\n3. 150 HP · First to 5"
	entries.TextColor3 = Color3.fromRGB(232, 240, 252)
	entries.TextSize = 30
	entries.TextXAlignment = Enum.TextXAlignment.Left
	entries.TextYAlignment = Enum.TextYAlignment.Top
	entries.Parent = bg

	sg.Parent = body
	return sg
end

local function buildLobby(world: Folder): (CFrame, { PadRef }, { Model }, SurfaceGui)
	local lobby = Instance.new("Folder")
	lobby.Name = "Lobby"
	lobby.Parent = world
	local L = createLayers(lobby)

	-- L1: Elevated Architectural Plaza Deck (200 x 200) + Recessed Grid & Luminous Walkway Strips
	makePart(L.primary, "LobbyFloor", Vector3.new(200, 4, 200), CFrame.new(0, -2, 0), COL_CONCRETE, Enum.Material.Concrete)
	makePart(L.sub, "CenterEmblemBase", Vector3.new(34, 0.30, 34), CFrame.new(0, 0.15, 10), COL_SLATE, Enum.Material.SmoothPlastic)
	makePart(L.micro, "CenterEmblemRing", Vector3.new(36, 0.18, 36), CFrame.new(0, 0.09, 10), COL_CYAN, Enum.Material.Neon, nil, false)
	-- Glowing Walkway Guide Strips from Spawn to Duel Promenade, Shooting Range, Slide Ramp & Leaderboard
	makePart(L.micro, "WalkwayPads", Vector3.new(1.4, 0.10, 34), CFrame.new(0, 0.05, -8), COL_CYAN, Enum.Material.Neon, nil, false)
	makePart(L.micro, "WalkwayPromenade", Vector3.new(112, 0.10, 1.4), CFrame.new(0, 0.05, -24), COL_SKY, Enum.Material.Neon, nil, false)
	makePart(L.micro, "WalkwayRamp", Vector3.new(46, 0.10, 1.2), CFrame.new(-32, 0.05, 16), COL_MINT, Enum.Material.Neon, nil, false)
	makePart(L.micro, "WalkwayMono", Vector3.new(46, 0.10, 1.2), CFrame.new(36, 0.05, 16), COL_GOLD, Enum.Material.Neon, nil, false)

	local sp = Instance.new("SpawnLocation")
	sp.Name = "LobbySpawn"
	sp.Size = Vector3.new(14, 1, 14)
	sp.CFrame = CFrame.new(0, 0.5, 22)
	sp.Anchored = true
	sp.CanCollide = true
	sp.Transparency = 1
	sp.Neutral = true
	sp.Parent = lobby

	-- Perimeter Colonnade Walls + Smoked Clerestory Glass + Architectural Arena Dome Framing
	makePart(L.primary, "LobbyWallN", Vector3.new(204, 28, 4), CFrame.new(0, 14, -100), COL_SLATE, Enum.Material.Concrete)
	makePart(L.primary, "LobbyWallS", Vector3.new(204, 28, 4), CFrame.new(0, 14, 100), COL_SLATE, Enum.Material.Concrete)
	makePart(L.primary, "LobbyWallW", Vector3.new(4, 12, 204), CFrame.new(-100, 6, 0), COL_SLATE, Enum.Material.Concrete)
	makePart(L.primary, "LobbyWallE", Vector3.new(4, 12, 204), CFrame.new(100, 6, 0), COL_SLATE, Enum.Material.Concrete)
	makePart(L.sub, "LobbyGlassW", Vector3.new(1.2, 18, 196), CFrame.new(-99.5, 21, 0), COL_GLASS, Enum.Material.Glass, 0.55)
	makePart(L.sub, "LobbyGlassE", Vector3.new(1.2, 18, 196), CFrame.new(99.5, 21, 0), COL_GLASS, Enum.Material.Glass, 0.55)

	for _, px in { -96, 0, 96 } do
		for _, pz in { -96, 96 } do
			addArchPillar(L, `LobbyCol_{px}_{pz}`, Vector3.new(px, 0, pz), 32, 6.0, COL_CYAN)
		end
	end
	for _, pz in { -32, 32 } do
		addArchPillar(L, `LobbySideColW_{pz}`, Vector3.new(-96, 0, pz), 32, 5.4, COL_SKY)
		addArchPillar(L, `LobbySideColE_{pz}`, Vector3.new(96, 0, pz), 32, 5.4, COL_SKY)
	end

	-- Sweeping Arena Dome Rib Framing + Central Skylight Oculus
	addOverheadTruss(L, "DomeRibA", Vector3.new(0, 34, -32), 192, COL_CYAN)
	addOverheadTruss(L, "DomeRibB", Vector3.new(0, 34, 32), 192, COL_GOLD)
	makePart(L.joinery, "OculusRingN", Vector3.new(54, 1.8, 3.0), CFrame.new(0, 39, -24), COL_TITANIUM, Enum.Material.Metal, nil, false)
	makePart(L.joinery, "OculusRingS", Vector3.new(54, 1.8, 3.0), CFrame.new(0, 39, 24), COL_TITANIUM, Enum.Material.Metal, nil, false)
	makePart(L.micro, "OculusGlow", Vector3.new(50, 0.4, 50), CFrame.new(0, 38.2, 0), COL_CYAN, Enum.Material.Neon, 0.85, false)

	-- Dedicated Slide-Jump Training Ramp on West Flank (tagged SlideRamp!)
	local lobbyRamps: { BasePart } = {}
	addSlideRamp(L, "LobbySlideRamp", Vector3.new(20, 9, 24), CFrame.new(-62, 4.5, 18), COL_MINT, lobbyRamps)
	makePart(L.sub, "LobbyRampDeck", Vector3.new(22, 9, 16), CFrame.new(-62, 4.5, 38), COL_SLATE_MID, Enum.Material.Concrete)
	addSign(makePart(L.micro, "SlideArchSign", Vector3.new(18, 0.5, 0.5), CFrame.new(-62, 11.5, 6), COL_MINT, Enum.Material.Neon, nil, false), "SLIDE-JUMP RAMP · PRESS C + SPACE", COL_MINT, 2.2)

	-- Championship Leaderboard Monolith on East Flank
	local leaderboardGui = buildLeaderboardMonolith(L, Vector3.new(66, 0, 16))

	-- 5 Physical Holo-Sport Duel Pads (tagged DuelPad!)
	local pads: { PadRef } = {}
	local padSpecs = {
		{ mode = "1v1_bot", teamSize = 1, isBotDuel = true, isLtm = false, pos = Vector3.new(-48, 0.45, -24), color = COL_MINT, title = "1v1 BOT PRACTICE\nStep to Start" },
		{ mode = "1v1", teamSize = 1, isBotDuel = false, isLtm = false, pos = Vector3.new(-24, 0.45, -24), color = COL_CYAN, title = "1v1 DUEL\n0 / 2" },
		{ mode = "2v2", teamSize = 2, isBotDuel = false, isLtm = false, pos = Vector3.new(0, 0.45, -24), color = COL_GOLD, title = "2v2 DUEL\n0 / 4" },
		{ mode = "3v3", teamSize = 3, isBotDuel = false, isLtm = false, pos = Vector3.new(24, 0.45, -24), color = COL_AMBER, title = "3v3 DUEL\n0 / 6" },
		{ mode = "ltm_event", teamSize = 1, isBotDuel = false, isLtm = true, pos = Vector3.new(48, 0.45, -24), color = COL_CORAL, title = "LTM EVENT\nGun Game · 0 / 2" },
	}
	for _, ps in padSpecs do
		local base = makePart(L.sub, `PadBase_{ps.mode}`, Vector3.new(16.5, 0.9, 16.5), CFrame.new(ps.pos), COL_SLATE, Enum.Material.Metal)
		base:SetAttribute("Mode", ps.mode)
		base:SetAttribute("TeamSize", ps.teamSize)
		base:SetAttribute("IsBotDuel", ps.isBotDuel)
		base:SetAttribute("IsLtm", ps.isLtm)
		CollectionService:AddTag(base, "DuelPad")

		-- 4 Beveled Corner Bollards + Luminous Recessed Emitter Plate
		for _, bx in { -7.6, 7.6 } do
			for _, bz in { -7.6, 7.6 } do
				makePart(L.joinery, `PadBollard_{ps.mode}_{bx}_{bz}`, Vector3.new(1.2, 1.8, 1.2), CFrame.new(ps.pos + Vector3.new(bx, 0.65, bz)), COL_TITANIUM, Enum.Material.Metal)
			end
		end
		local glow = makePart(L.micro, `PadGlow_{ps.mode}`, Vector3.new(13.8, 0.25, 13.8), CFrame.new(ps.pos + Vector3.new(0, 0.48, 0)), ps.color, Enum.Material.Neon, 0.25, false)
		attachPointLight(glow, ps.color, 1.1, 22)
		local lbl = addSign(base, ps.title, ps.color, 6.8)

		table.insert(pads, {
			mode = ps.mode,
			teamSize = ps.teamSize,
			isBotDuel = ps.isBotDuel,
			isLtm = ps.isLtm,
			part = base :: BasePart,
			label = lbl,
		})
	end

	-- Multi-Tier Shooting Range (4 live 150-HP Static & Moving Practice Bots)
	local rangeFolder = Instance.new("Folder")
	rangeFolder.Name = "ShootingRange"
	rangeFolder.Parent = lobby
	addCoverBarricade(L, "RangeCounter", CFrame.new(0, 1.8, -48), Vector3.new(72, 3.6, 2.2), COL_CYAN)
	local rangeHeader = makePart(L.micro, "RangeSignBar", Vector3.new(26, 0.45, 0.45), CFrame.new(0, 4.4, -48), COL_CYAN, Enum.Material.Neon, nil, false)
	addSign(rangeHeader, "SHOOTING RANGE · 150 HP STATIC & MOVING BOTS", COL_CYAN, 2.8)

	-- Distance lane lines (25 / 55 / 85 studs) & stepped elevated far platform
	for idx, dz in { -62, -74, -88 } do
		makePart(L.micro, `RangeMarker_{idx}`, Vector3.new(66, 0.10, 0.55), CFrame.new(0, 0.05, dz), COL_AMBER, Enum.Material.Neon, nil, false)
	end
	makePart(L.sub, "RangeFarTier", Vector3.new(68, 3.2, 14), CFrame.new(0, 1.6, -90), COL_SLATE_MID, Enum.Material.Concrete)

	local botNear = WorldBuilder.BuildPracticeBot(rangeFolder, CFrame.new(-22, 3.5, -62), "RangeBot_NearStatic")
	local botMidL = WorldBuilder.BuildPracticeBot(rangeFolder, CFrame.new(-8, 3.5, -74), "RangeBot_MidStrafe")
	botMidL:SetAttribute("PatrolRange", 12)
	botMidL:SetAttribute("PatrolSpeed", 9)

	local botMidR = WorldBuilder.BuildPracticeBot(rangeFolder, CFrame.new(22, 3.5, -66), "RangeBot_NearStrafe")
	botMidR:SetAttribute("PatrolRange", 10)
	botMidR:SetAttribute("PatrolSpeed", 11)

	local botFar = WorldBuilder.BuildPracticeBot(rangeFolder, CFrame.new(0, 6.7, -90), "RangeBot_FarSniper")

	local rangeBots: { Model } = { botNear, botMidL, botMidR, botFar }
	return CFrame.new(0, 5, 22), pads, rangeBots, leaderboardGui
end

-- ============================================================================
-- MASTER BUILD ENTRY POINT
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

	local lobbySpawn, pads, rangeBots, leaderboardGui = buildLobby(world)

	local arenas: { [string]: ArenaRef } = {}
	for _, mapDef in MapRegistry.Maps do
		if mapDef.id == "sky_court" then
			arenas[mapDef.id] = buildSkyCourt(world, mapDef)
		elseif mapDef.id == "neon_blocks" then
			arenas[mapDef.id] = buildNeonBlocks(world, mapDef)
		elseif mapDef.id == "vista_bridge" then
			arenas[mapDef.id] = buildVistaBridge(world, mapDef)
		elseif mapDef.id == "harbor_docks" then
			arenas[mapDef.id] = buildHarborDocks(world, mapDef)
		elseif mapDef.id == "cross_plaza" then
			arenas[mapDef.id] = buildCrossPlaza(world, mapDef)
		else
			arenas[mapDef.id] = buildSkyCourt(world, mapDef)
		end
	end

	return {
		lobbySpawn = lobbySpawn,
		pads = pads,
		arenas = arenas,
		rangeBots = rangeBots,
		leaderboardGui = leaderboardGui,
		lightingEffects = lightingEffects,
	}
end

return table.freeze(WorldBuilder)
