--!strict

local SkinsWrapsConfig = require(script.Parent.SkinsWrapsConfig)
local WeaponConfig = require(script.Parent.WeaponConfig)
local WeaponModelSpecs = require(script.Parent.WeaponModelSpecs)

export type ColorRole = WeaponModelSpecs.ColorRole
type LayerSet = WeaponModelSpecs.LayerSet
type Palette = WeaponModelSpecs.Palette

type CachedPart = {
	part: BasePart,
	offset: CFrame,
	animKey: string?,
	pivotOffset: CFrame?,
	relToPivot: CFrame?,
}

local function tagAnim(p: Part, group: string): Part
	p:SetAttribute("AnimGroup", group)
	return p
end

local MATERIAL_MAP: { [string]: Enum.Material } = {
	SmoothPlastic = Enum.Material.SmoothPlastic,
	Metal = Enum.Material.Metal,
	Glass = Enum.Material.Glass,
	Fabric = Enum.Material.Fabric,
	Concrete = Enum.Material.Concrete,
	Granite = Enum.Material.Granite,
	DiamondPlate = Enum.Material.DiamondPlate,
	Foil = Enum.Material.Foil,
	ForceField = Enum.Material.ForceField,
	Neon = Enum.Material.Neon,
	Plastic = Enum.Material.Plastic,
	Sand = Enum.Material.Sand,
	Wood = Enum.Material.Wood,
	Marble = Enum.Material.Marble,
	Ice = Enum.Material.Ice,
	CrackedLava = Enum.Material.CrackedLava,
}

local OFFSET_CACHE: { [Model]: { CachedPart } } = setmetatable({}, { __mode = "k" }) :: any

local WeaponModels = {}

local function rgbToColor3(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1] or 220, rgb[2] or 226, rgb[3] or 236)
end

local function resolveMaterial(name: string?): Enum.Material
	if name ~= nil and MATERIAL_MAP[name] ~= nil then
		return MATERIAL_MAP[name]
	end
	return Enum.Material.SmoothPlastic
end

local function buildPalette(weaponId: string, skinId: string?, wrapId: string?): Palette
	local def = WeaponConfig.Get(weaponId)
	local skin = SkinsWrapsConfig.GetSkin(skinId)
	local wrap = SkinsWrapsConfig.GetWrap(wrapId)

	local primaryCol = rgbToColor3(skin.primaryRgb)
	local secondaryCol = rgbToColor3(skin.secondaryRgb)
	local primaryMat = resolveMaterial(skin.materialName)
	local secondaryMat = resolveMaterial(skin.materialName)
	local accentCol = rgbToColor3(skin.accentRgb)

	if (skinId == nil or skinId == "" or skinId == "default_sport" or skinId == "holo_cyan") and def ~= nil then
		accentCol = rgbToColor3(def.accentColor)
	end

	-- Universal Wrap overrides body finish & material while keeping tonal contrast between frame & shroud
	if wrap.id ~= "none" then
		local wrapBase = rgbToColor3(wrap.baseRgb)
		local wrapAccent = rgbToColor3(wrap.accentRgb)
		local wrapMat = resolveMaterial(wrap.materialName)
		primaryCol = wrapBase
		secondaryCol = wrapBase:Lerp(wrapAccent, 0.34)
		primaryMat = wrapMat
		secondaryMat = wrapMat
		if wrap.id == "neon_circuit" or wrap.id == "void_matter" or wrap.id == "solar_flare" or wrap.id == "aurora_prism" then
			accentCol = wrapAccent
		end
	end

	return {
		primary = primaryCol,
		primaryMat = primaryMat,
		secondary = secondaryCol,
		secondaryMat = secondaryMat,
		accent = accentCol,
		metal = Color3.fromRGB(116, 128, 148),
		gunmetal = Color3.fromRGB(54, 62, 76),
		grip = Color3.fromRGB(18, 21, 28),
		optic = accentCol:Lerp(Color3.fromRGB(18, 42, 62), 0.55),
		brass = Color3.fromRGB(228, 168, 58),
	}
end

local function applyRoleToPart(p: BasePart, role: ColorRole, pal: Palette)
	if role == "Primary" then
		p.Color = pal.primary
		p.Material = pal.primaryMat
		p.Transparency = if pal.primaryMat == Enum.Material.ForceField then 0.15 else 0
	elseif role == "Secondary" then
		p.Color = pal.secondary
		p.Material = pal.secondaryMat
		p.Transparency = if pal.secondaryMat == Enum.Material.ForceField then 0.12 else 0
	elseif role == "Accent" then
		p.Color = pal.accent
		p.Material = Enum.Material.Neon
		p.Transparency = 0
	elseif role == "Metal" then
		p.Color = pal.metal
		p.Material = Enum.Material.Metal
		p.Transparency = 0
	elseif role == "Gunmetal" then
		p.Color = pal.gunmetal
		p.Material = Enum.Material.Metal
		p.Transparency = 0
	elseif role == "Grip" then
		p.Color = pal.grip
		p.Material = Enum.Material.Fabric
		p.Transparency = 0
	elseif role == "Optic" then
		p.Color = pal.optic
		p.Material = Enum.Material.Glass
		p.Transparency = 0.38
	elseif role == "Brass" then
		p.Color = pal.brass
		p.Material = Enum.Material.Metal
		p.Transparency = 0
	end
end

local function addPart(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	role: ColorRole,
	pal: Palette,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Anchored = true
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape ~= nil then
		p.Shape = shape
	end
	p:SetAttribute("ColorRole", role)
	applyRoleToPart(p, role, pal)
	p.Parent = parent
	return p
end

local function addRailTeeth(
	layers: LayerSet,
	prefix: string,
	zStart: number,
	zEnd: number,
	y: number,
	width: number,
	count: number,
	pal: Palette
)
	local length = math.abs(zEnd - zStart)
	local zMid = (zStart + zEnd) * 0.5
	addPart(layers.joinery, `{prefix}_Base`, Vector3.new(width, 0.032, length), CFrame.new(0, y, zMid), "Metal", pal)
	if count > 1 then
		local step = (length - 0.06) / (count - 1)
		local zMin = math.min(zStart, zEnd) + 0.03
		for i = 0, count - 1 do
			local z = zMin + i * step
			addPart(
				layers.micro,
				`{prefix}_Lug{i}`,
				Vector3.new(width * 1.06, 0.024, step * 0.52),
				CFrame.new(0, y + 0.024, z),
				"Gunmetal",
				pal
			)
		end
	end
end

local function addSideVents(
	layers: LayerSet,
	prefix: string,
	zStart: number,
	zEnd: number,
	xHalf: number,
	y: number,
	count: number,
	slotSize: Vector3,
	role: ColorRole,
	pal: Palette
)
	local step = if count > 1 then (zEnd - zStart) / (count - 1) else 0
	for i = 0, count - 1 do
		local z = zStart + i * step
		for _, side in { -1, 1 } do
			addPart(
				layers.micro,
				`{prefix}_{i}_{side}`,
				slotSize,
				CFrame.new(side * xHalf, y, z),
				role,
				pal
			)
		end
	end
end

local function addPinPair(layers: LayerSet, prefix: string, xHalf: number, y: number, z: number, pal: Palette)
	for _, side in { -1, 1 } do
		addPart(
			layers.micro,
			`{prefix}_{side}`,
			Vector3.new(0.03, 0.038, 0.038),
			CFrame.new(side * xHalf, y, z),
			"Metal",
			pal,
			Enum.PartType.Cylinder
		)
	end
end

-- ============================================================================
-- 16 FLAGSHIP 4-LAYER WEAPON BLUEPRINTS (FORWARD = -Z, UP = +Y)
-- ============================================================================

local function buildAkvPulse(layers: LayerSet, pal: Palette): Vector3
	-- L1: PrimaryFrame
	addPart(layers.primary, "Receiver", Vector3.new(0.22, 0.30, 1.08), CFrame.new(0, 0.06, -0.14), "Primary", pal)
	addPart(layers.primary, "DustCover", Vector3.new(0.18, 0.13, 0.98), CFrame.new(0, 0.25, -0.10), "Secondary", pal)
	addPart(layers.primary, "MagwellCollar", Vector3.new(0.18, 0.09, 0.30), CFrame.new(0, -0.10, -0.46), "Gunmetal", pal)

	-- L2: StructuralSubAssemblies
	addPart(layers.sub, "LowerHandguard", Vector3.new(0.20, 0.19, 0.84), CFrame.new(0, 0.05, -1.04), "Secondary", pal)
	addPart(layers.sub, "UpperGasTube", Vector3.new(0.13, 0.12, 0.74), CFrame.new(0, 0.20, -0.98), "Primary", pal)
	addPart(layers.sub, "Barrel", Vector3.new(0.92, 0.095, 0.095), CFrame.new(0, 0.08, -1.80) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "GasPiston", Vector3.new(0.30, 0.072, 0.072), CFrame.new(0, 0.20, -1.46) * CFrame.Angles(0, math.rad(90), 0), "Gunmetal", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "MuzzleBrake", Vector3.new(0.24, 0.135, 0.135), CFrame.new(0, 0.08, -2.28) * CFrame.Angles(0, math.rad(90), 0), "Primary", pal, Enum.PartType.Cylinder)
	-- Curved 4-segment banana magazine (AnimMag group moves rigidly on reload)
	addPart(layers.sub, "AnimMag", Vector3.new(0.12, 0.24, 0.23), CFrame.new(0, -0.22, -0.46) * CFrame.Angles(math.rad(8), 0, 0), "Primary", pal)
	tagAnim(addPart(layers.sub, "MagSeg2", Vector3.new(0.118, 0.24, 0.22), CFrame.new(0, -0.43, -0.51) * CFrame.Angles(math.rad(19), 0, 0), "Primary", pal), "AnimMag")
	tagAnim(addPart(layers.sub, "MagSeg3", Vector3.new(0.115, 0.24, 0.21), CFrame.new(0, -0.63, -0.60) * CFrame.Angles(math.rad(30), 0, 0), "Primary", pal), "AnimMag")
	tagAnim(addPart(layers.sub, "MagFloor", Vector3.new(0.13, 0.06, 0.25), CFrame.new(0, -0.75, -0.66) * CFrame.Angles(math.rad(36), 0, 0), "Gunmetal", pal), "AnimMag")
	-- Pistol grip + Skeletonized Stock
	addPart(layers.sub, "PistolGrip", Vector3.new(0.14, 0.46, 0.18), CFrame.new(0, -0.26, 0.25) * CFrame.Angles(math.rad(-18), 0, 0), "Grip", pal)
	addPart(layers.sub, "StockTop", Vector3.new(0.12, 0.10, 0.84), CFrame.new(0, 0.09, 0.80) * CFrame.Angles(math.rad(-4), 0, 0), "Secondary", pal)
	addPart(layers.sub, "StockCheek", Vector3.new(0.14, 0.06, 0.44), CFrame.new(0, 0.16, 0.78) * CFrame.Angles(math.rad(-4), 0, 0), "Primary", pal)
	addPart(layers.sub, "StockBot", Vector3.new(0.10, 0.08, 0.80), CFrame.new(0, -0.10, 0.78) * CFrame.Angles(math.rad(10), 0, 0), "Primary", pal)
	addPart(layers.sub, "StockPad", Vector3.new(0.15, 0.44, 0.11), CFrame.new(0, -0.02, 1.22), "Grip", pal)

	-- L3: MechanicalJoinery
	addPart(layers.joinery, "GasBlock", Vector3.new(0.11, 0.19, 0.12), CFrame.new(0, 0.15, -1.58), "Gunmetal", pal)
	addPart(layers.joinery, "FrontSightBase", Vector3.new(0.08, 0.22, 0.12), CFrame.new(0, 0.20, -1.96), "Primary", pal)
	addPart(layers.joinery, "TriggerGuard", Vector3.new(0.07, 0.035, 0.34), CFrame.new(0, -0.20, -0.02), "Gunmetal", pal)
	addPart(layers.joinery, "TriggerGuardFront", Vector3.new(0.07, 0.15, 0.04), CFrame.new(0, -0.13, -0.18), "Gunmetal", pal)
	addPart(layers.joinery, "StockHinge", Vector3.new(0.18, 0.26, 0.10), CFrame.new(0, 0.05, 0.41), "Gunmetal", pal)
	addPart(layers.joinery, "HoloBase", Vector3.new(0.14, 0.06, 0.30), CFrame.new(0, 0.37, -0.08), "Gunmetal", pal)
	addPart(layers.joinery, "HoloHoodL", Vector3.new(0.03, 0.13, 0.24), CFrame.new(-0.07, 0.44, -0.08), "Primary", pal)
	addPart(layers.joinery, "HoloHoodR", Vector3.new(0.03, 0.13, 0.24), CFrame.new(0.07, 0.44, -0.08), "Primary", pal)
	addPart(layers.joinery, "HoloHoodTop", Vector3.new(0.16, 0.03, 0.24), CFrame.new(0, 0.50, -0.08), "Primary", pal)
	addRailTeeth(layers, "TopRail", -0.44, 0.24, 0.33, 0.10, 7, pal)

	-- L4: SurfaceMicroDetails
	addPart(layers.micro, "SideAccent", Vector3.new(0.24, 0.038, 0.86), CFrame.new(0, 0.13, -0.16), "Accent", pal)
	addPart(layers.micro, "GasGlow", Vector3.new(0.15, 0.032, 0.60), CFrame.new(0, 0.20, -0.98), "Accent", pal)
	addPart(layers.micro, "FrontSightPin", Vector3.new(0.028, 0.07, 0.028), CFrame.new(0, 0.32, -1.96), "Accent", pal)
	addPart(layers.micro, "MuzzleRing", Vector3.new(0.05, 0.148, 0.148), CFrame.new(0, 0.08, -2.39) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	tagAnim(addPart(layers.micro, "MagWindow", Vector3.new(0.13, 0.24, 0.06), CFrame.new(0, -0.43, -0.51) * CFrame.Angles(math.rad(19), 0, 0), "Accent", pal), "AnimMag")
	addPart(layers.micro, "Trigger", Vector3.new(0.035, 0.11, 0.035), CFrame.new(0, -0.12, 0.04) * CFrame.Angles(math.rad(18), 0, 0), "Accent", pal)
	addPart(layers.micro, "HoloLens", Vector3.new(0.11, 0.10, 0.025), CFrame.new(0, 0.44, -0.16), "Optic", pal)
	addPart(layers.micro, "AnimBolt", Vector3.new(0.11, 0.038, 0.045), CFrame.new(0.15, 0.15, -0.32), "Metal", pal)
	addPart(layers.micro, "Selector", Vector3.new(0.03, 0.045, 0.24), CFrame.new(0.12, 0.07, -0.02) * CFrame.Angles(math.rad(-8), 0, 0), "Gunmetal", pal)
	addSideVents(layers, "HGVent", -1.32, -0.76, 0.105, 0.05, 4, Vector3.new(0.025, 0.04, 0.09), "Gunmetal", pal)
	addPinPair(layers, "RecPin1", 0.112, 0.02, 0.14, pal)
	addPinPair(layers, "RecPin2", 0.112, 0.02, -0.34, pal)
	return Vector3.new(0, 0.08, -2.46)
end

local function buildBurstVx(layers: LayerSet, pal: Palette): Vector3
	-- Bullpup 3-Round Precision Carbine
	addPart(layers.primary, "MainChassis", Vector3.new(0.22, 0.34, 1.66), CFrame.new(0, 0.06, 0.04), "Primary", pal)
	addPart(layers.primary, "UpperShroud", Vector3.new(0.19, 0.13, 1.54), CFrame.new(0, 0.26, -0.02), "Secondary", pal)
	addPart(layers.primary, "RearStock", Vector3.new(0.20, 0.42, 0.40), CFrame.new(0, 0.02, 1.00), "Primary", pal)

	addPart(layers.sub, "AnimMag", Vector3.new(0.12, 0.54, 0.24), CFrame.new(0, -0.30, 0.62) * CFrame.Angles(math.rad(12), 0, 0), "Gunmetal", pal)
	addPart(layers.sub, "PistolGrip", Vector3.new(0.14, 0.44, 0.18), CFrame.new(0, -0.26, -0.14) * CFrame.Angles(math.rad(-16), 0, 0), "Grip", pal)
	addPart(layers.sub, "AngledForegrip", Vector3.new(0.14, 0.15, 0.36), CFrame.new(0, -0.14, -0.82) * CFrame.Angles(math.rad(18), 0, 0), "Grip", pal)
	addPart(layers.sub, "FrontShroud", Vector3.new(0.18, 0.22, 0.68), CFrame.new(0, 0.08, -1.04), "Secondary", pal)
	addPart(layers.sub, "Barrel", Vector3.new(0.62, 0.10, 0.10), CFrame.new(0, 0.10, -1.58) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "ButtPad", Vector3.new(0.19, 0.44, 0.10), CFrame.new(0, 0.01, 1.24), "Grip", pal)
	addPart(layers.sub, "PrismBody", Vector3.new(0.42, 0.15, 0.15), CFrame.new(0, 0.56, -0.06) * CFrame.Angles(0, math.rad(90), 0), "Primary", pal, Enum.PartType.Cylinder)

	addPart(layers.joinery, "AnimBolt", Vector3.new(0.10, 0.038, 0.05), CFrame.new(-0.14, 0.22, -0.52), "Metal", pal)
	addPart(layers.joinery, "CarryBridge", Vector3.new(0.12, 0.06, 1.32), CFrame.new(0, 0.45, -0.08), "Primary", pal)
	addPart(layers.joinery, "BridgePostR", Vector3.new(0.10, 0.16, 0.14), CFrame.new(0, 0.36, 0.50), "Gunmetal", pal)
	addPart(layers.joinery, "BridgePostF", Vector3.new(0.10, 0.16, 0.14), CFrame.new(0, 0.36, -0.64), "Gunmetal", pal)
	addPart(layers.joinery, "TriggerGuard", Vector3.new(0.08, 0.035, 0.30), CFrame.new(0, -0.20, -0.34), "Primary", pal)
	addPart(layers.joinery, "FlashProngTop", Vector3.new(0.04, 0.03, 0.20), CFrame.new(0, 0.15, -1.92), "Gunmetal", pal)
	addPart(layers.joinery, "FlashProngBot", Vector3.new(0.04, 0.03, 0.20), CFrame.new(0, 0.05, -1.92), "Gunmetal", pal)
	addRailTeeth(layers, "BurstRail", -0.62, 0.48, 0.49, 0.09, 7, pal)

	addPart(layers.micro, "BurstGlowSide", Vector3.new(0.24, 0.04, 1.02), CFrame.new(0, 0.14, -0.02), "Accent", pal)
	tagAnim(addPart(layers.micro, "MagFloorGlow", Vector3.new(0.13, 0.055, 0.26), CFrame.new(0, -0.57, 0.56) * CFrame.Angles(math.rad(12), 0, 0), "Accent", pal), "AnimMag")
	addPart(layers.micro, "MuzzleCollar", Vector3.new(0.07, 0.13, 0.13), CFrame.new(0, 0.10, -1.80) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	addPart(layers.micro, "PrismLens", Vector3.new(0.03, 0.125, 0.125), CFrame.new(0, 0.56, -0.28) * CFrame.Angles(0, math.rad(90), 0), "Optic", pal, Enum.PartType.Cylinder)
	for i = 0, 2 do
		addPart(layers.micro, `BurstLed_{i}`, Vector3.new(0.21, 0.03, 0.045), CFrame.new(0, 0.18, 0.62 + i * 0.08), "Accent", pal)
	end
	addSideVents(layers, "BurstVent", -1.28, -0.82, 0.096, 0.11, 4, Vector3.new(0.02, 0.045, 0.08), "Gunmetal", pal)
	addPinPair(layers, "BurstPin", 0.114, 0.02, 0.28, pal)
	return Vector3.new(0, 0.10, -2.04)
end

local function buildBreach12(layers: LayerSet, pal: Palette): Vector3
	addPart(layers.primary, "Receiver", Vector3.new(0.26, 0.34, 1.04), CFrame.new(0, 0.06, -0.10), "Primary", pal)
	addPart(layers.primary, "TopHeatShroud", Vector3.new(0.20, 0.09, 1.76), CFrame.new(0, 0.27, -0.68), "Secondary", pal)

	addPart(layers.sub, "HeavyBarrel", Vector3.new(1.65, 0.145, 0.145), CFrame.new(0, 0.15, -1.32) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "MagTube", Vector3.new(1.50, 0.12, 0.12), CFrame.new(0, 0.00, -1.24) * CFrame.Angles(0, math.rad(90), 0), "Gunmetal", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "AnimPump", Vector3.new(0.25, 0.21, 0.68), CFrame.new(0, -0.02, -1.06), "Secondary", pal)
	addPart(layers.sub, "BreachChoke", Vector3.new(0.20, 0.22, 0.24), CFrame.new(0, 0.12, -2.14), "Primary", pal)
	addPart(layers.sub, "StockBody", Vector3.new(0.18, 0.32, 0.94), CFrame.new(0, -0.04, 0.84) * CFrame.Angles(math.rad(-7), 0, 0), "Primary", pal)
	addPart(layers.sub, "StockPad", Vector3.new(0.19, 0.42, 0.11), CFrame.new(0, -0.08, 1.32), "Grip", pal)
	addPart(layers.sub, "PistolGrip", Vector3.new(0.15, 0.44, 0.19), CFrame.new(0, -0.25, 0.32) * CFrame.Angles(math.rad(-18), 0, 0), "Grip", pal)

	addPart(layers.joinery, "BarrelClamp", Vector3.new(0.17, 0.26, 0.11), CFrame.new(0, 0.08, -1.84), "Primary", pal)
	tagAnim(addPart(layers.joinery, "ActionBarL", Vector3.new(0.025, 0.04, 0.64), CFrame.new(-0.10, 0.0, -0.68), "Metal", pal), "AnimPump")
	tagAnim(addPart(layers.joinery, "ActionBarR", Vector3.new(0.025, 0.04, 0.64), CFrame.new(0.10, 0.0, -0.68), "Metal", pal), "AnimPump")
	addPart(layers.joinery, "ShellRack", Vector3.new(0.05, 0.13, 0.54), CFrame.new(-0.145, 0.09, -0.08), "Gunmetal", pal)
	addPart(layers.joinery, "TriggerGuard", Vector3.new(0.08, 0.035, 0.30), CFrame.new(0, -0.19, 0.08), "Gunmetal", pal)
	addPart(layers.joinery, "GhostRing", Vector3.new(0.10, 0.10, 0.06), CFrame.new(0, 0.36, 0.18), "Gunmetal", pal)

	tagAnim(addPart(layers.micro, "PumpAccent", Vector3.new(0.27, 0.042, 0.46), CFrame.new(0, -0.02, -1.06), "Accent", pal), "AnimPump")
	addPart(layers.micro, "ChokeGlow", Vector3.new(0.22, 0.20, 0.05), CFrame.new(0, 0.12, -2.23), "Accent", pal)
	addPart(layers.micro, "FrontBlade", Vector3.new(0.04, 0.10, 0.08), CFrame.new(0, 0.28, -2.08), "Accent", pal)
	addPart(layers.micro, "AnimBolt", Vector3.new(0.03, 0.10, 0.28), CFrame.new(0.13, 0.11, -0.22), "Metal", pal)
	-- 4 Individual Side-Saddle Energy Shells
	for i = 0, 3 do
		local sz = 0.10 - i * 0.125
		addPart(layers.micro, `ShellBody_{i}`, Vector3.new(0.19, 0.062, 0.062), CFrame.new(-0.175, 0.11, sz) * CFrame.Angles(0, 0, math.rad(90)), "Accent", pal, Enum.PartType.Cylinder)
		addPart(layers.micro, `ShellBrass_{i}`, Vector3.new(0.055, 0.068, 0.068), CFrame.new(-0.175, 0.01, sz) * CFrame.Angles(0, 0, math.rad(90)), "Brass", pal, Enum.PartType.Cylinder)
	end
	for i = 0, 4 do
		local rz = -1.32 + i * 0.13
		for _, side in { -1, 1 } do
			tagAnim(addPart(layers.micro, `PumpRib_{i}_{side}`, Vector3.new(0.02, 0.15, 0.035), CFrame.new(side * 0.128, -0.02, rz), "Gunmetal", pal), "AnimPump")
		end
	end
	addSideVents(layers, "HeatVent", -1.42, -0.62, 0.104, 0.27, 6, Vector3.new(0.02, 0.032, 0.07), "Gunmetal", pal)
	return Vector3.new(0, 0.14, -2.28)
end

local function buildRailX50(layers: LayerSet, pal: Palette): Vector3
	addPart(layers.primary, "ChassisCore", Vector3.new(0.22, 0.32, 1.54), CFrame.new(0, 0.05, -0.10), "Primary", pal)
	addPart(layers.primary, "ChassisArmor", Vector3.new(0.24, 0.20, 1.32), CFrame.new(0, 0.11, -0.14), "Secondary", pal)

	addPart(layers.sub, "RailTop", Vector3.new(0.11, 0.08, 1.98), CFrame.new(0, 0.17, -1.78), "Primary", pal)
	addPart(layers.sub, "RailBot", Vector3.new(0.11, 0.08, 1.98), CFrame.new(0, 0.01, -1.78), "Primary", pal)
	addPart(layers.sub, "PlasmaCore", Vector3.new(1.90, 0.066, 0.066), CFrame.new(0, 0.09, -1.74) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "MuzzleBrake", Vector3.new(0.17, 0.24, 0.26), CFrame.new(0, 0.09, -2.82), "Gunmetal", pal)
	addPart(layers.sub, "ScopeTube", Vector3.new(0.92, 0.14, 0.14), CFrame.new(0, 0.44, -0.16) * CFrame.Angles(0, math.rad(90), 0), "Primary", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "ScopeBell", Vector3.new(0.28, 0.21, 0.21), CFrame.new(0, 0.44, -0.72) * CFrame.Angles(0, math.rad(90), 0), "Gunmetal", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "ScopeEye", Vector3.new(0.20, 0.17, 0.17), CFrame.new(0, 0.44, 0.38) * CFrame.Angles(0, math.rad(90), 0), "Gunmetal", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "AnimMag", Vector3.new(0.13, 0.36, 0.34), CFrame.new(0, -0.26, -0.38), "Primary", pal)
	addPart(layers.sub, "StockBody", Vector3.new(0.16, 0.32, 0.98), CFrame.new(0, -0.02, 1.08), "Primary", pal)
	addPart(layers.sub, "CheekRest", Vector3.new(0.18, 0.09, 0.52), CFrame.new(0, 0.19, 1.02), "Secondary", pal)
	addPart(layers.sub, "ButtPad", Vector3.new(0.17, 0.44, 0.11), CFrame.new(0, -0.03, 1.58), "Grip", pal)
	addPart(layers.sub, "Grip", Vector3.new(0.14, 0.46, 0.18), CFrame.new(0, -0.26, 0.40) * CFrame.Angles(math.rad(-14), 0, 0), "Grip", pal)

	addPart(layers.joinery, "ScopeRing1", Vector3.new(0.14, 0.17, 0.09), CFrame.new(0, 0.33, 0.06), "Metal", pal)
	addPart(layers.joinery, "ScopeRing2", Vector3.new(0.14, 0.17, 0.09), CFrame.new(0, 0.33, -0.38), "Metal", pal)
	for _, yz in { -1.06, -1.74, -2.38 } do
		addPart(layers.joinery, `RailYoke_{yz}`, Vector3.new(0.16, 0.26, 0.10), CFrame.new(0, 0.09, yz), "Metal", pal)
	end
	addPart(layers.joinery, "BipodL", Vector3.new(0.68, 0.055, 0.055), CFrame.new(-0.11, -0.07, -1.36) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(layers.joinery, "BipodR", Vector3.new(0.68, 0.055, 0.055), CFrame.new(0.11, -0.07, -1.36) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(layers.joinery, "AnimBolt", Vector3.new(0.16, 0.05, 0.05), CFrame.new(0.16, 0.12, 0.14), "Metal", pal)
	addRailTeeth(layers, "SniperRail", -0.68, 0.42, 0.23, 0.10, 8, pal)

	addPart(layers.micro, "ScopeLens", Vector3.new(0.03, 0.185, 0.185), CFrame.new(0, 0.44, -0.86) * CFrame.Angles(0, math.rad(90), 0), "Optic", pal, Enum.PartType.Cylinder)
	addPart(layers.micro, "ScopeTurretTop", Vector3.new(0.08, 0.07, 0.07), CFrame.new(0, 0.53, -0.16) * CFrame.Angles(0, 0, math.rad(90)), "Metal", pal, Enum.PartType.Cylinder)
	addPart(layers.micro, "MuzzleGlow", Vector3.new(0.18, 0.23, 0.045), CFrame.new(0, 0.09, -2.93), "Accent", pal)
	tagAnim(addPart(layers.micro, "MagAccent", Vector3.new(0.145, 0.045, 0.26), CFrame.new(0, -0.34, -0.38), "Accent", pal), "AnimMag")
	addSideVents(layers, "RailFin", -2.20, -1.24, 0.06, 0.09, 6, Vector3.new(0.035, 0.16, 0.035), "Gunmetal", pal)
	return Vector3.new(0, 0.09, -2.98)
end

local function buildVolt19(layers: LayerSet, pal: Palette): Vector3
	addPart(layers.primary, "AnimBolt", Vector3.new(0.16, 0.18, 0.88), CFrame.new(0, 0.15, -0.16), "Secondary", pal)
	addPart(layers.primary, "LowerFrame", Vector3.new(0.15, 0.11, 0.80), CFrame.new(0, 0.02, -0.12), "Primary", pal)

	addPart(layers.sub, "Barrel", Vector3.new(0.22, 0.085, 0.085), CFrame.new(0, 0.14, -0.62) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "Grip", Vector3.new(0.14, 0.46, 0.20), CFrame.new(0, -0.22, 0.18) * CFrame.Angles(math.rad(-16), 0, 0), "Grip", pal)
	addPart(layers.sub, "LaserPod", Vector3.new(0.11, 0.09, 0.24), CFrame.new(0, -0.06, -0.38), "Gunmetal", pal)
	tagAnim(addPart(layers.sub, "MicroDotFrame", Vector3.new(0.11, 0.09, 0.17), CFrame.new(0, 0.28, 0.06), "Primary", pal), "AnimBolt")

	addPart(layers.joinery, "MagwellFlare", Vector3.new(0.16, 0.05, 0.23), CFrame.new(0, -0.42, 0.23) * CFrame.Angles(math.rad(-16), 0, 0), "Gunmetal", pal)
	addPart(layers.joinery, "TriggerGuard", Vector3.new(0.06, 0.03, 0.24), CFrame.new(0, -0.14, -0.04), "Primary", pal)
	addPart(layers.joinery, "TriggerGuardF", Vector3.new(0.06, 0.12, 0.035), CFrame.new(0, -0.08, -0.16), "Primary", pal)

	tagAnim(addPart(layers.micro, "SlideGlow", Vector3.new(0.175, 0.032, 0.62), CFrame.new(0, 0.16, -0.17), "Accent", pal), "AnimBolt")
	addPart(layers.micro, "AnimMag", Vector3.new(0.15, 0.065, 0.22), CFrame.new(0, -0.47, 0.25) * CFrame.Angles(math.rad(-16), 0, 0), "Accent", pal)
	tagAnim(addPart(layers.micro, "EjectionPort", Vector3.new(0.165, 0.065, 0.19), CFrame.new(0, 0.19, -0.20), "Metal", pal), "AnimBolt")
	tagAnim(addPart(layers.micro, "MicroLens", Vector3.new(0.08, 0.06, 0.02), CFrame.new(0, 0.28, -0.01), "Optic", pal), "AnimBolt")
	tagAnim(addPart(layers.micro, "FrontSight", Vector3.new(0.03, 0.045, 0.05), CFrame.new(0, 0.26, -0.54), "Accent", pal), "AnimBolt")
	addPart(layers.micro, "LaserEmitter", Vector3.new(0.03, 0.05, 0.05), CFrame.new(0, -0.06, -0.50) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	addPart(layers.micro, "Trigger", Vector3.new(0.03, 0.10, 0.03), CFrame.new(0, -0.08, 0.0) * CFrame.Angles(math.rad(18), 0, 0), "Accent", pal)
	for i = 0, 3 do
		local sz = 0.08 + i * (0.14 / 3)
		for _, side in { -1, 1 } do
			tagAnim(addPart(layers.micro, `RearSerr_{i}_{side}`, Vector3.new(0.012, 0.10, 0.018), CFrame.new(side * 0.082, 0.15, sz), "Gunmetal", pal), "AnimBolt")
		end
	end
	addPinPair(layers, "VoltPin", 0.078, 0.04, -0.06, pal)
	return Vector3.new(0, 0.14, -0.74)
end

local function buildUziFlux(layers: LayerSet, pal: Palette): Vector3
	addPart(layers.primary, "UpperReceiver", Vector3.new(0.20, 0.30, 0.94), CFrame.new(0, 0.11, -0.10), "Primary", pal)
	addPart(layers.primary, "TopCover", Vector3.new(0.18, 0.08, 0.88), CFrame.new(0, 0.29, -0.10), "Secondary", pal)

	addPart(layers.sub, "BarrelNut", Vector3.new(0.10, 0.17, 0.17), CFrame.new(0, 0.12, -0.60) * CFrame.Angles(0, math.rad(90), 0), "Gunmetal", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "Barrel", Vector3.new(0.38, 0.115, 0.115), CFrame.new(0, 0.12, -0.78) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "CenterGrip", Vector3.new(0.15, 0.46, 0.20), CFrame.new(0, -0.24, 0.02) * CFrame.Angles(math.rad(-7), 0, 0), "Grip", pal)
	addPart(layers.sub, "AnimMag", Vector3.new(0.11, 0.70, 0.14), CFrame.new(0, -0.54, 0.06) * CFrame.Angles(math.rad(-7), 0, 0), "Primary", pal)
	addPart(layers.sub, "ForePanel", Vector3.new(0.18, 0.14, 0.34), CFrame.new(0, -0.06, -0.36), "Grip", pal)
	addPart(layers.sub, "BraceButt", Vector3.new(0.12, 0.30, 0.07), CFrame.new(0, 0.08, 0.92), "Grip", pal)

	addPart(layers.joinery, "BraceRodTop", Vector3.new(0.54, 0.045, 0.045), CFrame.new(0, 0.16, 0.65) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(layers.joinery, "BraceRodBot", Vector3.new(0.54, 0.045, 0.045), CFrame.new(0, 0.02, 0.65) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(layers.joinery, "SightEarL", Vector3.new(0.025, 0.09, 0.08), CFrame.new(-0.06, 0.36, -0.46), "Primary", pal)
	addPart(layers.joinery, "SightEarR", Vector3.new(0.025, 0.09, 0.08), CFrame.new(0.06, 0.36, -0.46), "Primary", pal)
	addPart(layers.joinery, "TriggerGuard", Vector3.new(0.07, 0.032, 0.24), CFrame.new(0, -0.20, -0.16), "Primary", pal)

	addPart(layers.micro, "EnergyBand", Vector3.new(0.22, 0.042, 0.72), CFrame.new(0, 0.15, -0.10), "Accent", pal)
	tagAnim(addPart(layers.micro, "MagBumper", Vector3.new(0.125, 0.08, 0.16), CFrame.new(0, -0.88, 0.10) * CFrame.Angles(math.rad(-7), 0, 0), "Accent", pal), "AnimMag")
	tagAnim(addPart(layers.micro, "MagStripe", Vector3.new(0.12, 0.38, 0.04), CFrame.new(0, -0.62, 0.05) * CFrame.Angles(math.rad(-7), 0, 0), "Accent", pal), "AnimMag")
	addPart(layers.micro, "AnimBolt", Vector3.new(0.07, 0.095, 0.095), CFrame.new(0, 0.36, -0.10) * CFrame.Angles(0, 0, math.rad(90)), "Metal", pal, Enum.PartType.Cylinder)
	addPart(layers.micro, "MuzzleRing", Vector3.new(0.04, 0.135, 0.135), CFrame.new(0, 0.12, -0.96) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	addSideVents(layers, "UziChannel", -0.38, 0.18, 0.104, 0.07, 4, Vector3.new(0.018, 0.045, 0.09), "Gunmetal", pal)
	return Vector3.new(0, 0.12, -1.02)
end

local function buildApexRevolver(layers: LayerSet, pal: Palette): Vector3
	addPart(layers.primary, "TopStrap", Vector3.new(0.13, 0.075, 0.48), CFrame.new(0, 0.26, -0.02), "Primary", pal)
	addPart(layers.primary, "RearBreech", Vector3.new(0.15, 0.32, 0.24), CFrame.new(0, 0.10, 0.24), "Primary", pal)
	addPart(layers.primary, "BottomFrame", Vector3.new(0.13, 0.095, 0.42), CFrame.new(0, -0.08, -0.02), "Primary", pal)

	addPart(layers.sub, "AnimCylinder", Vector3.new(0.28, 0.26, 0.26), CFrame.new(0, 0.10, -0.03) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "BarrelShroud", Vector3.new(0.125, 0.21, 0.78), CFrame.new(0, 0.12, -0.66), "Secondary", pal)
	addPart(layers.sub, "BarrelTopRib", Vector3.new(0.095, 0.06, 0.78), CFrame.new(0, 0.25, -0.66), "Primary", pal)
	addPart(layers.sub, "InnerBarrel", Vector3.new(0.84, 0.095, 0.095), CFrame.new(0, 0.17, -0.68) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "GripUpper", Vector3.new(0.14, 0.34, 0.20), CFrame.new(0, -0.16, 0.36) * CFrame.Angles(math.rad(-24), 0, 0), "Grip", pal)
	addPart(layers.sub, "GripLower", Vector3.new(0.145, 0.28, 0.22), CFrame.new(0, -0.38, 0.48) * CFrame.Angles(math.rad(-34), 0, 0), "Grip", pal)

	addPart(layers.joinery, "AnimBolt", Vector3.new(0.05, 0.14, 0.13), CFrame.new(0, 0.24, 0.38) * CFrame.Angles(math.rad(-28), 0, 0), "Metal", pal)
	addPart(layers.joinery, "TriggerGuard", Vector3.new(0.06, 0.03, 0.24), CFrame.new(0, -0.20, 0.08), "Gunmetal", pal)
	addPart(layers.joinery, "UnderlugRod", Vector3.new(0.70, 0.075, 0.075), CFrame.new(0, 0.05, -0.62) * CFrame.Angles(0, math.rad(90), 0), "Gunmetal", pal, Enum.PartType.Cylinder)

	addPart(layers.micro, "BarrelAccent", Vector3.new(0.14, 0.03, 0.66), CFrame.new(0, 0.14, -0.66), "Accent", pal)
	addPart(layers.micro, "FrontRamp", Vector3.new(0.035, 0.065, 0.10), CFrame.new(0, 0.30, -1.00), "Accent", pal)
	addPart(layers.micro, "GripMedallion", Vector3.new(0.155, 0.12, 0.08), CFrame.new(0, -0.28, 0.42) * CFrame.Angles(math.rad(-28), 0, 0), "Accent", pal)
	addPart(layers.micro, "Trigger", Vector3.new(0.03, 0.10, 0.03), CFrame.new(0, -0.12, 0.10) * CFrame.Angles(math.rad(18), 0, 0), "Accent", pal)
	-- 6 Cylinder flutes + brass rims (all spin rigidly with AnimCylinder!)
	for i = 0, 5 do
		local ang = math.rad(i * 60 + 30)
		local fx = math.cos(ang) * 0.122
		local fy = 0.10 + math.sin(ang) * 0.122
		tagAnim(addPart(layers.micro, `Flute_{i}`, Vector3.new(0.20, 0.038, 0.038), CFrame.new(fx, fy, -0.03) * CFrame.Angles(0, math.rad(90), 0), "Gunmetal", pal, Enum.PartType.Cylinder), "AnimCylinder")
		local rx = math.cos(ang) * 0.076
		local ry = 0.10 + math.sin(ang) * 0.076
		tagAnim(addPart(layers.micro, `Cartridge_{i}`, Vector3.new(0.03, 0.052, 0.052), CFrame.new(rx, ry, 0.12) * CFrame.Angles(0, math.rad(90), 0), "Brass", pal, Enum.PartType.Cylinder), "AnimCylinder")
	end
	addSideVents(layers, "RibVent", -0.92, -0.38, 0.052, 0.25, 4, Vector3.new(0.02, 0.032, 0.085), "Gunmetal", pal)
	return Vector3.new(0, 0.17, -1.14)
end

local function buildIonBeam(layers: LayerSet, pal: Palette): Vector3
	addPart(layers.primary, "MainBody", Vector3.new(0.18, 0.26, 0.80), CFrame.new(0, 0.11, -0.04), "Primary", pal)
	addPart(layers.primary, "UpperCowl", Vector3.new(0.16, 0.10, 0.74), CFrame.new(0, 0.27, -0.04), "Secondary", pal)

	addPart(layers.sub, "ForkTop", Vector3.new(0.12, 0.06, 0.54), CFrame.new(0, 0.22, -0.66), "Secondary", pal)
	addPart(layers.sub, "ForkBot", Vector3.new(0.12, 0.06, 0.54), CFrame.new(0, 0.04, -0.66), "Primary", pal)
	addPart(layers.sub, "PlasmaRod", Vector3.new(0.50, 0.08, 0.08), CFrame.new(0, 0.13, -0.64) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "AnimMag", Vector3.new(0.34, 0.14, 0.14), CFrame.new(0, 0.12, -0.10) * CFrame.Angles(0, math.rad(90), 0), "Optic", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "Grip", Vector3.new(0.14, 0.46, 0.19), CFrame.new(0, -0.22, 0.22) * CFrame.Angles(math.rad(-18), 0, 0), "Grip", pal)
	addPart(layers.sub, "GripBack", Vector3.new(0.12, 0.42, 0.06), CFrame.new(0, -0.21, 0.31) * CFrame.Angles(math.rad(-18), 0, 0), "Secondary", pal)

	for idx, rz in { -0.54, -0.72, -0.88 } do
		local role: ColorRole = if idx == 3 then "Accent" else "Metal"
		addPart(layers.joinery, `FocusRing_{idx}`, Vector3.new(0.045, 0.16, 0.16), CFrame.new(0, 0.13, rz) * CFrame.Angles(0, math.rad(90), 0), role, pal, Enum.PartType.Cylinder)
	end
	addPart(layers.joinery, "KnuckleGuard", Vector3.new(0.07, 0.035, 0.28), CFrame.new(0, -0.16, -0.02), "Gunmetal", pal)

	for i = 0, 5 do
		addPart(layers.micro, `HeatFin_{i}`, Vector3.new(0.135, 0.055, 0.035), CFrame.new(0, 0.34, 0.22 - i * 0.10), "Metal", pal)
	end
	addPart(layers.micro, "RearScreen", Vector3.new(0.12, 0.10, 0.035), CFrame.new(0, 0.18, 0.38), "Accent", pal)
	addPart(layers.micro, "Trigger", Vector3.new(0.03, 0.095, 0.03), CFrame.new(0, -0.08, 0.04) * CFrame.Angles(math.rad(18), 0, 0), "Accent", pal)
	return Vector3.new(0, 0.13, -0.96)
end

local function buildAeroKatana(layers: LayerSet, pal: Palette): Vector3
	addPart(layers.primary, "Hilt", Vector3.new(0.10, 0.13, 0.88), CFrame.new(0, 0, 0.50), "Grip", pal)
	addPart(layers.primary, "TsubaCore", Vector3.new(0.24, 0.34, 0.065), CFrame.new(0, 0, 0.04), "Secondary", pal)

	-- Gently curving 5-segment katana blade + luminous edge
	for i = 0, 4 do
		local t = i / 4
		local z = -0.26 - i * 0.46
		local yCurve = 0.14 * (t * t)
		local pitch = math.rad(t * 7.5)
		addPart(layers.sub, `BladeSpine_{i}`, Vector3.new(0.048, 0.095, 0.48), CFrame.new(0, 0.03 + yCurve, z) * CFrame.Angles(pitch, 0, 0), "Primary", pal)
		addPart(layers.micro, `EnergyEdge_{i}`, Vector3.new(0.026, 0.048, 0.49), CFrame.new(0, -0.035 + yCurve, z) * CFrame.Angles(pitch, 0, 0), "Accent", pal)
	end
	addPart(layers.sub, "KissakiTip", Vector3.new(0.036, 0.08, 0.26), CFrame.new(0, 0.18, -2.44) * CFrame.Angles(math.rad(16), 0, 0), "Accent", pal)

	addPart(layers.joinery, "HabakiCollar", Vector3.new(0.075, 0.14, 0.13), CFrame.new(0, 0.01, -0.04), "Metal", pal)
	addPart(layers.joinery, "FuchiCollar", Vector3.new(0.115, 0.145, 0.09), CFrame.new(0, 0, 0.12), "Metal", pal)
	addPart(layers.joinery, "KashiraPommel", Vector3.new(0.115, 0.145, 0.11), CFrame.new(0, 0, 0.96), "Metal", pal)
	addPart(layers.joinery, "TsubaInner", Vector3.new(0.17, 0.25, 0.08), CFrame.new(0, 0, 0.04), "Primary", pal)

	addPart(layers.micro, "TsubaGlowTop", Vector3.new(0.10, 0.035, 0.085), CFrame.new(0, 0.13, 0.04), "Accent", pal)
	addPart(layers.micro, "TsubaGlowBot", Vector3.new(0.10, 0.035, 0.085), CFrame.new(0, -0.13, 0.04), "Accent", pal)
	addPart(layers.micro, "PommelGlow", Vector3.new(0.12, 0.08, 0.04), CFrame.new(0, 0, 1.02), "Accent", pal)
	for i = 0, 6 do
		addPart(layers.micro, `TsukaWrap_{i}`, Vector3.new(0.115, 0.145, 0.055), CFrame.new(0, 0, 0.22 + i * 0.108) * CFrame.Angles(math.rad(22), 0, 0), "Primary", pal)
	end
	return Vector3.new(0, 0.18, -2.58)
end

local function buildVortexScythe(layers: LayerSet, pal: Palette): Vector3
	addPart(layers.primary, "Shaft", Vector3.new(3.25, 0.11, 0.11), CFrame.new(0, 0, -0.35) * CFrame.Angles(0, math.rad(90), 0), "Primary", pal, Enum.PartType.Cylinder)
	addPart(layers.primary, "HeadMount", Vector3.new(0.16, 0.26, 0.38), CFrame.new(0, 0.05, -1.96), "Secondary", pal)

	addPart(layers.sub, "GripRear", Vector3.new(0.55, 0.135, 0.135), CFrame.new(0, 0, 0.56) * CFrame.Angles(0, math.rad(90), 0), "Grip", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "GripFront", Vector3.new(0.55, 0.135, 0.135), CFrame.new(0, 0, -0.86) * CFrame.Angles(0, math.rad(90), 0), "Grip", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "HeadBackFin", Vector3.new(0.09, 0.14, 0.26), CFrame.new(0, 0.16, -2.14) * CFrame.Angles(math.rad(24), 0, 0), "Primary", pal)
	-- Continuous overlapping 4-segment crescent scythe blade + inner razor glow
	local bladeSegs = {
		{ y = -0.26, z = -2.02, rx = -8, h = 0.42, w = 0.24 },
		{ y = -0.60, z = -1.94, rx = -24, h = 0.42, w = 0.22 },
		{ y = -0.90, z = -1.72, rx = -46, h = 0.38, w = 0.18 },
		{ y = -1.10, z = -1.42, rx = -72, h = 0.34, w = 0.12 },
	}
	for i, seg in bladeSegs do
		local cf = CFrame.new(0, seg.y, seg.z) * CFrame.Angles(math.rad(seg.rx), 0, 0)
		addPart(layers.sub, `CrescentSpine_{i}`, Vector3.new(0.06, seg.h, seg.w), cf, "Primary", pal)
		addPart(layers.micro, `CrescentEdge_{i}`, Vector3.new(0.036, seg.h * 1.04, 0.065), cf * CFrame.new(0, 0, seg.w * 0.46), "Accent", pal)
	end

	addPart(layers.joinery, "HydraulicStrut", Vector3.new(0.58, 0.06, 0.06), CFrame.new(0, -0.18, -1.68) * CFrame.Angles(math.rad(38), math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(layers.joinery, "ShaftCollar", Vector3.new(0.14, 0.15, 0.13), CFrame.new(0, 0, -1.46), "Gunmetal", pal)
	addPart(layers.joinery, "PommelSpike", Vector3.new(0.24, 0.12, 0.12), CFrame.new(0, 0, 1.38) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)

	addPart(layers.micro, "ShaftRing1", Vector3.new(0.05, 0.145, 0.145), CFrame.new(0, 0, 0.26) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	addPart(layers.micro, "ShaftRing2", Vector3.new(0.05, 0.145, 0.145), CFrame.new(0, 0, -1.14) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	addPart(layers.micro, "HeadAccent", Vector3.new(0.18, 0.04, 0.30), CFrame.new(0, 0.07, -1.96), "Accent", pal)
	addPinPair(layers, "PivotBolt", 0.09, 0.04, -1.96, pal)
	return Vector3.new(0, -0.68, -1.96)
end

local function buildShadeDagger(layers: LayerSet, pal: Palette): Vector3
	addPart(layers.primary, "GripFrame", Vector3.new(0.095, 0.14, 0.54), CFrame.new(0, 0, 0.32), "Grip", pal)
	addPart(layers.primary, "Bolster", Vector3.new(0.11, 0.22, 0.09), CFrame.new(0, 0, 0.02), "Secondary", pal)

	addPart(layers.sub, "BladeSpine", Vector3.new(0.046, 0.10, 0.78), CFrame.new(0, 0.035, -0.40), "Primary", pal)
	addPart(layers.sub, "BladeTip", Vector3.new(0.038, 0.085, 0.28), CFrame.new(0, 0.015, -0.88) * CFrame.Angles(math.rad(-14), 0, 0), "Primary", pal)
	addPart(layers.micro, "PlasmaEdge", Vector3.new(0.024, 0.055, 0.80), CFrame.new(0, -0.035, -0.42), "Accent", pal)
	addPart(layers.micro, "TipEdge", Vector3.new(0.022, 0.045, 0.28), CFrame.new(0, -0.03, -0.88) * CFrame.Angles(math.rad(-14), 0, 0), "Accent", pal)

	-- Rear Karambit Finger Ring
	addPart(layers.joinery, "RingTop", Vector3.new(0.07, 0.04, 0.18), CFrame.new(0, 0.085, 0.68), "Metal", pal)
	addPart(layers.joinery, "RingBot", Vector3.new(0.07, 0.04, 0.18), CFrame.new(0, -0.085, 0.68), "Metal", pal)
	addPart(layers.joinery, "RingRear", Vector3.new(0.07, 0.21, 0.045), CFrame.new(0, 0, 0.76), "Accent", pal)
	addPart(layers.joinery, "ThumbRamp", Vector3.new(0.065, 0.05, 0.14), CFrame.new(0, 0.10, -0.08) * CFrame.Angles(math.rad(-18), 0, 0), "Gunmetal", pal)

	addPart(layers.micro, "GripScale", Vector3.new(0.11, 0.095, 0.42), CFrame.new(0, 0, 0.32), "Primary", pal)
	addPart(layers.micro, "BladeFuller", Vector3.new(0.055, 0.028, 0.44), CFrame.new(0, 0.035, -0.34), "Metal", pal)
	addSideVents(layers, "BladeCut", -0.52, -0.18, 0.026, 0.035, 3, Vector3.new(0.015, 0.022, 0.06), "Accent", pal)
	addPinPair(layers, "DaggerBolt1", 0.058, 0, 0.18, pal)
	addPinPair(layers, "DaggerBolt2", 0.058, 0, 0.46, pal)
	return Vector3.new(0, 0, -1.04)
end

local function buildAegisShield(layers: LayerSet, pal: Palette): Vector3
	addPart(layers.primary, "CenterHull", Vector3.new(1.06, 2.04, 0.12), CFrame.new(0, -0.04, -0.58), "Primary", pal)
	addPart(layers.primary, "WingL", Vector3.new(0.46, 1.84, 0.10), CFrame.new(-0.70, -0.04, -0.49) * CFrame.Angles(0, math.rad(24), 0), "Secondary", pal)
	addPart(layers.primary, "WingR", Vector3.new(0.46, 1.84, 0.10), CFrame.new(0.70, -0.04, -0.49) * CFrame.Angles(0, math.rad(-24), 0), "Secondary", pal)

	addPart(layers.sub, "LowerArmor", Vector3.new(0.92, 1.04, 0.15), CFrame.new(0, -0.42, -0.61), "Secondary", pal)
	addPart(layers.sub, "ViewportGlass", Vector3.new(0.78, 0.42, 0.08), CFrame.new(0, 0.54, -0.61), "Optic", pal)
	addPart(layers.sub, "GripBar", Vector3.new(0.44, 0.09, 0.09), CFrame.new(0.20, 0.0, -0.34) * CFrame.Angles(0, 0, math.rad(90)), "Grip", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "ArmPad", Vector3.new(0.26, 0.58, 0.09), CFrame.new(-0.20, 0.0, -0.44), "Grip", pal)

	addPart(layers.joinery, "ViewFrameTop", Vector3.new(0.90, 0.09, 0.14), CFrame.new(0, 0.78, -0.60), "Gunmetal", pal)
	addPart(layers.joinery, "ViewFrameBot", Vector3.new(0.90, 0.09, 0.14), CFrame.new(0, 0.30, -0.60), "Gunmetal", pal)
	addPart(layers.joinery, "ViewFrameL", Vector3.new(0.09, 0.54, 0.14), CFrame.new(-0.42, 0.54, -0.60), "Gunmetal", pal)
	addPart(layers.joinery, "ViewFrameR", Vector3.new(0.09, 0.54, 0.14), CFrame.new(0.42, 0.54, -0.60), "Gunmetal", pal)
	addPart(layers.joinery, "RearSpine", Vector3.new(0.46, 1.34, 0.10), CFrame.new(0, 0, -0.49), "Gunmetal", pal)

	addPart(layers.micro, "HoloRailTop", Vector3.new(0.98, 0.07, 0.16), CFrame.new(0, 0.96, -0.60), "Accent", pal)
	addPart(layers.micro, "HoloRailBot", Vector3.new(0.92, 0.07, 0.16), CFrame.new(0, -1.00, -0.60), "Accent", pal)
	addPart(layers.micro, "HoloEdgeL", Vector3.new(0.055, 1.56, 0.12), CFrame.new(-0.90, -0.04, -0.42) * CFrame.Angles(0, math.rad(24), 0), "Accent", pal)
	addPart(layers.micro, "HoloEdgeR", Vector3.new(0.055, 1.56, 0.12), CFrame.new(0.90, -0.04, -0.42) * CFrame.Angles(0, math.rad(-24), 0), "Accent", pal)
	addPart(layers.micro, "CenterEmblem", Vector3.new(0.22, 0.36, 0.05), CFrame.new(0, -0.34, -0.70), "Accent", pal)
	return Vector3.new(0, 0.0, -0.82)
end

local function buildPulseOrb(layers: LayerSet, pal: Palette): Vector3
	addPart(layers.primary, "InnerCore", Vector3.new(0.44, 0.44, 0.44), CFrame.new(0, 0, -0.45), "Primary", pal, Enum.PartType.Ball)
	addPart(layers.sub, "UpperShell", Vector3.new(0.42, 0.18, 0.42), CFrame.new(0, 0.13, -0.45), "Secondary", pal, Enum.PartType.Ball)
	addPart(layers.sub, "LowerShell", Vector3.new(0.42, 0.18, 0.42), CFrame.new(0, -0.13, -0.45), "Secondary", pal, Enum.PartType.Ball)
	addPart(layers.joinery, "FuseNeck", Vector3.new(0.12, 0.18, 0.18), CFrame.new(0, 0.25, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Gunmetal", pal, Enum.PartType.Cylinder)
	addPart(layers.joinery, "SpoonTop", Vector3.new(0.06, 0.038, 0.18), CFrame.new(0, 0.31, -0.52) * CFrame.Angles(math.rad(-14), 0, 0), "Metal", pal)
	addPart(layers.joinery, "SpoonArm", Vector3.new(0.06, 0.26, 0.038), CFrame.new(0, 0.16, -0.66) * CFrame.Angles(math.rad(16), 0, 0), "Metal", pal)
	addPart(layers.micro, "EquatorRing", Vector3.new(0.075, 0.49, 0.49), CFrame.new(0, 0, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Accent", pal, Enum.PartType.Cylinder)
	addPart(layers.micro, "PinRing", Vector3.new(0.03, 0.12, 0.12), CFrame.new(0, 0.28, -0.32), "Accent", pal, Enum.PartType.Cylinder)
	for i = 0, 3 do
		local ang = math.rad(i * 90 + 45)
		local mx = math.cos(ang) * 0.20
		local mz = -0.45 + math.sin(ang) * 0.20
		addPart(layers.joinery, `Meridian_{i}`, Vector3.new(0.055, 0.30, 0.06), CFrame.new(mx, 0, mz) * CFrame.Angles(0, -ang, 0), "Primary", pal)
	end
	return Vector3.new(0, 0, -0.78)
end

local function buildPrismSmoke(layers: LayerSet, pal: Palette): Vector3
	addPart(layers.primary, "Canister", Vector3.new(0.56, 0.29, 0.29), CFrame.new(0, 0, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Primary", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "TopCollar", Vector3.new(0.09, 0.34, 0.34), CFrame.new(0, 0.20, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Secondary", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "BotCollar", Vector3.new(0.09, 0.34, 0.34), CFrame.new(0, -0.20, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Secondary", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "PrismChamber", Vector3.new(0.14, 0.31, 0.31), CFrame.new(0, 0, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Optic", pal, Enum.PartType.Cylinder)
	addPart(layers.joinery, "Nozzle", Vector3.new(0.11, 0.18, 0.18), CFrame.new(0, 0.31, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Metal", pal, Enum.PartType.Cylinder)
	addPart(layers.joinery, "LeverSide", Vector3.new(0.05, 0.32, 0.035), CFrame.new(0, 0.16, -0.64), "Gunmetal", pal)
	addPart(layers.micro, "BandTop", Vector3.new(0.035, 0.33, 0.33), CFrame.new(0, 0.08, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Accent", pal, Enum.PartType.Cylinder)
	addPart(layers.micro, "BandBot", Vector3.new(0.035, 0.33, 0.33), CFrame.new(0, -0.08, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Accent", pal, Enum.PartType.Cylinder)
	for i = 0, 5 do
		local ang = math.rad(i * 60)
		addPart(layers.micro, `Flute_{i}`, Vector3.new(0.035, 0.36, 0.035), CFrame.new(math.cos(ang) * 0.155, 0, -0.45 + math.sin(ang) * 0.155), "Gunmetal", pal)
	end
	return Vector3.new(0, 0, -0.78)
end

local function buildSolarPool(layers: LayerSet, pal: Palette): Vector3
	addPart(layers.primary, "BaseSink", Vector3.new(0.11, 0.36, 0.36), CFrame.new(0, -0.24, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Primary", pal, Enum.PartType.Cylinder)
	addPart(layers.primary, "TopCap", Vector3.new(0.10, 0.36, 0.36), CFrame.new(0, 0.24, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Secondary", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "ThermalCore", Vector3.new(0.42, 0.24, 0.24), CFrame.new(0, 0, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Accent", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "GlassShell", Vector3.new(0.38, 0.29, 0.29), CFrame.new(0, 0, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Optic", pal, Enum.PartType.Cylinder)
	addPart(layers.joinery, "IgniterTower", Vector3.new(0.12, 0.18, 0.18), CFrame.new(0, 0.34, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Primary", pal, Enum.PartType.Cylinder)
	addPart(layers.joinery, "MidCageRing", Vector3.new(0.05, 0.35, 0.35), CFrame.new(0, 0, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Gunmetal", pal, Enum.PartType.Cylinder)
	addPart(layers.micro, "IgniterCoil", Vector3.new(0.045, 0.14, 0.14), CFrame.new(0, 0.41, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Accent", pal, Enum.PartType.Cylinder)
	for i = 0, 3 do
		local ang = math.rad(i * 90 + 45)
		addPart(layers.joinery, `CageStrut_{i}`, Vector3.new(0.04, 0.48, 0.045), CFrame.new(math.cos(ang) * 0.17, 0, -0.45 + math.sin(ang) * 0.17) * CFrame.Angles(0, -ang, 0), "Metal", pal)
	end
	return Vector3.new(0, 0, -0.78)
end

local function buildGrappleHook(layers: LayerSet, pal: Palette): Vector3
	addPart(layers.primary, "Chassis", Vector3.new(0.21, 0.28, 0.88), CFrame.new(0, 0.11, -0.06), "Primary", pal)
	addPart(layers.primary, "UpperShroud", Vector3.new(0.18, 0.10, 0.82), CFrame.new(0, 0.28, -0.08), "Secondary", pal)

	addPart(layers.sub, "LaunchTube", Vector3.new(0.50, 0.17, 0.17), CFrame.new(0, 0.13, -0.66) * CFrame.Angles(0, math.rad(90), 0), "Gunmetal", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "AnimCylinder", Vector3.new(0.28, 0.25, 0.25), CFrame.new(0, -0.02, -0.04), "Metal", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "HookShaft", Vector3.new(0.36, 0.095, 0.095), CFrame.new(0, 0.13, -1.04) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(layers.sub, "Grip", Vector3.new(0.14, 0.46, 0.19), CFrame.new(0, -0.22, 0.26) * CFrame.Angles(math.rad(-18), 0, 0), "Grip", pal)

	addPart(layers.joinery, "WinchFlangeL", Vector3.new(0.04, 0.31, 0.31), CFrame.new(-0.14, -0.02, -0.04), "Primary", pal, Enum.PartType.Cylinder)
	addPart(layers.joinery, "WinchFlangeR", Vector3.new(0.04, 0.31, 0.31), CFrame.new(0.14, -0.02, -0.04), "Primary", pal, Enum.PartType.Cylinder)
	addPart(layers.joinery, "TriggerGuard", Vector3.new(0.07, 0.032, 0.24), CFrame.new(0, -0.17, 0.04), "Gunmetal", pal)

	addPart(layers.micro, "MuzzleRing", Vector3.new(0.06, 0.20, 0.20), CFrame.new(0, 0.13, -0.90) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	tagAnim(addPart(layers.micro, "WinchAxle", Vector3.new(0.36, 0.095, 0.095), CFrame.new(0, -0.02, -0.04), "Accent", pal, Enum.PartType.Cylinder), "AnimCylinder")
	addPart(layers.micro, "HookTip", Vector3.new(0.14, 0.12, 0.12), CFrame.new(0, 0.13, -1.26) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	addPart(layers.micro, "SideAccent", Vector3.new(0.225, 0.038, 0.58), CFrame.new(0, 0.19, -0.10), "Accent", pal)
	addPart(layers.micro, "RearStatus", Vector3.new(0.13, 0.09, 0.04), CFrame.new(0, 0.18, 0.40), "Accent", pal)
	-- 3 Radiating Grappling Claw Prongs
	for i = 0, 2 do
		local ang = math.rad(i * 120 + 30)
		local cx, cy = math.cos(ang) * 0.13, 0.13 + math.sin(ang) * 0.13
		addPart(layers.sub, `ClawArm_{i}`, Vector3.new(0.045, 0.055, 0.24), CFrame.new(cx, cy, -1.10) * CFrame.Angles(0, 0, ang), "Secondary", pal)
		local bx, by = math.cos(ang) * 0.20, 0.13 + math.sin(ang) * 0.20
		addPart(layers.micro, `ClawBarb_{i}`, Vector3.new(0.038, 0.045, 0.13), CFrame.new(bx, by, -0.98) * CFrame.Angles(0, 0, ang), "Accent", pal)
	end
	return Vector3.new(0, 0.13, -1.36)
end

local BUILDERS: { [string]: (LayerSet, Palette) -> Vector3 } = {
	akv_pulse = buildAkvPulse,
	burst_vx = buildBurstVx,
	breach_12 = buildBreach12,
	rail_x50 = buildRailX50,
	volt_19 = buildVolt19,
	uzi_flux = buildUziFlux,
	apex_revolver = buildApexRevolver,
	ion_beam = buildIonBeam,
	aero_katana = buildAeroKatana,
	vortex_scythe = buildVortexScythe,
	shade_dagger = buildShadeDagger,
	aegis_shield = buildAegisShield,
	pulse_orb = buildPulseOrb,
	prism_smoke = buildPrismSmoke,
	solar_pool = buildSolarPool,
	grapple_hook = buildGrappleHook,
}

local CORE_CHARM_POS: { [string]: Vector3 } = {
	akv_pulse = Vector3.new(0.12, 0.08, 0.16),
	burst_vx = Vector3.new(0.12, 0.08, 0.24),
	breach_12 = Vector3.new(0.14, 0.08, 0.16),
	rail_x50 = Vector3.new(0.13, 0.08, 0.18),
	volt_19 = Vector3.new(0.09, 0.10, 0.14),
	uzi_flux = Vector3.new(0.11, 0.12, 0.18),
	apex_revolver = Vector3.new(0.09, 0.10, 0.24),
	ion_beam = Vector3.new(0.10, 0.12, 0.16),
	aero_katana = Vector3.new(0.08, 0.0, 0.24),
	vortex_scythe = Vector3.new(0.09, 0.0, -0.35),
	shade_dagger = Vector3.new(0.06, 0.0, 0.24),
	aegis_shield = Vector3.new(0.55, 0.30, -0.58),
	pulse_orb = Vector3.new(0.22, 0.08, -0.45),
	prism_smoke = Vector3.new(0.16, 0.10, -0.45),
	solar_pool = Vector3.new(0.18, 0.10, -0.45),
	grapple_hook = Vector3.new(0.12, 0.12, 0.16),
}

local CORE_GRIPS: { [string]: { left: Vector3, right: Vector3 } } = {
	akv_pulse = { left = Vector3.new(0, 0.02, -1.04), right = Vector3.new(0, -0.26, 0.26) },
	burst_vx = { left = Vector3.new(0, -0.14, -0.82), right = Vector3.new(0, -0.26, -0.14) },
	breach_12 = { left = Vector3.new(0, -0.02, -1.06), right = Vector3.new(0, -0.25, 0.32) },
	rail_x50 = { left = Vector3.new(0, -0.04, -1.16), right = Vector3.new(0, -0.26, 0.40) },
	volt_19 = { left = Vector3.new(-0.07, -0.24, 0.14), right = Vector3.new(0.02, -0.22, 0.18) },
	uzi_flux = { left = Vector3.new(0, -0.06, -0.36), right = Vector3.new(0, -0.24, 0.02) },
	apex_revolver = { left = Vector3.new(-0.07, -0.22, 0.34), right = Vector3.new(0.02, -0.20, 0.38) },
	ion_beam = { left = Vector3.new(-0.07, -0.22, 0.18), right = Vector3.new(0.02, -0.22, 0.22) },
	aero_katana = { left = Vector3.new(0, -0.02, 0.72), right = Vector3.new(0, 0.0, 0.32) },
	vortex_scythe = { left = Vector3.new(0, 0.0, -0.86), right = Vector3.new(0, 0.0, 0.56) },
	shade_dagger = { left = Vector3.new(-0.34, -0.18, 0.22), right = Vector3.new(0, 0.0, 0.32) },
	aegis_shield = { left = Vector3.new(-0.20, 0.0, -0.38), right = Vector3.new(0.20, 0.0, -0.32) },
	pulse_orb = { left = Vector3.new(-0.28, -0.18, -0.26), right = Vector3.new(0.14, -0.08, -0.42) },
	prism_smoke = { left = Vector3.new(-0.28, -0.18, -0.26), right = Vector3.new(0.14, -0.08, -0.42) },
	solar_pool = { left = Vector3.new(-0.28, -0.18, -0.26), right = Vector3.new(0.14, -0.08, -0.42) },
	grapple_hook = { left = Vector3.new(-0.07, -0.20, 0.18), right = Vector3.new(0.02, -0.22, 0.26) },
}

local ANIM_CANONICAL_NAMES: { [string]: boolean } = {
	AnimMag = true,
	AnimBolt = true,
	AnimPump = true,
	AnimCylinder = true,
	AnimBarrelSpin = true,
	AnimString = true,
	AnimCharm = true,
}

local function makeAnchorPart(parent: Instance, name: string, pos: Vector3, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = CFrame.new(pos)
	p.Transparency = 1
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Anchored = true
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function defaultGripsForSlot(slot: string?): (Vector3, Vector3)
	if slot == "Primary" then
		return Vector3.new(0, -0.04, -0.82), Vector3.new(0, -0.22, 0.32)
	elseif slot == "Secondary" then
		return Vector3.new(-0.07, -0.22, 0.16), Vector3.new(0.02, -0.20, 0.24)
	elseif slot == "Melee" then
		return Vector3.new(-0.14, -0.06, -0.28), Vector3.new(0, 0.0, 0.52)
	else
		return Vector3.new(-0.26, -0.18, -0.26), Vector3.new(0.14, -0.08, -0.44)
	end
end

local function rebuildOffsetCache(model: Model): ()
	local root = model.PrimaryPart
	if root == nil then
		return
	end
	local pivots: { [string]: CFrame? } = {}
	local parts: { { part: BasePart, rel: CFrame } } = {}
	for _, desc in model:GetDescendants() do
		if desc:IsA("BasePart") and desc ~= root and desc:FindFirstAncestor("FirstPersonArms") == nil then
			local rel = root.CFrame:ToObjectSpace(desc.CFrame)
			desc:SetAttribute("LocalOffset", rel)
			if ANIM_CANONICAL_NAMES[desc.Name] then
				-- Pivot in weapon-aligned space at the sub-part's exact center so deltas (+Z back, -Y down, Z-roll spin) are uniform
				pivots[desc.Name] = CFrame.new(rel.Position)
			end
			table.insert(parts, { part = desc, rel = rel })
		end
	end

	local cached: { CachedPart } = {}
	for _, item in parts do
		local desc = item.part
		local rel = item.rel
		local animKey: string? = nil
		local directPivot = pivots[desc.Name]
		if directPivot ~= nil then
			animKey = desc.Name
		else
			local grp = desc:GetAttribute("AnimGroup")
			if type(grp) == "string" and pivots[grp] ~= nil then
				animKey = grp
			end
		end
		local pivotCf: CFrame? = if animKey ~= nil then pivots[animKey] else nil
		local relToPivot: CFrame? = if pivotCf ~= nil then pivotCf:Inverse() * rel else nil
		table.insert(cached, {
			part = desc,
			offset = rel,
			animKey = animKey,
			pivotOffset = pivotCf,
			relToPivot = relToPivot,
		})
	end
	OFFSET_CACHE[model] = cached
end

local function weldPartToHandle(handle: BasePart, part: BasePart): ()
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	local w = Instance.new("WeldConstraint")
	w.Part0 = handle
	w.Part1 = part
	w.Parent = handle
end

-- ============================================================================
-- PUBLIC API (ALL 55 WEAPONS + 24 SKINS + 30 WRAPS + 12 3D CHARMS + FP ARMS + 3P WORLD)
-- ============================================================================

function WeaponModels.ApplyCosmetics(model: Model, weaponId: string, skinId: string?, wrapId: string?, charmId: string?): ()
	local pal = buildPalette(weaponId, skinId, wrapId)
	for _, desc in model:GetDescendants() do
		if desc:IsA("BasePart") then
			local role = desc:GetAttribute("ColorRole")
			if type(role) == "string" then
				applyRoleToPart(desc, role :: ColorRole, pal)
			end
		end
	end

	-- Live 3D Charm swap onto CharmAnchor (safe for both 1st-person viewmodels & welded 3rd-person world models!)
	if charmId ~= nil then
		local charmFolder = model:FindFirstChild("CharmAssembly")
		local anchor = model:FindFirstChild("CharmAnchor")
		if charmFolder ~= nil and charmFolder:IsA("Folder") and anchor ~= nil and anchor:IsA("BasePart") then
			charmFolder:ClearAllChildren()
			WeaponModelSpecs.BuildCharm(charmFolder, anchor.CFrame, charmId)
			if model:GetAttribute("IsWorldModel") == true then
				local handle = model.PrimaryPart
				if handle ~= nil then
					for _, desc in charmFolder:GetDescendants() do
						if desc:IsA("BasePart") then
							weldPartToHandle(handle, desc)
						end
					end
				end
			else
				rebuildOffsetCache(model)
			end
		end
	end
end

function WeaponModels.Build(weaponId: string, skinId: string?, wrapId: string?, charmId: string?): Model
	local def = WeaponConfig.Get(weaponId)
	local pal = buildPalette(weaponId, skinId, wrapId)

	local model = Instance.new("Model")
	model.Name = `VM_{weaponId}`
	model:SetAttribute("WeaponId", weaponId)

	local root = makeAnchorPart(model, "Root", Vector3.zero, Vector3.new(0.12, 0.12, 0.12))
	model.PrimaryPart = root

	local layers: LayerSet = {
		primary = Instance.new("Folder"),
		sub = Instance.new("Folder"),
		joinery = Instance.new("Folder"),
		micro = Instance.new("Folder"),
	}
	layers.primary.Name = "PrimaryFrame"
	layers.sub.Name = "StructuralSubAssemblies"
	layers.joinery.Name = "MechanicalJoinery"
	layers.micro.Name = "SurfaceMicroDetails"
	layers.primary.Parent = model
	layers.sub.Parent = model
	layers.joinery.Parent = model
	layers.micro.Parent = model

	local muzzlePos = Vector3.new(0, 0.10, -2.0)
	local charmPos = CORE_CHARM_POS[weaponId] or Vector3.new(0.12, 0.08, 0.16)
	local defaultLeft, defaultRight = defaultGripsForSlot(if def ~= nil then def.slot else nil)
	local coreGrip = CORE_GRIPS[weaponId]
	local leftGripPos = if coreGrip ~= nil then coreGrip.left else defaultLeft
	local rightGripPos = if coreGrip ~= nil then coreGrip.right else defaultRight

	if def ~= nil and def.meshAssetId ~= "" then
		local mp = Instance.new("MeshPart")
		mp.Name = "BlenderMesh"
		mp.MeshId = def.meshAssetId
		mp.Size = Vector3.new(0.45, 0.65, 2.20)
		mp.CFrame = CFrame.new(0, 0, -0.50)
		mp.CanCollide = false
		mp.CanQuery = false
		mp.CanTouch = false
		mp.Massless = true
		mp.Anchored = true
		mp:SetAttribute("ColorRole", "Primary")
		applyRoleToPart(mp, "Primary", pal)
		mp.Parent = layers.primary
	else
		local expBuilder = WeaponModelSpecs.ExpansionBuilders[weaponId]
		if expBuilder ~= nil then
			local spec = expBuilder(layers, pal, addPart)
			muzzlePos = spec.muzzlePos
			charmPos = spec.charmPos
			if spec.leftGrip ~= nil then
				leftGripPos = spec.leftGrip
			end
			if spec.rightGrip ~= nil then
				rightGripPos = spec.rightGrip
			end
		else
			local builder: (LayerSet, Palette) -> Vector3 = BUILDERS[weaponId] or buildAkvPulse
			muzzlePos = builder(layers, pal)
		end
	end

	-- Direct-child Muzzle + Attachment for tracers, muzzle flash Light & VFX
	local muzzle = makeAnchorPart(model, "Muzzle", muzzlePos, Vector3.new(0.08, 0.08, 0.08))
	muzzle.Color = pal.accent
	muzzle.Material = Enum.Material.Neon
	local muzzleAtt = Instance.new("Attachment")
	muzzleAtt.Name = "MuzzleAttachment"
	muzzleAtt.Parent = muzzle

	-- Direct-child LeftGrip & RightGrip anchors for First-Person Arms Rig & 3rd-Person World Hand Mounting
	makeAnchorPart(model, "LeftGrip", leftGripPos, Vector3.new(0.06, 0.06, 0.06))
	makeAnchorPart(model, "RightGrip", rightGripPos, Vector3.new(0.06, 0.06, 0.06))

	-- Direct-child SightAnchor (True Sight-Line ADS Alignment) & EjectPort (3D Shell Casing Ejection)
	local sightSpec = WeaponModelSpecs.SightAndEject[weaponId]
	local sightPos = if sightSpec ~= nil then sightSpec.sightPos else Vector3.new(0, 0.28, -0.10)
	local sightCf = CFrame.new(sightPos)
	makeAnchorPart(model, "SightAnchor", sightPos, Vector3.new(0.04, 0.04, 0.04))
	model:SetAttribute("SightAnchor", sightCf)

	if sightSpec ~= nil and sightSpec.ejectPos ~= nil then
		local ejectCf = CFrame.new(sightSpec.ejectPos) * CFrame.Angles(math.rad(16), math.rad(-14), 0)
		local ejectPort = makeAnchorPart(model, "EjectPort", sightSpec.ejectPos, Vector3.new(0.05, 0.05, 0.05))
		ejectPort.CFrame = ejectCf
		model:SetAttribute("EjectPortOffset", ejectCf)
	end

	-- Direct-child CharmAnchor + CharmPivot / CharmBaseOffset + CharmAssembly folder mounting physical 3D Charms!
	local charmAnchor = makeAnchorPart(model, "CharmAnchor", charmPos, Vector3.new(0.05, 0.05, 0.05))
	local charmBaseCf = CFrame.new(charmPos)
	local charmPivotCf = CFrame.new(charmPos + Vector3.new(0.025, -0.012, 0))
	charmAnchor:SetAttribute("CharmBaseOffset", charmBaseCf)
	charmAnchor:SetAttribute("CharmPivot", charmPivotCf)
	model:SetAttribute("CharmBaseOffset", charmBaseCf)
	model:SetAttribute("CharmPivot", charmPivotCf)

	local charmAtt = Instance.new("Attachment")
	charmAtt.Name = "CharmAttachment"
	charmAtt.Parent = charmAnchor

	local charmFolder = Instance.new("Folder")
	charmFolder.Name = "CharmAssembly"
	charmFolder.Parent = model
	WeaponModelSpecs.BuildCharm(charmFolder, charmAnchor.CFrame, charmId)

	rebuildOffsetCache(model)
	return model
end

function WeaponModels.AttachFirstPersonArms(model: Model, accentColor: Color3?): Folder
	local root = model.PrimaryPart
	local leftGrip = model:FindFirstChild("LeftGrip")
	local rightGrip = model:FindFirstChild("RightGrip")
	local leftLocal = Vector3.new(-0.08, -0.10, -0.60)
	local rightLocal = Vector3.new(0.0, -0.22, 0.26)
	if root ~= nil then
		if leftGrip ~= nil and leftGrip:IsA("BasePart") then
			local attr = leftGrip:GetAttribute("LocalOffset")
			leftLocal = if typeof(attr) == "CFrame" then attr.Position else root.CFrame:PointToObjectSpace(leftGrip.Position)
		end
		if rightGrip ~= nil and rightGrip:IsA("BasePart") then
			local attr = rightGrip:GetAttribute("LocalOffset")
			rightLocal = if typeof(attr) == "CFrame" then attr.Position else root.CFrame:PointToObjectSpace(rightGrip.Position)
		end
	end

	local resolvedAccent = accentColor
	if resolvedAccent == nil then
		local muzzle = model:FindFirstChild("Muzzle")
		if muzzle ~= nil and muzzle:IsA("BasePart") then
			resolvedAccent = muzzle.Color
		end
	end

	local arms = WeaponModelSpecs.BuildFirstPersonArms(model, leftLocal, rightLocal, resolvedAccent)
	rebuildOffsetCache(model)
	return arms
end

function WeaponModels.UpdateFirstPersonArms(
	model: Model,
	leftGripDelta: CFrame?,
	rightGripDelta: CFrame?,
	pitchRad: number?
): ()
	local arms = model:FindFirstChild("FirstPersonArms")
	local root = model.PrimaryPart
	if arms == nil or not arms:IsA("Folder") or root == nil then
		return
	end
	local leftGrip = model:FindFirstChild("LeftGrip")
	local rightGrip = model:FindFirstChild("RightGrip")
	local leftBase = if leftGrip ~= nil and leftGrip:IsA("BasePart") and typeof(leftGrip:GetAttribute("LocalOffset")) == "CFrame"
		then (leftGrip:GetAttribute("LocalOffset") :: CFrame)
		else CFrame.new(-0.08, -0.10, -0.60)
	local rightBase = if rightGrip ~= nil and rightGrip:IsA("BasePart") and typeof(rightGrip:GetAttribute("LocalOffset")) == "CFrame"
		then (rightGrip:GetAttribute("LocalOffset") :: CFrame)
		else CFrame.new(0, -0.22, 0.26)

	local leftPos = if leftGripDelta ~= nil then (leftBase * leftGripDelta).Position else leftBase.Position
	local rightPos = if rightGripDelta ~= nil then (rightBase * rightGripDelta).Position else rightBase.Position
	WeaponModelSpecs.PoseFirstPersonArms(arms, root.CFrame, leftPos, rightPos, pitchRad)
end

function WeaponModels.BuildWorldModel(weaponId: string, skinId: string?, wrapId: string?, charmId: string?): Model
	local model = WeaponModels.Build(weaponId, skinId, wrapId, charmId)
	model.Name = `WM_{weaponId}`
	model:SetAttribute("IsWorldModel", true)

	local rightGrip = model:FindFirstChild("RightGrip")
	local pivotPos = if rightGrip ~= nil and rightGrip:IsA("BasePart") then rightGrip.Position else Vector3.new(0, -0.20, 0.25)
	local worldScale = if weaponId == "aegis_shield" then 1.0 else 0.90

	local oldRoot = model.PrimaryPart
	if oldRoot ~= nil then
		oldRoot:Destroy()
	end

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.18, 0.18, 0.18)
	handle.CFrame = CFrame.new()
	handle.Transparency = 1
	handle.CanCollide = false
	handle.CanQuery = false
	handle.CanTouch = false
	handle.Massless = true
	handle.Anchored = false
	handle.CastShadow = false
	handle.Parent = model
	model.PrimaryPart = handle

	local gripAtt = Instance.new("Attachment")
	gripAtt.Name = "RightGripAttachment"
	gripAtt.Parent = handle

	-- Scale and shift all parts cleanly around Handle (RightGrip = origin) then rigidly weld for 3rd-person replication
	for _, desc in model:GetDescendants() do
		if desc:IsA("BasePart") and desc ~= handle then
			local relPos = (desc.CFrame.Position - pivotPos) * worldScale
			desc.Size = desc.Size * worldScale
			desc.CFrame = CFrame.new(relPos) * desc.CFrame.Rotation
			desc.CastShadow = desc.Transparency < 0.95
			weldPartToHandle(handle, desc)
		end
	end

	if weaponId == "aegis_shield" then
		model:SetAttribute("BackStowOffset", CFrame.new(0, 0.05, 0.72) * CFrame.Angles(0, math.rad(180), 0))
	else
		model:SetAttribute("BackStowOffset", CFrame.new(0.15, 0.20, 0.68) * CFrame.Angles(math.rad(18), math.rad(90), math.rad(35)))
	end

	OFFSET_CACHE[model] = nil
	return model
end

function WeaponModels.GetAnimParts(model: Model): { [string]: BasePart }
	local out: { [string]: BasePart } = {}
	for _, desc in model:GetDescendants() do
		if desc:IsA("BasePart") then
			if
				ANIM_CANONICAL_NAMES[desc.Name]
				or desc.Name == "Muzzle"
				or desc.Name == "CharmAnchor"
				or desc.Name == "LeftGrip"
				or desc.Name == "RightGrip"
				or desc.Name == "SightAnchor"
				or desc.Name == "EjectPort"
			then
				out[desc.Name] = desc
			end
		end
	end
	return out
end

function WeaponModels.SetCFrame(model: Model, targetCf: CFrame, animOffsets: { [string]: CFrame }?): ()
	local root = model.PrimaryPart
	if root == nil then
		return
	end
	root.CFrame = targetCf

	local cached = OFFSET_CACHE[model]
	if cached ~= nil then
		if animOffsets ~= nil then
			for _, entry in cached do
				local key = entry.animKey
				local delta = if key ~= nil then animOffsets[key] else nil
				if delta ~= nil and entry.pivotOffset ~= nil and entry.relToPivot ~= nil then
					entry.part.CFrame = targetCf * entry.pivotOffset * delta * entry.relToPivot
				else
					entry.part.CFrame = targetCf * entry.offset
				end
			end
		else
			for _, entry in cached do
				entry.part.CFrame = targetCf * entry.offset
			end
		end
		return
	end

	for _, desc in model:GetDescendants() do
		if desc:IsA("BasePart") and desc ~= root and desc:FindFirstAncestor("FirstPersonArms") == nil then
			local offset = desc:GetAttribute("LocalOffset")
			if typeof(offset) == "CFrame" then
				desc.CFrame = targetCf * offset
			end
		end
	end
end

function WeaponModels.GetMuzzleWorldPosition(model: Model): Vector3?
	local muzzle = model:FindFirstChild("Muzzle")
	if muzzle ~= nil and muzzle:IsA("BasePart") then
		return muzzle.Position
	end
	return nil
end

function WeaponModels.GetSightAnchorOffset(model: Model): CFrame
	local sight = model:FindFirstChild("SightAnchor")
	if sight ~= nil and sight:IsA("BasePart") then
		local off = sight:GetAttribute("LocalOffset")
		if typeof(off) == "CFrame" then
			return off
		end
	end
	local attr = model:GetAttribute("SightAnchor")
	if typeof(attr) == "CFrame" then
		return attr
	end
	return CFrame.new(0, 0.28, -0.10)
end

function WeaponModels.GetEjectPortWorldCFrame(model: Model): CFrame?
	local eject = model:FindFirstChild("EjectPort")
	if eject ~= nil and eject:IsA("BasePart") then
		return eject.CFrame
	end
	return nil
end

return table.freeze(WeaponModels)
