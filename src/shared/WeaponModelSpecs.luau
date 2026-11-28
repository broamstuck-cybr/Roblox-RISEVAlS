--!strict

local SkinsWrapsConfig = require(script.Parent.SkinsWrapsConfig)

export type ColorRole = "Primary" | "Secondary" | "Accent" | "Metal" | "Gunmetal" | "Grip" | "Optic" | "Brass"

export type LayerSet = {
	primary: Folder,
	sub: Folder,
	joinery: Folder,
	micro: Folder,
}

export type Palette = {
	primary: Color3,
	primaryMat: Enum.Material,
	secondary: Color3,
	secondaryMat: Enum.Material,
	accent: Color3,
	metal: Color3,
	gunmetal: Color3,
	grip: Color3,
	optic: Color3,
	brass: Color3,
}

export type AddPartFn = (
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	role: ColorRole,
	pal: Palette,
	shape: Enum.PartType?
) -> Part

export type WeaponSpecResult = {
	muzzlePos: Vector3,
	charmPos: Vector3,
	leftGrip: Vector3?,
	rightGrip: Vector3?,
}

export type ExpansionBuilderFn = (layers: LayerSet, pal: Palette, addPart: AddPartFn) -> WeaponSpecResult

local WeaponModelSpecs = {}

local function tagAnim(p: Part, group: string): Part
	p:SetAttribute("AnimGroup", group)
	return p
end

-- ============================================================================
-- 12 NEW PRIMARY WEAPONS (4-LAYER HOLO-SPORT BLUEPRINTS)
-- ============================================================================

local function buildArcBow(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "RiserCore", Vector3.new(0.11, 0.96, 0.16), CFrame.new(0, 0, -0.35), "Primary", pal)
	addPart(L.primary, "RiserArmor", Vector3.new(0.13, 0.68, 0.12), CFrame.new(0, 0.04, -0.40), "Secondary", pal)
	addPart(L.sub, "GripWrap", Vector3.new(0.13, 0.36, 0.16), CFrame.new(0, -0.16, -0.28) * CFrame.Angles(math.rad(-12), 0, 0), "Grip", pal)
	-- Swept Upper & Lower Carbon Recurve Limbs
	addPart(L.sub, "UpperLimb1", Vector3.new(0.08, 0.62, 0.14), CFrame.new(0, 0.76, -0.30) * CFrame.Angles(math.rad(16), 0, 0), "Primary", pal)
	addPart(L.sub, "UpperLimb2", Vector3.new(0.07, 0.56, 0.12), CFrame.new(0, 1.24, -0.06) * CFrame.Angles(math.rad(42), 0, 0), "Primary", pal)
	addPart(L.sub, "LowerLimb1", Vector3.new(0.08, 0.62, 0.14), CFrame.new(0, -0.76, -0.30) * CFrame.Angles(math.rad(-16), 0, 0), "Primary", pal)
	addPart(L.sub, "LowerLimb2", Vector3.new(0.07, 0.56, 0.12), CFrame.new(0, -1.24, -0.06) * CFrame.Angles(math.rad(-42), 0, 0), "Primary", pal)
	-- Twin Cam Pulleys & Photonic Arrow
	addPart(L.joinery, "UpperCam", Vector3.new(0.06, 0.24, 0.24), CFrame.new(0, 1.48, 0.18), "Metal", pal, Enum.PartType.Cylinder)
	addPart(L.joinery, "LowerCam", Vector3.new(0.06, 0.24, 0.24), CFrame.new(0, -1.48, 0.18), "Metal", pal, Enum.PartType.Cylinder)
	addPart(L.joinery, "Stabilizer", Vector3.new(0.58, 0.07, 0.07), CFrame.new(0, -0.26, -0.68) * CFrame.Angles(0, math.rad(90), 0), "Gunmetal", pal, Enum.PartType.Cylinder)
	tagAnim(addPart(L.sub, "ArrowShaft", Vector3.new(1.85, 0.042, 0.042), CFrame.new(0, 0.12, -0.62) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder), "AnimString")
	addPart(L.micro, "AnimString", Vector3.new(2.92, 0.03, 0.03), CFrame.new(0, 0, 0.24) * CFrame.Angles(0, 0, math.rad(90)), "Accent", pal, Enum.PartType.Cylinder)
	tagAnim(addPart(L.micro, "Broadhead", Vector3.new(0.08, 0.08, 0.24), CFrame.new(0, 0.12, -1.62), "Accent", pal), "AnimString")
	addPart(L.micro, "SightPin", Vector3.new(0.08, 0.14, 0.08), CFrame.new(0.11, 0.20, -0.48), "Accent", pal)
	return { muzzlePos = Vector3.new(0, 0.12, -1.75), charmPos = Vector3.new(0.10, -0.10, -0.32), leftGrip = Vector3.new(0, -0.16, -0.28), rightGrip = Vector3.new(0, 0.08, 0.26) }
end

local function buildBoltXbow(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "TrackChassis", Vector3.new(0.18, 0.22, 1.75), CFrame.new(0, 0.06, -0.42), "Primary", pal)
	addPart(L.primary, "FlightRail", Vector3.new(0.15, 0.07, 1.62), CFrame.new(0, 0.20, -0.48), "Secondary", pal)
	addPart(L.sub, "Stock", Vector3.new(0.15, 0.28, 0.85), CFrame.new(0, 0.0, 0.82), "Primary", pal)
	addPart(L.sub, "Grip", Vector3.new(0.14, 0.44, 0.18), CFrame.new(0, -0.24, 0.28) * CFrame.Angles(math.rad(-18), 0, 0), "Grip", pal)
	-- Horizontal Swept Prod Limbs
	addPart(L.sub, "ProdL", Vector3.new(0.92, 0.09, 0.11), CFrame.new(-0.54, 0.12, -1.16) * CFrame.Angles(0, math.rad(-26), 0), "Secondary", pal)
	addPart(L.sub, "ProdR", Vector3.new(0.92, 0.09, 0.11), CFrame.new(0.54, 0.12, -1.16) * CFrame.Angles(0, math.rad(26), 0), "Secondary", pal)
	addPart(L.sub, "AnimString", Vector3.new(1.48, 0.048, 0.048), CFrame.new(0, 0.24, -0.92) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "CompactScope", Vector3.new(0.46, 0.13, 0.13), CFrame.new(0, 0.44, 0.02) * CFrame.Angles(0, math.rad(90), 0), "Primary", pal, Enum.PartType.Cylinder)
	addPart(L.joinery, "LimbMount", Vector3.new(0.32, 0.22, 0.22), CFrame.new(0, 0.10, -1.32), "Gunmetal", pal)
	addPart(L.joinery, "CamL", Vector3.new(0.07, 0.18, 0.18), CFrame.new(-0.96, 0.12, -0.95) * CFrame.Angles(0, 0, math.rad(90)), "Metal", pal, Enum.PartType.Cylinder)
	addPart(L.joinery, "CamR", Vector3.new(0.07, 0.18, 0.18), CFrame.new(0.96, 0.12, -0.95) * CFrame.Angles(0, 0, math.rad(90)), "Metal", pal, Enum.PartType.Cylinder)
	tagAnim(addPart(L.micro, "StringL", Vector3.new(0.03, 0.03, 1.05), CFrame.new(-0.48, 0.18, -0.58) * CFrame.Angles(0, math.rad(62), 0), "Accent", pal), "AnimString")
	tagAnim(addPart(L.micro, "StringR", Vector3.new(0.03, 0.03, 1.05), CFrame.new(0.48, 0.18, -0.58) * CFrame.Angles(0, math.rad(-62), 0), "Accent", pal), "AnimString")
	tagAnim(addPart(L.micro, "BoltTip", Vector3.new(0.09, 0.09, 0.20), CFrame.new(0, 0.24, -1.72), "Accent", pal), "AnimString")
	addPart(L.micro, "ScopeLens", Vector3.new(0.03, 0.11, 0.11), CFrame.new(0, 0.44, -0.22) * CFrame.Angles(0, math.rad(90), 0), "Optic", pal, Enum.PartType.Cylinder)
	return { muzzlePos = Vector3.new(0, 0.24, -1.84), charmPos = Vector3.new(0.11, 0.08, -0.15), leftGrip = Vector3.new(0, -0.04, -0.82), rightGrip = Vector3.new(0, -0.24, 0.28) }
end

local function buildHybridEdge(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "Receiver", Vector3.new(0.20, 0.28, 1.18), CFrame.new(0, 0.12, -0.10), "Primary", pal)
	addPart(L.primary, "TopShroud", Vector3.new(0.18, 0.11, 1.54), CFrame.new(0, 0.30, -0.36), "Secondary", pal)
	addPart(L.sub, "Barrel", Vector3.new(1.18, 0.10, 0.10), CFrame.new(0, 0.18, -1.32) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "BayonetSpine", Vector3.new(0.055, 0.13, 2.08), CFrame.new(0, -0.04, -1.52), "Primary", pal)
	addPart(L.sub, "Grip", Vector3.new(0.14, 0.45, 0.18), CFrame.new(0, -0.20, 0.32) * CFrame.Angles(math.rad(-18), 0, 0), "Grip", pal)
	addPart(L.sub, "Stock", Vector3.new(0.15, 0.30, 0.84), CFrame.new(0, 0.04, 0.90), "Primary", pal)
	addPart(L.sub, "AnimMag", Vector3.new(0.12, 0.38, 0.22), CFrame.new(0, -0.20, -0.20), "Gunmetal", pal)
	addPart(L.joinery, "AnimBolt", Vector3.new(0.11, 0.04, 0.05), CFrame.new(0.13, 0.18, -0.24), "Metal", pal)
	addPart(L.joinery, "BayonetClamp", Vector3.new(0.13, 0.30, 0.12), CFrame.new(0, 0.06, -1.46), "Metal", pal)
	addPart(L.joinery, "KnuckleGuard", Vector3.new(0.08, 0.04, 0.42), CFrame.new(0, -0.36, 0.06) * CFrame.Angles(math.rad(14), 0, 0), "Secondary", pal)
	addPart(L.micro, "BayonetEdge", Vector3.new(0.032, 0.065, 2.16), CFrame.new(0, -0.13, -1.56), "Accent", pal)
	addPart(L.micro, "SideGlow", Vector3.new(0.22, 0.04, 0.98), CFrame.new(0, 0.18, -0.18), "Accent", pal)
	addPart(L.micro, "HoloSight", Vector3.new(0.14, 0.14, 0.26), CFrame.new(0, 0.44, -0.06), "Primary", pal)
	addPart(L.micro, "HoloLens", Vector3.new(0.10, 0.10, 0.03), CFrame.new(0, 0.44, -0.18), "Optic", pal)
	return { muzzlePos = Vector3.new(0, 0.18, -2.02), charmPos = Vector3.new(0.12, 0.10, 0.12), leftGrip = Vector3.new(0, 0.04, -0.78), rightGrip = Vector3.new(0, -0.20, 0.32) }
end

local function buildNovaRpg(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "LaunchTube", Vector3.new(2.85, 0.28, 0.28), CFrame.new(0, 0.12, -0.12) * CFrame.Angles(0, math.rad(90), 0), "Primary", pal, Enum.PartType.Cylinder)
	addPart(L.primary, "HeatShield", Vector3.new(1.16, 0.34, 0.34), CFrame.new(0, 0.12, -0.05) * CFrame.Angles(0, math.rad(90), 0), "Secondary", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "RearExhaust", Vector3.new(0.55, 0.42, 0.42), CFrame.new(0, 0.12, 1.56) * CFrame.Angles(0, math.rad(90), 0), "Gunmetal", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "AnimMag", Vector3.new(0.54, 0.44, 0.44), CFrame.new(0, 0.12, -1.86) * CFrame.Angles(0, math.rad(90), 0), "Secondary", pal, Enum.PartType.Cylinder)
	tagAnim(addPart(L.sub, "WarheadNose", Vector3.new(0.32, 0.26, 0.26), CFrame.new(0, 0.12, -2.26) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder), "AnimMag")
	addPart(L.sub, "GripF", Vector3.new(0.13, 0.42, 0.17), CFrame.new(0, -0.20, -0.44) * CFrame.Angles(math.rad(-14), 0, 0), "Grip", pal)
	addPart(L.sub, "GripR", Vector3.new(0.13, 0.42, 0.17), CFrame.new(0, -0.20, 0.32) * CFrame.Angles(math.rad(-18), 0, 0), "Grip", pal)
	addPart(L.joinery, "SideOptic", Vector3.new(0.42, 0.14, 0.14), CFrame.new(-0.26, 0.24, -0.32) * CFrame.Angles(0, math.rad(90), 0), "Primary", pal, Enum.PartType.Cylinder)
	addPart(L.joinery, "CarryBar", Vector3.new(0.09, 0.06, 0.84), CFrame.new(0, 0.40, -0.10), "Gunmetal", pal)
	tagAnim(addPart(L.micro, "WarheadBand", Vector3.new(0.12, 0.48, 0.48), CFrame.new(0, 0.12, -1.86) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder), "AnimMag")
	addPart(L.micro, "TubeRing1", Vector3.new(0.06, 0.36, 0.36), CFrame.new(0, 0.12, -0.48) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	addPart(L.micro, "TubeRing2", Vector3.new(0.06, 0.36, 0.36), CFrame.new(0, 0.12, 0.38) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	return { muzzlePos = Vector3.new(0, 0.12, -2.46), charmPos = Vector3.new(0.19, 0.10, -0.12), leftGrip = Vector3.new(0, -0.22, -0.44), rightGrip = Vector3.new(0, -0.22, 0.32) }
end

local function buildLynxSmg(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "UpperRec", Vector3.new(0.18, 0.24, 1.18), CFrame.new(0, 0.14, -0.14), "Primary", pal)
	addPart(L.primary, "TopCap", Vector3.new(0.15, 0.09, 1.12), CFrame.new(0, 0.29, -0.14), "Secondary", pal)
	addPart(L.sub, "Suppressor", Vector3.new(0.46, 0.14, 0.14), CFrame.new(0, 0.14, -0.98) * CFrame.Angles(0, math.rad(90), 0), "Primary", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "Grip", Vector3.new(0.14, 0.44, 0.18), CFrame.new(0, -0.20, 0.26) * CFrame.Angles(math.rad(-18), 0, 0), "Grip", pal)
	addPart(L.sub, "AnimMag", Vector3.new(0.11, 0.62, 0.16), CFrame.new(0, -0.34, -0.26) * CFrame.Angles(math.rad(16), 0, 0), "Primary", pal)
	addPart(L.sub, "VertForegrip", Vector3.new(0.11, 0.34, 0.12), CFrame.new(0, -0.22, -0.60), "Grip", pal)
	addPart(L.joinery, "AnimBolt", Vector3.new(0.10, 0.04, 0.05), CFrame.new(-0.12, 0.20, -0.42), "Metal", pal)
	addPart(L.joinery, "WireTop", Vector3.new(0.70, 0.042, 0.042), CFrame.new(0, 0.19, 0.78) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(L.joinery, "WireBot", Vector3.new(0.70, 0.042, 0.042), CFrame.new(0, 0.05, 0.78) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(L.joinery, "WirePad", Vector3.new(0.14, 0.34, 0.09), CFrame.new(0, 0.11, 1.14), "Grip", pal)
	addPart(L.micro, "GlowBand", Vector3.new(0.20, 0.038, 0.84), CFrame.new(0, 0.17, -0.14), "Accent", pal)
	addPart(L.micro, "MuzzleRing", Vector3.new(0.05, 0.155, 0.155), CFrame.new(0, 0.14, -1.21) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	tagAnim(addPart(L.micro, "MagFloor", Vector3.new(0.12, 0.065, 0.18), CFrame.new(0, -0.64, -0.35) * CFrame.Angles(math.rad(16), 0, 0), "Accent", pal), "AnimMag")
	addPart(L.micro, "MicroDot", Vector3.new(0.12, 0.12, 0.20), CFrame.new(0, 0.40, -0.10), "Primary", pal)
	addPart(L.micro, "MicroLens", Vector3.new(0.09, 0.08, 0.025), CFrame.new(0, 0.40, -0.19), "Optic", pal)
	return { muzzlePos = Vector3.new(0, 0.14, -1.28), charmPos = Vector3.new(0.11, 0.12, 0.08), leftGrip = Vector3.new(0, -0.22, -0.60), rightGrip = Vector3.new(0, -0.20, 0.26) }
end

local function buildPrismRifle(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "RearRec", Vector3.new(0.20, 0.31, 0.98), CFrame.new(0, 0.08, 0.24), "Primary", pal)
	addPart(L.primary, "UpperArch", Vector3.new(0.16, 0.09, 2.02), CFrame.new(0, 0.29, -0.52), "Secondary", pal)
	addPart(L.primary, "LowerSpine", Vector3.new(0.16, 0.10, 1.94), CFrame.new(0, -0.06, -0.54), "Primary", pal)
	for i, cz in { -0.40, -0.82, -1.24 } do
		local role: ColorRole = if i == 2 then "Optic" else "Accent"
		local name = if i == 2 then "AnimMag" else `PrismCore_{i}`
		addPart(L.sub, name, Vector3.new(0.28, 0.16, 0.16), CFrame.new(0, 0.12, cz) * CFrame.Angles(0, math.rad(90), 0), role, pal, Enum.PartType.Cylinder)
	end
	addPart(L.sub, "FocusBarrel", Vector3.new(0.62, 0.13, 0.13), CFrame.new(0, 0.12, -1.78) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "Grip", Vector3.new(0.14, 0.46, 0.18), CFrame.new(0, -0.24, 0.40) * CFrame.Angles(math.rad(-18), 0, 0), "Grip", pal)
	addPart(L.sub, "Stock", Vector3.new(0.14, 0.34, 0.88), CFrame.new(0, 0.04, 1.12), "Secondary", pal)
	addPart(L.joinery, "Strut1", Vector3.new(0.19, 0.36, 0.09), CFrame.new(0, 0.12, -0.60), "Metal", pal)
	addPart(L.joinery, "Strut2", Vector3.new(0.19, 0.36, 0.09), CFrame.new(0, 0.12, -1.04), "Metal", pal)
	addPart(L.micro, "PrismMuzzle", Vector3.new(0.08, 0.21, 0.21), CFrame.new(0, 0.12, -2.10) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	addPart(L.micro, "Optic", Vector3.new(0.14, 0.14, 0.34), CFrame.new(0, 0.43, 0.08), "Primary", pal)
	addPart(L.micro, "OpticLens", Vector3.new(0.10, 0.10, 0.03), CFrame.new(0, 0.43, -0.09), "Optic", pal)
	return { muzzlePos = Vector3.new(0, 0.12, -2.18), charmPos = Vector3.new(0.12, 0.08, 0.22), leftGrip = Vector3.new(0, -0.08, -0.82), rightGrip = Vector3.new(0, -0.24, 0.40) }
end

local function buildSolarStream(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "Chassis", Vector3.new(0.26, 0.32, 1.48), CFrame.new(0, 0.15, 0.02), "Primary", pal)
	addPart(L.primary, "UpperCowl", Vector3.new(0.22, 0.12, 1.32), CFrame.new(0, 0.34, 0.0), "Secondary", pal)
	addPart(L.sub, "AnimMag", Vector3.new(1.00, 0.29, 0.29), CFrame.new(0, -0.15, -0.32) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "HeatBarrel", Vector3.new(1.22, 0.18, 0.18), CFrame.new(0, 0.16, -1.24) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "NozzleCone", Vector3.new(0.34, 0.28, 0.28), CFrame.new(0, 0.16, -1.94) * CFrame.Angles(0, math.rad(90), 0), "Primary", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "RearGrip", Vector3.new(0.14, 0.45, 0.19), CFrame.new(0, -0.20, 0.56) * CFrame.Angles(math.rad(-18), 0, 0), "Grip", pal)
	addPart(L.joinery, "TopLoop", Vector3.new(0.10, 0.06, 0.78), CFrame.new(0, 0.54, -0.16), "Gunmetal", pal)
	addPart(L.joinery, "TankClamp1", Vector3.new(0.06, 0.33, 0.33), CFrame.new(0, -0.15, -0.06) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(L.joinery, "TankClamp2", Vector3.new(0.06, 0.33, 0.33), CFrame.new(0, -0.15, -0.58) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(L.micro, "NozzleGlow", Vector3.new(0.06, 0.30, 0.30), CFrame.new(0, 0.16, -2.12) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	addPart(L.micro, "PilotOrb", Vector3.new(0.10, 0.10, 0.10), CFrame.new(0, 0.02, -2.18), "Accent", pal, Enum.PartType.Ball)
	return { muzzlePos = Vector3.new(0, 0.16, -2.24), charmPos = Vector3.new(0.15, 0.16, 0.18), leftGrip = Vector3.new(0, -0.14, -0.58), rightGrip = Vector3.new(0, -0.20, 0.56) }
end

local function buildArcLauncher(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "AnimCylinder", Vector3.new(0.52, 0.50, 0.50), CFrame.new(0, 0.04, -0.12) * CFrame.Angles(0, math.rad(90), 0), "Primary", pal, Enum.PartType.Cylinder)
	addPart(L.primary, "FrontBulkhead", Vector3.new(0.26, 0.42, 0.16), CFrame.new(0, 0.08, -0.44), "Secondary", pal)
	addPart(L.primary, "RearBulkhead", Vector3.new(0.26, 0.44, 0.24), CFrame.new(0, 0.08, 0.26), "Primary", pal)
	addPart(L.sub, "LauncherBarrel", Vector3.new(1.04, 0.22, 0.22), CFrame.new(0, 0.14, -1.04) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "Foregrip", Vector3.new(0.12, 0.36, 0.13), CFrame.new(0, -0.20, -1.02), "Grip", pal)
	addPart(L.sub, "Grip", Vector3.new(0.14, 0.45, 0.18), CFrame.new(0, -0.22, 0.40) * CFrame.Angles(math.rad(-18), 0, 0), "Grip", pal)
	addPart(L.sub, "Stock", Vector3.new(0.14, 0.14, 0.80), CFrame.new(0, 0.14, 0.78), "Gunmetal", pal)
	addPart(L.sub, "ButtPad", Vector3.new(0.16, 0.42, 0.11), CFrame.new(0, 0.05, 1.22), "Grip", pal)
	addPart(L.joinery, "TopBridge", Vector3.new(0.16, 0.08, 0.82), CFrame.new(0, 0.33, -0.10), "Secondary", pal)
	addPart(L.micro, "MuzzleRing", Vector3.new(0.08, 0.26, 0.26), CFrame.new(0, 0.14, -1.56) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	for i = 0, 5 do
		local ang = math.rad(i * 60 + 30)
		tagAnim(addPart(L.micro, `Orb_{i}`, Vector3.new(0.55, 0.14, 0.14), CFrame.new(math.cos(ang) * 0.16, 0.04 + math.sin(ang) * 0.16, -0.12) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder), "AnimCylinder")
	end
	return { muzzlePos = Vector3.new(0, 0.14, -1.64), charmPos = Vector3.new(0.15, 0.12, 0.26), leftGrip = Vector3.new(0, -0.22, -1.02), rightGrip = Vector3.new(0, -0.22, 0.40) }
end

local function buildTitanGatling(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "MotorHousing", Vector3.new(1.06, 0.50, 0.50), CFrame.new(0, 0.08, 0.34) * CFrame.Angles(0, math.rad(90), 0), "Primary", pal, Enum.PartType.Cylinder)
	addPart(L.primary, "HousingArmor", Vector3.new(0.42, 0.32, 0.92), CFrame.new(0, 0.24, 0.30), "Secondary", pal)
	addPart(L.sub, "AnimMag", Vector3.new(0.64, 0.54, 0.54), CFrame.new(0, -0.36, 0.28), "Gunmetal", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "AnimBarrelSpin", Vector3.new(2.14, 0.11, 0.11), CFrame.new(0, 0.08, -1.24) * CFrame.Angles(0, math.rad(90), 0), "Gunmetal", pal, Enum.PartType.Cylinder)
	addPart(L.joinery, "CarryBar", Vector3.new(0.10, 0.08, 0.92), CFrame.new(0, 0.62, -0.06), "Grip", pal)
	tagAnim(addPart(L.joinery, "Clamp1", Vector3.new(0.09, 0.42, 0.42), CFrame.new(0, 0.08, -0.58) * CFrame.Angles(0, math.rad(90), 0), "Gunmetal", pal, Enum.PartType.Cylinder), "AnimBarrelSpin")
	tagAnim(addPart(L.joinery, "Clamp2", Vector3.new(0.09, 0.42, 0.42), CFrame.new(0, 0.08, -1.34) * CFrame.Angles(0, math.rad(90), 0), "Secondary", pal, Enum.PartType.Cylinder), "AnimBarrelSpin")
	tagAnim(addPart(L.micro, "ClampMuzzle", Vector3.new(0.10, 0.44, 0.44), CFrame.new(0, 0.08, -2.06) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder), "AnimBarrelSpin")
	tagAnim(addPart(L.micro, "DrumHub", Vector3.new(0.68, 0.22, 0.22), CFrame.new(0, -0.36, 0.28), "Accent", pal, Enum.PartType.Cylinder), "AnimMag")
	for i = 0, 5 do
		local ang = math.rad(i * 60)
		tagAnim(addPart(L.sub, `Barrel_{i}`, Vector3.new(2.16, 0.08, 0.08), CFrame.new(math.cos(ang) * 0.135, 0.08 + math.sin(ang) * 0.135, -1.24) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder), "AnimBarrelSpin")
	end
	return { muzzlePos = Vector3.new(0, 0.08, -2.36), charmPos = Vector3.new(0.24, 0.22, 0.26), leftGrip = Vector3.new(0, 0.60, -0.22), rightGrip = Vector3.new(0, 0.16, 0.86) }
end

local function buildChromaMarker(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "UpperTube", Vector3.new(0.98, 0.15, 0.15), CFrame.new(0, 0.16, -0.10) * CFrame.Angles(0, math.rad(90), 0), "Primary", pal, Enum.PartType.Cylinder)
	addPart(L.primary, "Body", Vector3.new(0.14, 0.16, 0.84), CFrame.new(0, 0.06, -0.02), "Secondary", pal)
	addPart(L.sub, "SpeedBarrel", Vector3.new(1.22, 0.095, 0.095), CFrame.new(0, 0.16, -1.16) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "AnimMag", Vector3.new(0.46, 0.44, 0.56), CFrame.new(0, 0.56, -0.26), "Primary", pal, Enum.PartType.Ball)
	addPart(L.sub, "HPATank", Vector3.new(0.82, 0.30, 0.30), CFrame.new(0, -0.34, 0.82) * CFrame.Angles(0, math.rad(90), 0), "Primary", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "Grip", Vector3.new(0.13, 0.44, 0.17), CFrame.new(0, -0.20, 0.26) * CFrame.Angles(math.rad(-16), 0, 0), "Grip", pal)
	addPart(L.joinery, "Feedneck", Vector3.new(0.20, 0.12, 0.12), CFrame.new(0, 0.30, -0.30) * CFrame.Angles(0, 0, math.rad(90)), "Accent", pal, Enum.PartType.Cylinder)
	addPart(L.joinery, "ForeReg", Vector3.new(0.38, 0.11, 0.11), CFrame.new(0, -0.18, -0.38) * CFrame.Angles(0, 0, math.rad(90)), "Gunmetal", pal, Enum.PartType.Cylinder)
	tagAnim(addPart(L.micro, "HopperStripe", Vector3.new(0.48, 0.06, 0.50), CFrame.new(0, 0.56, -0.26), "Accent", pal), "AnimMag")
	addPart(L.micro, "BarrelTip", Vector3.new(0.08, 0.12, 0.12), CFrame.new(0, 0.16, -1.78) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	return { muzzlePos = Vector3.new(0, 0.16, -1.86), charmPos = Vector3.new(0.10, 0.06, 0.14), leftGrip = Vector3.new(0, -0.18, -0.38), rightGrip = Vector3.new(0, -0.20, 0.26) }
end

local function buildVortexPulse(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "RearChassis", Vector3.new(0.24, 0.36, 1.08), CFrame.new(0, 0.08, 0.24), "Primary", pal)
	addPart(L.primary, "UpperDeck", Vector3.new(0.20, 0.11, 1.62), CFrame.new(0, 0.30, -0.44), "Secondary", pal)
	addPart(L.primary, "LowerDeck", Vector3.new(0.20, 0.11, 1.62), CFrame.new(0, -0.12, -0.44), "Primary", pal)
	addPart(L.sub, "AnimBarrelSpin", Vector3.new(0.24, 0.24, 0.24), CFrame.new(0, 0.09, -0.66), "Accent", pal, Enum.PartType.Ball)
	addPart(L.sub, "MuzzleTop", Vector3.new(0.26, 0.10, 0.52), CFrame.new(0, 0.26, -1.44) * CFrame.Angles(math.rad(10), 0, 0), "Secondary", pal)
	addPart(L.sub, "MuzzleBot", Vector3.new(0.26, 0.10, 0.52), CFrame.new(0, -0.08, -1.44) * CFrame.Angles(math.rad(-10), 0, 0), "Secondary", pal)
	addPart(L.sub, "Grip", Vector3.new(0.14, 0.45, 0.18), CFrame.new(0, -0.24, 0.40) * CFrame.Angles(math.rad(-18), 0, 0), "Grip", pal)
	addPart(L.sub, "Stock", Vector3.new(0.18, 0.36, 0.80), CFrame.new(0, 0.02, 1.08), "Primary", pal)
	addPart(L.joinery, "PylonL", Vector3.new(0.06, 0.38, 0.12), CFrame.new(-0.13, 0.09, -1.12), "Gunmetal", pal)
	addPart(L.joinery, "PylonR", Vector3.new(0.06, 0.38, 0.12), CFrame.new(0.13, 0.09, -1.12), "Gunmetal", pal)
	addPart(L.micro, "MuzzleGlow", Vector3.new(0.24, 0.26, 0.14), CFrame.new(0, 0.09, -1.58), "Accent", pal)
	addPart(L.micro, "AnimMag", Vector3.new(0.16, 0.28, 0.38), CFrame.new(0, -0.26, 0.02), "Accent", pal)
	return { muzzlePos = Vector3.new(0, 0.09, -1.74), charmPos = Vector3.new(0.14, 0.08, 0.22), leftGrip = Vector3.new(0, -0.14, -0.78), rightGrip = Vector3.new(0, -0.24, 0.40) }
end

local function buildCryoCarbine(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "Receiver", Vector3.new(0.20, 0.30, 1.20), CFrame.new(0, 0.08, -0.02), "Secondary", pal)
	addPart(L.primary, "Shroud", Vector3.new(0.19, 0.22, 0.98), CFrame.new(0, 0.10, -1.04), "Secondary", pal)
	addPart(L.sub, "CryoBarrel", Vector3.new(0.88, 0.11, 0.11), CFrame.new(0, 0.12, -1.78) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "CryoTankL", Vector3.new(0.78, 0.15, 0.15), CFrame.new(-0.15, 0.10, -0.88) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "CryoTankR", Vector3.new(0.78, 0.15, 0.15), CFrame.new(0.15, 0.10, -0.88) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "AnimMag", Vector3.new(0.12, 0.50, 0.22), CFrame.new(0, -0.32, -0.34) * CFrame.Angles(math.rad(8), 0, 0), "Primary", pal)
	addPart(L.sub, "Grip", Vector3.new(0.14, 0.45, 0.18), CFrame.new(0, -0.24, 0.36) * CFrame.Angles(math.rad(-18), 0, 0), "Grip", pal)
	addPart(L.sub, "Stock", Vector3.new(0.16, 0.31, 0.88), CFrame.new(0, 0.03, 1.00), "Secondary", pal)
	addPart(L.joinery, "AnimBolt", Vector3.new(0.11, 0.04, 0.05), CFrame.new(0.13, 0.16, -0.18), "Metal", pal)
	addPart(L.joinery, "TankClamp", Vector3.new(0.40, 0.16, 0.10), CFrame.new(0, 0.10, -1.16), "Gunmetal", pal)
	addPart(L.joinery, "CryoOptic", Vector3.new(0.48, 0.15, 0.15), CFrame.new(0, 0.36, -0.02) * CFrame.Angles(0, math.rad(90), 0), "Primary", pal, Enum.PartType.Cylinder)
	addPart(L.micro, "FrostNozzle", Vector3.new(0.24, 0.22, 0.22), CFrame.new(0, 0.12, -2.28) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	addPart(L.micro, "OpticLens", Vector3.new(0.03, 0.12, 0.12), CFrame.new(0, 0.36, -0.26) * CFrame.Angles(0, math.rad(90), 0), "Optic", pal, Enum.PartType.Cylinder)
	return { muzzlePos = Vector3.new(0, 0.12, -2.42), charmPos = Vector3.new(0.12, 0.08, 0.18), leftGrip = Vector3.new(0, 0.04, -0.96), rightGrip = Vector3.new(0, -0.24, 0.36) }
end

-- ============================================================================
-- 8 NEW SECONDARY WEAPONS (4-LAYER HOLO-SPORT BLUEPRINTS)
-- ============================================================================

local function buildTwinDarts(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	for i, off in { Vector3.new(-0.14, 0.06, -0.10), Vector3.new(0.14, -0.06, 0.04) } do
		addPart(L.primary, `Spine_{i}`, Vector3.new(0.05, 0.06, 0.62), CFrame.new(off + Vector3.new(0, 0, -0.24)), "Primary", pal)
		addPart(L.sub, `Grip_{i}`, Vector3.new(0.38, 0.065, 0.065), CFrame.new(off + Vector3.new(0, 0, 0.24)) * CFrame.Angles(0, math.rad(90), 0), "Grip", pal, Enum.PartType.Cylinder)
		addPart(L.joinery, `Ring_{i}`, Vector3.new(0.04, 0.14, 0.14), CFrame.new(off + Vector3.new(0, 0, 0.48)), "Secondary", pal, Enum.PartType.Cylinder)
		addPart(L.micro, `Blade_{i}`, Vector3.new(0.035, 0.12, 0.56), CFrame.new(off + Vector3.new(0, 0, -0.34)), "Accent", pal)
	end
	return { muzzlePos = Vector3.new(0, 0.04, -0.82), charmPos = Vector3.new(0.18, -0.06, 0.24) }
end

local function buildEmberFlare(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "Breech", Vector3.new(0.16, 0.25, 0.34), CFrame.new(0, 0.10, 0.14), "Primary", pal)
	addPart(L.sub, "FlareBarrel", Vector3.new(0.68, 0.195, 0.195), CFrame.new(0, 0.17, -0.34) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "Grip", Vector3.new(0.14, 0.44, 0.20), CFrame.new(0, -0.20, 0.24) * CFrame.Angles(math.rad(-22), 0, 0), "Grip", pal)
	addPart(L.joinery, "TopRib", Vector3.new(0.08, 0.06, 0.64), CFrame.new(0, 0.28, -0.32), "Secondary", pal)
	addPart(L.joinery, "BreakHinge", Vector3.new(0.17, 0.14, 0.18), CFrame.new(0, 0.02, -0.06), "Gunmetal", pal)
	addPart(L.micro, "FrontSight", Vector3.new(0.035, 0.08, 0.06), CFrame.new(0, 0.34, -0.62), "Secondary", pal)
	addPart(L.micro, "AnimBolt", Vector3.new(0.055, 0.11, 0.10), CFrame.new(0, 0.24, 0.32) * CFrame.Angles(math.rad(-26), 0, 0), "Metal", pal)
	return { muzzlePos = Vector3.new(0, 0.17, -0.74), charmPos = Vector3.new(0.10, 0.10, 0.16), leftGrip = Vector3.new(-0.08, -0.22, 0.14), rightGrip = Vector3.new(0, -0.20, 0.24) }
end

local function buildStub12(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "Breech", Vector3.new(0.28, 0.24, 0.40), CFrame.new(0, 0.11, 0.14), "Primary", pal)
	addPart(L.sub, "BarrelL", Vector3.new(0.86, 0.14, 0.14), CFrame.new(-0.075, 0.15, -0.44) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "BarrelR", Vector3.new(0.86, 0.14, 0.14), CFrame.new(0.075, 0.15, -0.44) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "AnimPump", Vector3.new(0.27, 0.13, 0.52), CFrame.new(0, 0.04, -0.30), "Secondary", pal)
	addPart(L.sub, "SawedGrip", Vector3.new(0.16, 0.46, 0.22), CFrame.new(0, -0.14, 0.48) * CFrame.Angles(math.rad(-38), 0, 0), "Grip", pal)
	addPart(L.joinery, "CenterRib", Vector3.new(0.06, 0.06, 0.82), CFrame.new(0, 0.22, -0.44), "Primary", pal)
	addPart(L.micro, "MuzzleGlow", Vector3.new(0.30, 0.15, 0.055), CFrame.new(0, 0.15, -0.84), "Accent", pal)
	tagAnim(addPart(L.micro, "ForendGlow", Vector3.new(0.29, 0.036, 0.34), CFrame.new(0, 0.05, -0.30), "Accent", pal), "AnimPump")
	return { muzzlePos = Vector3.new(0, 0.15, -0.92), charmPos = Vector3.new(0.16, 0.10, 0.18), leftGrip = Vector3.new(0, 0.02, -0.30), rightGrip = Vector3.new(0, -0.16, 0.48) }
end

local function buildVectorSpray(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "UpperRec", Vector3.new(0.17, 0.20, 0.92), CFrame.new(0, 0.18, -0.10), "Secondary", pal)
	addPart(L.primary, "VectorWell", Vector3.new(0.16, 0.38, 0.42), CFrame.new(0, -0.04, -0.24) * CFrame.Angles(math.rad(14), 0, 0), "Primary", pal)
	addPart(L.sub, "AnimMag", Vector3.new(0.11, 0.58, 0.15), CFrame.new(0, -0.38, -0.32) * CFrame.Angles(math.rad(14), 0, 0), "Gunmetal", pal)
	addPart(L.sub, "Barrel", Vector3.new(0.32, 0.095, 0.095), CFrame.new(0, 0.17, -0.68) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "Grip", Vector3.new(0.14, 0.44, 0.18), CFrame.new(0, -0.16, 0.26) * CFrame.Angles(math.rad(-18), 0, 0), "Grip", pal)
	addPart(L.joinery, "AnimBolt", Vector3.new(0.09, 0.038, 0.05), CFrame.new(-0.11, 0.21, -0.24), "Metal", pal)
	addPart(L.joinery, "TopRail", Vector3.new(0.09, 0.045, 0.58), CFrame.new(0, 0.30, -0.06), "Metal", pal)
	addPart(L.micro, "SideGlow", Vector3.new(0.19, 0.036, 0.64), CFrame.new(0, 0.20, -0.10), "Accent", pal)
	tagAnim(addPart(L.micro, "MagGlow", Vector3.new(0.125, 0.065, 0.17), CFrame.new(0, -0.66, -0.39) * CFrame.Angles(math.rad(14), 0, 0), "Accent", pal), "AnimMag")
	return { muzzlePos = Vector3.new(0, 0.17, -0.88), charmPos = Vector3.new(0.10, 0.16, 0.14), leftGrip = Vector3.new(0, -0.06, -0.30), rightGrip = Vector3.new(0, -0.16, 0.26) }
end

local function buildExoBlaster(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "Body", Vector3.new(0.68, 0.24, 0.24), CFrame.new(0, 0.15, 0.04) * CFrame.Angles(0, math.rad(90), 0), "Secondary", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "AnimMag", Vector3.new(0.26, 0.26, 0.26), CFrame.new(0, 0.24, 0.04), "Accent", pal, Enum.PartType.Ball)
	addPart(L.sub, "Barrel", Vector3.new(0.62, 0.11, 0.11), CFrame.new(0, 0.15, -0.52) * CFrame.Angles(0, math.rad(90), 0), "Primary", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "Grip", Vector3.new(0.14, 0.45, 0.19), CFrame.new(0, -0.20, 0.26) * CFrame.Angles(math.rad(-22), 0, 0), "Grip", pal)
	addPart(L.joinery, "EmitterDish", Vector3.new(0.08, 0.22, 0.22), CFrame.new(0, 0.15, -0.82) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	for i, sz in { -0.38, -0.52, -0.66 } do
		addPart(L.micro, `RayFin_{i}`, Vector3.new(0.035, 0.21 - i * 0.02, 0.21 - i * 0.02), CFrame.new(0, 0.15, sz) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	end
	addPart(L.micro, "EmitterTip", Vector3.new(0.10, 0.10, 0.10), CFrame.new(0, 0.15, -0.89), "Accent", pal, Enum.PartType.Ball)
	return { muzzlePos = Vector3.new(0, 0.15, -0.96), charmPos = Vector3.new(0.14, 0.12, 0.14), leftGrip = Vector3.new(-0.08, -0.22, 0.16), rightGrip = Vector3.new(0, -0.20, 0.26) }
end

local function buildKineticSling(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "Grip", Vector3.new(0.14, 0.48, 0.16), CFrame.new(0, -0.24, 0.0) * CFrame.Angles(math.rad(-14), 0, 0), "Grip", pal)
	addPart(L.primary, "ForkBase", Vector3.new(0.16, 0.15, 0.17), CFrame.new(0, 0.05, -0.06), "Primary", pal)
	addPart(L.sub, "ForkL", Vector3.new(0.08, 0.48, 0.10), CFrame.new(-0.17, 0.30, -0.14) * CFrame.Angles(math.rad(14), 0, math.rad(28)), "Metal", pal)
	addPart(L.sub, "ForkR", Vector3.new(0.08, 0.48, 0.10), CFrame.new(0.17, 0.30, -0.14) * CFrame.Angles(math.rad(14), 0, math.rad(-28)), "Metal", pal)
	addPart(L.joinery, "WristBrace", Vector3.new(0.18, 0.06, 0.48), CFrame.new(0, -0.38, 0.30), "Primary", pal)
	tagAnim(addPart(L.micro, "BandL", Vector3.new(0.04, 0.04, 0.58), CFrame.new(-0.16, 0.50, 0.06) * CFrame.Angles(0, math.rad(-26), 0), "Accent", pal), "AnimString")
	tagAnim(addPart(L.micro, "BandR", Vector3.new(0.04, 0.04, 0.58), CFrame.new(0.16, 0.50, 0.06) * CFrame.Angles(0, math.rad(26), 0), "Accent", pal), "AnimString")
	addPart(L.micro, "AnimString", Vector3.new(0.14, 0.14, 0.14), CFrame.new(0, 0.50, 0.32), "Accent", pal, Enum.PartType.Ball)
	return { muzzlePos = Vector3.new(0, 0.50, -0.28), charmPos = Vector3.new(0.10, -0.16, 0.02), leftGrip = Vector3.new(0, -0.24, 0.0), rightGrip = Vector3.new(0, 0.50, 0.34) }
end

local function buildPhaseWarper(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "InnerChassis", Vector3.new(0.98, 0.31, 0.31), CFrame.new(0, 0.13, 0.04) * CFrame.Angles(0, math.rad(90), 0), "Primary", pal, Enum.PartType.Cylinder)
	addPart(L.primary, "Carapace", Vector3.new(0.38, 0.28, 0.86), CFrame.new(0, 0.24, 0.10), "Secondary", pal)
	addPart(L.sub, "AnimMag", Vector3.new(0.42, 0.25, 0.25), CFrame.new(0, 0.13, -0.42) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "Grip", Vector3.new(0.14, 0.45, 0.19), CFrame.new(0, -0.18, 0.38) * CFrame.Angles(math.rad(-18), 0, 0), "Grip", pal)
	addPart(L.joinery, "ApertureRing", Vector3.new(0.09, 0.34, 0.34), CFrame.new(0, 0.13, -0.68) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	for i = 0, 2 do
		local ang = math.rad(i * 120 + 90)
		addPart(L.micro, `PortalClaw_{i}`, Vector3.new(0.05, 0.06, 0.34), CFrame.new(math.cos(ang) * 0.15, 0.13 + math.sin(ang) * 0.15, -0.84) * CFrame.Angles(0, 0, ang), "Secondary", pal)
	end
	addPart(L.micro, "TopSensor", Vector3.new(0.13, 0.08, 0.24), CFrame.new(0, 0.42, 0.06), "Accent", pal)
	return { muzzlePos = Vector3.new(0, 0.13, -1.04), charmPos = Vector3.new(0.21, 0.20, 0.18), leftGrip = Vector3.new(-0.08, -0.02, -0.26), rightGrip = Vector3.new(0, -0.18, 0.38) }
end

local function buildPrismCannon(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "Frame", Vector3.new(0.16, 0.24, 0.50), CFrame.new(0, 0.11, 0.14), "Secondary", pal)
	addPart(L.sub, "CrystalBarrel", Vector3.new(1.00, 0.19, 0.19), CFrame.new(0, 0.17, -0.40) * CFrame.Angles(0, math.rad(90), 0), "Optic", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "Grip", Vector3.new(0.14, 0.45, 0.18), CFrame.new(0, -0.20, 0.28) * CFrame.Angles(math.rad(-18), 0, 0), "Grip", pal)
	addPart(L.joinery, "UpperRib", Vector3.new(0.065, 0.045, 0.94), CFrame.new(0, 0.28, -0.40), "Metal", pal)
	addPart(L.joinery, "LowerRib", Vector3.new(0.065, 0.045, 0.94), CFrame.new(0, 0.06, -0.40), "Metal", pal)
	addPart(L.micro, "AnimMag", Vector3.new(1.06, 0.09, 0.09), CFrame.new(0, 0.17, -0.40) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	addPart(L.micro, "CrystalCrown", Vector3.new(0.06, 0.23, 0.23), CFrame.new(0, 0.17, -0.90) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	return { muzzlePos = Vector3.new(0, 0.17, -0.98), charmPos = Vector3.new(0.10, 0.10, 0.16), leftGrip = Vector3.new(-0.08, -0.22, 0.16), rightGrip = Vector3.new(0, -0.20, 0.28) }
end

-- ============================================================================
-- 6 NEW MELEE WEAPONS (4-LAYER HOLO-SPORT BLUEPRINTS)
-- ============================================================================

local function buildPulseGauntlets(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	for i, off in { Vector3.new(-0.32, 0.04, -0.18), Vector3.new(0.32, -0.04, -0.06) } do
		addPart(L.primary, `FistCore_{i}`, Vector3.new(0.36, 0.36, 0.48), CFrame.new(off), "Primary", pal)
		addPart(L.sub, `Armor_{i}`, Vector3.new(0.39, 0.30, 0.38), CFrame.new(off + Vector3.new(0, 0.04, -0.06)), "Secondary", pal)
		addPart(L.joinery, `Cuff_{i}`, Vector3.new(0.34, 0.36, 0.36), CFrame.new(off + Vector3.new(0, 0, 0.32)) * CFrame.Angles(0, math.rad(90), 0), "Gunmetal", pal, Enum.PartType.Cylinder)
		addPart(L.micro, `KnuckleBar_{i}`, Vector3.new(0.40, 0.24, 0.11), CFrame.new(off + Vector3.new(0, 0.02, -0.28)), "Accent", pal)
	end
	return { muzzlePos = Vector3.new(0, 0, -0.62), charmPos = Vector3.new(0.52, -0.04, 0.14) }
end

local function buildCleaveAxe(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "Haft", Vector3.new(3.10, 0.125, 0.125), CFrame.new(0, 0, -0.22) * CFrame.Angles(0, math.rad(90), 0), "Primary", pal, Enum.PartType.Cylinder)
	addPart(L.primary, "AxeHub", Vector3.new(0.18, 0.38, 0.38), CFrame.new(0, 0, -1.36), "Secondary", pal)
	addPart(L.sub, "GripRear", Vector3.new(0.62, 0.155, 0.155), CFrame.new(0, 0, 0.70) * CFrame.Angles(0, math.rad(90), 0), "Grip", pal, Enum.PartType.Cylinder)
	for _, side in { -1, 1 } do
		addPart(L.sub, `BladeBody_{side}`, Vector3.new(0.08, 0.56, 0.72), CFrame.new(0, side * 0.44, -1.36), "Primary", pal)
		addPart(L.micro, `BladeEdge_{side}`, Vector3.new(0.035, 0.11, 0.84), CFrame.new(0, side * 0.74, -1.36), "Accent", pal)
	end
	addPart(L.joinery, "SpearTip", Vector3.new(0.32, 0.15, 0.15), CFrame.new(0, 0, -1.72) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	return { muzzlePos = Vector3.new(0, 0, -1.94), charmPos = Vector3.new(0.11, 0, -0.45) }
end

local function buildRevSaw(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "MotorBody", Vector3.new(0.44, 0.50, 0.90), CFrame.new(0, 0.05, 0.56), "Primary", pal)
	addPart(L.primary, "MotorTop", Vector3.new(0.38, 0.14, 0.76), CFrame.new(0, 0.33, 0.56), "Secondary", pal)
	addPart(L.sub, "GuideBar", Vector3.new(0.08, 0.32, 1.96), CFrame.new(0, 0.04, -0.80), "Metal", pal)
	addPart(L.joinery, "SafetyBar", Vector3.new(0.54, 0.08, 0.08), CFrame.new(0, 0.52, 0.24), "Metal", pal)
	addPart(L.joinery, "RearHandle", Vector3.new(0.13, 0.42, 0.10), CFrame.new(0, 0.05, 1.38), "Grip", pal)
	addPart(L.micro, "ChainTop", Vector3.new(0.05, 0.06, 1.92), CFrame.new(0, 0.21, -0.80), "Accent", pal)
	addPart(L.micro, "ChainBot", Vector3.new(0.05, 0.06, 1.92), CFrame.new(0, -0.13, -0.80), "Accent", pal)
	addPart(L.micro, "AnimBarrelSpin", Vector3.new(0.055, 0.38, 0.38), CFrame.new(0, 0.04, -1.78), "Accent", pal, Enum.PartType.Cylinder)
	return { muzzlePos = Vector3.new(0, 0.04, -2.02), charmPos = Vector3.new(0.24, 0.14, 0.48), leftGrip = Vector3.new(0, 0.50, 0.24), rightGrip = Vector3.new(0, 0.04, 1.36) }
end

local function buildHoloTrowel(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "Handle", Vector3.new(0.58, 0.15, 0.15), CFrame.new(0, 0.16, 0.54) * CFrame.Angles(0, math.rad(90), 0), "Grip", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "BladeRear", Vector3.new(0.46, 0.048, 0.36), CFrame.new(0, -0.06, -0.26), "Secondary", pal)
	addPart(L.sub, "BladeTip", Vector3.new(0.28, 0.044, 0.46), CFrame.new(0, -0.06, -0.62), "Secondary", pal)
	addPart(L.joinery, "Ferrule", Vector3.new(0.10, 0.165, 0.165), CFrame.new(0, 0.16, 0.22) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(L.joinery, "TangDrop", Vector3.new(0.07, 0.24, 0.07), CFrame.new(0, 0.05, 0.02), "Metal", pal)
	addPart(L.micro, "HoloEmitter", Vector3.new(0.08, 0.16, 0.16), CFrame.new(0, -0.01, -0.26) * CFrame.Angles(0, 0, math.rad(90)), "Accent", pal, Enum.PartType.Cylinder)
	addPart(L.micro, "BladeGlow", Vector3.new(0.08, 0.06, 0.72), CFrame.new(0, -0.06, -0.48), "Accent", pal)
	return { muzzlePos = Vector3.new(0, -0.06, -0.92), charmPos = Vector3.new(0.09, 0.16, 0.62) }
end

local function buildLanceSpear(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "Shaft", Vector3.new(3.35, 0.11, 0.11), CFrame.new(0, 0, 0.18) * CFrame.Angles(0, math.rad(90), 0), "Primary", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "Grip1", Vector3.new(0.60, 0.135, 0.135), CFrame.new(0, 0, 0.82) * CFrame.Angles(0, math.rad(90), 0), "Grip", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "GuardHub", Vector3.new(0.14, 0.24, 0.26), CFrame.new(0, 0, -1.52), "Secondary", pal)
	addPart(L.sub, "SpearHead", Vector3.new(0.065, 0.22, 1.18), CFrame.new(0, 0, -2.20), "Accent", pal)
	addPart(L.joinery, "WingT", Vector3.new(0.06, 0.15, 0.30), CFrame.new(0, 0.15, -1.60) * CFrame.Angles(math.rad(-28), 0, 0), "Metal", pal)
	addPart(L.joinery, "WingB", Vector3.new(0.06, 0.15, 0.30), CFrame.new(0, -0.15, -1.60) * CFrame.Angles(math.rad(28), 0, 0), "Metal", pal)
	addPart(L.micro, "Spine", Vector3.new(0.085, 0.085, 0.84), CFrame.new(0, 0, -2.02), "Primary", pal)
	return { muzzlePos = Vector3.new(0, 0, -2.84), charmPos = Vector3.new(0.09, 0, -0.58) }
end

local function buildQuakeMaul(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "Shaft", Vector3.new(3.15, 0.15, 0.15), CFrame.new(0, 0, 0.05) * CFrame.Angles(0, math.rad(90), 0), "Primary", pal, Enum.PartType.Cylinder)
	addPart(L.primary, "HammerHead", Vector3.new(0.52, 1.18, 0.58), CFrame.new(0, 0, -1.52), "Primary", pal)
	addPart(L.sub, "HammerArmor", Vector3.new(0.56, 0.78, 0.50), CFrame.new(0, 0, -1.52), "Secondary", pal)
	addPart(L.sub, "GripRear", Vector3.new(0.76, 0.18, 0.18), CFrame.new(0, 0, 0.82) * CFrame.Angles(0, math.rad(90), 0), "Grip", pal, Enum.PartType.Cylinder)
	addPart(L.joinery, "ImpactTop", Vector3.new(0.48, 0.13, 0.54), CFrame.new(0, 0.62, -1.52), "Metal", pal)
	addPart(L.joinery, "ImpactBot", Vector3.new(0.48, 0.13, 0.54), CFrame.new(0, -0.62, -1.52), "Metal", pal)
	addPart(L.micro, "SeismicTop", Vector3.new(0.54, 0.08, 0.60), CFrame.new(0, 0.48, -1.52), "Accent", pal)
	addPart(L.micro, "SeismicBot", Vector3.new(0.54, 0.08, 0.60), CFrame.new(0, -0.48, -1.52), "Accent", pal)
	addPart(L.micro, "CoreGlow", Vector3.new(0.58, 0.30, 0.18), CFrame.new(0, 0, -1.52), "Accent", pal)
	return { muzzlePos = Vector3.new(0, 0, -1.86), charmPos = Vector3.new(0.12, 0, -0.60) }
end

-- ============================================================================
-- 10 NEW UTILITY WEAPONS (4-LAYER HOLO-SPORT BLUEPRINTS)
-- ============================================================================

local function buildPrismFlash(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "Core", Vector3.new(0.50, 0.24, 0.24), CFrame.new(0, 0, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Accent", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "CapTop", Vector3.new(0.16, 0.32, 0.32), CFrame.new(0, 0.18, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Secondary", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "CapBot", Vector3.new(0.16, 0.32, 0.32), CFrame.new(0, -0.18, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Secondary", pal, Enum.PartType.Cylinder)
	addPart(L.joinery, "FuseHead", Vector3.new(0.11, 0.18, 0.18), CFrame.new(0, 0.30, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Metal", pal, Enum.PartType.Cylinder)
	addPart(L.micro, "PinRing", Vector3.new(0.03, 0.12, 0.12), CFrame.new(0, 0.30, -0.32), "Primary", pal, Enum.PartType.Cylinder)
	return { muzzlePos = Vector3.new(0, 0, -0.78), charmPos = Vector3.new(0.16, 0.18, -0.45) }
end

local function buildCryoRay(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "Body", Vector3.new(0.18, 0.24, 0.72), CFrame.new(0, 0.11, -0.04), "Secondary", pal)
	addPart(L.sub, "CryoTank", Vector3.new(0.52, 0.17, 0.17), CFrame.new(0, 0.30, -0.04) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "Barrel", Vector3.new(0.46, 0.13, 0.13), CFrame.new(0, 0.12, -0.52) * CFrame.Angles(0, math.rad(90), 0), "Primary", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "Grip", Vector3.new(0.14, 0.44, 0.18), CFrame.new(0, -0.20, 0.22) * CFrame.Angles(math.rad(-18), 0, 0), "Grip", pal)
	addPart(L.joinery, "FrostDish", Vector3.new(0.22, 0.30, 0.30), CFrame.new(0, 0.12, -0.82) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(L.micro, "DishGlow", Vector3.new(0.05, 0.32, 0.32), CFrame.new(0, 0.12, -0.94) * CFrame.Angles(0, math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	return { muzzlePos = Vector3.new(0, 0.12, -1.02), charmPos = Vector3.new(0.11, 0.10, 0.10) }
end

local function buildHoloDome(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "BaseDisc", Vector3.new(0.14, 0.56, 0.56), CFrame.new(0, -0.04, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Primary", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "UpperRing", Vector3.new(0.09, 0.46, 0.46), CFrame.new(0, 0.06, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Secondary", pal, Enum.PartType.Cylinder)
	addPart(L.micro, "LensDome", Vector3.new(0.28, 0.24, 0.28), CFrame.new(0, 0.08, -0.45), "Accent", pal, Enum.PartType.Ball)
	addPart(L.micro, "OuterGlow", Vector3.new(0.05, 0.59, 0.59), CFrame.new(0, -0.03, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Accent", pal, Enum.PartType.Cylinder)
	return { muzzlePos = Vector3.new(0, 0.10, -0.78), charmPos = Vector3.new(0.28, 0, -0.45) }
end

local function buildBouncePad(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "LowerPlate", Vector3.new(0.08, 0.58, 0.58), CFrame.new(0, -0.10, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Primary", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "UpperPlate", Vector3.new(0.08, 0.54, 0.54), CFrame.new(0, 0.10, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Secondary", pal, Enum.PartType.Cylinder)
	addPart(L.joinery, "SpringCoil", Vector3.new(0.14, 0.40, 0.40), CFrame.new(0, 0, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Accent", pal, Enum.PartType.Cylinder)
	addPart(L.micro, "TopGlow", Vector3.new(0.04, 0.42, 0.42), CFrame.new(0, 0.15, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Accent", pal, Enum.PartType.Cylinder)
	return { muzzlePos = Vector3.new(0, 0.14, -0.78), charmPos = Vector3.new(0.28, 0, -0.45) }
end

local function buildPulseSatchel(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "ChargeBlock", Vector3.new(0.36, 0.22, 0.52), CFrame.new(0, 0, -0.45), "Primary", pal)
	addPart(L.sub, "UpperPlate", Vector3.new(0.30, 0.06, 0.44), CFrame.new(0, 0.12, -0.45), "Secondary", pal)
	addPart(L.joinery, "StrapF", Vector3.new(0.38, 0.24, 0.07), CFrame.new(0, 0, -0.62), "Metal", pal)
	addPart(L.joinery, "StrapR", Vector3.new(0.38, 0.24, 0.07), CFrame.new(0, 0, -0.28), "Metal", pal)
	addPart(L.micro, "TimerScreen", Vector3.new(0.14, 0.04, 0.18), CFrame.new(0, 0.16, -0.45), "Accent", pal)
	addPart(L.micro, "Antenna", Vector3.new(0.26, 0.028, 0.028), CFrame.new(0.10, 0.24, -0.62) * CFrame.Angles(0, 0, math.rad(90)), "Metal", pal, Enum.PartType.Cylinder)
	addPart(L.micro, "AntennaLed", Vector3.new(0.06, 0.06, 0.06), CFrame.new(0.10, 0.37, -0.62), "Accent", pal, Enum.PartType.Ball)
	return { muzzlePos = Vector3.new(0, 0.08, -0.78), charmPos = Vector3.new(0.19, 0.04, -0.45) }
end

local function buildPulseHorn(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "HornSeg1", Vector3.new(0.34, 0.14, 0.14), CFrame.new(0, -0.04, -0.18) * CFrame.Angles(math.rad(10), math.rad(90), 0), "Secondary", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "HornSeg2", Vector3.new(0.38, 0.26, 0.26), CFrame.new(0, 0.06, -0.48) * CFrame.Angles(math.rad(24), math.rad(90), 0), "Secondary", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "HornBell", Vector3.new(0.32, 0.44, 0.44), CFrame.new(0, 0.22, -0.76) * CFrame.Angles(math.rad(36), math.rad(90), 0), "Secondary", pal, Enum.PartType.Cylinder)
	addPart(L.joinery, "Mouthpiece", Vector3.new(0.12, 0.11, 0.11), CFrame.new(0, -0.08, 0.02) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(L.micro, "BellRim", Vector3.new(0.06, 0.48, 0.48), CFrame.new(0, 0.28, -0.88) * CFrame.Angles(math.rad(36), math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder)
	return { muzzlePos = Vector3.new(0, 0.28, -0.96), charmPos = Vector3.new(0.14, 0.04, -0.40) }
end

local function buildNanoMedkit(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "MedCase", Vector3.new(0.28, 0.46, 0.56), CFrame.new(0, 0, -0.45), "Secondary", pal)
	addPart(L.joinery, "EdgeBumper", Vector3.new(0.10, 0.49, 0.59), CFrame.new(0, 0, -0.45), "Primary", pal)
	addPart(L.joinery, "Handle", Vector3.new(0.08, 0.07, 0.28), CFrame.new(0, 0.30, -0.45), "Metal", pal)
	addPart(L.micro, "CrossV", Vector3.new(0.31, 0.26, 0.09), CFrame.new(0, 0, -0.45), "Accent", pal)
	addPart(L.micro, "CrossH", Vector3.new(0.31, 0.09, 0.26), CFrame.new(0, 0, -0.45), "Accent", pal)
	return { muzzlePos = Vector3.new(0, 0, -0.78), charmPos = Vector3.new(0.15, 0.18, -0.45) }
end

local function buildPhaseMine(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "CrystalCube", Vector3.new(0.38, 0.38, 0.38), CFrame.new(0, 0, -0.45), "Optic", pal)
	addPart(L.micro, "InnerCore", Vector3.new(0.22, 0.22, 0.22), CFrame.new(0, 0, -0.45), "Accent", pal, Enum.PartType.Ball)
	local d = 0.20
	for _, s1 in { -d, d } do
		for _, s2 in { -d, d } do
			addPart(L.joinery, `BarY_{s1}_{s2}`, Vector3.new(0.05, 0.45, 0.05), CFrame.new(s1, 0, -0.45 + s2), "Primary", pal)
			addPart(L.joinery, `BarX_{s1}_{s2}`, Vector3.new(0.45, 0.05, 0.05), CFrame.new(0, s1, -0.45 + s2), "Primary", pal)
		end
	end
	return { muzzlePos = Vector3.new(0, 0, -0.78), charmPos = Vector3.new(0.22, 0.16, -0.45) }
end

local function buildRecallStone(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.micro, "CrystalCore", Vector3.new(0.24, 0.42, 0.24), CFrame.new(0, 0, -0.45) * CFrame.Angles(math.rad(14), math.rad(45), 0), "Accent", pal)
	addPart(L.joinery, "GyroRingA", Vector3.new(0.045, 0.50, 0.50), CFrame.new(0, 0, -0.45) * CFrame.Angles(math.rad(32), math.rad(24), 0), "Metal", pal, Enum.PartType.Cylinder)
	addPart(L.joinery, "GyroRingB", Vector3.new(0.045, 0.58, 0.58), CFrame.new(0, 0, -0.45) * CFrame.Angles(math.rad(-38), math.rad(-48), 0), "Secondary", pal, Enum.PartType.Cylinder)
	return { muzzlePos = Vector3.new(0, 0, -0.78), charmPos = Vector3.new(0.24, 0, -0.45) }
end

local function buildChaosDice(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	addPart(L.primary, "DieCore", Vector3.new(0.42, 0.42, 0.42), CFrame.new(0, 0, -0.45) * CFrame.Angles(math.rad(16), math.rad(28), 0), "Primary", pal)
	addPart(L.sub, "DieTrim", Vector3.new(0.44, 0.30, 0.30), CFrame.new(0, 0, -0.45) * CFrame.Angles(math.rad(16), math.rad(28), 0), "Secondary", pal)
	local baseCf = CFrame.new(0, 0, -0.45) * CFrame.Angles(math.rad(16), math.rad(28), 0)
	addPart(L.micro, "PipTop", Vector3.new(0.09, 0.09, 0.09), baseCf * CFrame.new(0, 0.22, 0), "Accent", pal, Enum.PartType.Ball)
	for _, px in { -0.09, 0.09 } do
		for _, py in { -0.09, 0.09 } do
			addPart(L.micro, `PipF_{px}_{py}`, Vector3.new(0.065, 0.065, 0.065), baseCf * CFrame.new(px, py, -0.22), "Accent", pal, Enum.PartType.Ball)
		end
	end
	return { muzzlePos = Vector3.new(0, 0, -0.78), charmPos = Vector3.new(0.24, 0.06, -0.45) }
end

-- ============================================================================
-- WAVE-4 FINAL 3 WIKI CONTRABAND / LTM WEAPONS (55/55 COMPLETE WIKI PARITY)
-- ============================================================================

local function buildScepterNova(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	-- Primary #17: Nova-Scepter (Holo-Sport Arcane Energy Caster Staff-Carbine)
	addPart(L.primary, "StaffCore", Vector3.new(2.26, 0.13, 0.13), CFrame.new(0, 0.08, -0.16) * CFrame.Angles(0, math.rad(90), 0), "Primary", pal, Enum.PartType.Cylinder)
	addPart(L.primary, "EmitterShroud", Vector3.new(0.24, 0.28, 0.64), CFrame.new(0, 0.10, -1.04), "Secondary", pal)
	addPart(L.primary, "RearPommel", Vector3.new(0.26, 0.20, 0.20), CFrame.new(0, 0.08, 1.06) * CFrame.Angles(0, math.rad(90), 0), "Secondary", pal, Enum.PartType.Cylinder)

	-- AnimMag: Detachable Faceted Nova Crystal Core + AnimBarrelSpin: Twin Orbital Gyro Rings
	addPart(L.sub, "AnimMag", Vector3.new(0.24, 0.24, 0.24), CFrame.new(0, 0.10, -1.52) * CFrame.Angles(math.rad(28), math.rad(45), 0), "Accent", pal)
	addPart(L.sub, "AnimBarrelSpin", Vector3.new(0.045, 0.46, 0.46), CFrame.new(0, 0.10, -1.52) * CFrame.Angles(0, math.rad(90), 0), "Metal", pal, Enum.PartType.Cylinder)
	tagAnim(addPart(L.sub, "GyroRingB", Vector3.new(0.042, 0.56, 0.56), CFrame.new(0, 0.10, -1.52) * CFrame.Angles(math.rad(34), math.rad(90), 0), "Accent", pal, Enum.PartType.Cylinder), "AnimBarrelSpin")
	addPart(L.sub, "ForeGripWrap", Vector3.new(0.46, 0.16, 0.16), CFrame.new(0, 0.08, -0.52) * CFrame.Angles(0, math.rad(90), 0), "Grip", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "RearGripWrap", Vector3.new(0.46, 0.16, 0.16), CFrame.new(0, 0.08, 0.42) * CFrame.Angles(0, math.rad(90), 0), "Grip", pal, Enum.PartType.Cylinder)

	-- MechanicalJoinery: 4 Curved Emitter Crown Prongs + Collars
	for i = 0, 3 do
		local ang = math.rad(i * 90 + 45)
		local px = math.cos(ang) * 0.16
		local py = 0.10 + math.sin(ang) * 0.16
		addPart(L.joinery, `CrownProng_{i}`, Vector3.new(0.055, 0.065, 0.44), CFrame.new(px, py, -1.46) * CFrame.Angles(0, 0, ang), "Metal", pal)
	end
	addPart(L.joinery, "CollarMid", Vector3.new(0.10, 0.19, 0.19), CFrame.new(0, 0.08, -0.04) * CFrame.Angles(0, math.rad(90), 0), "Gunmetal", pal, Enum.PartType.Cylinder)
	addPart(L.joinery, "SightArch", Vector3.new(0.14, 0.16, 0.14), CFrame.new(0, 0.30, -0.82), "Metal", pal)

	-- SurfaceMicroDetails: Luminous Energy Conduits & Emitter Pips
	addPart(L.micro, "TopConduit", Vector3.new(0.04, 0.036, 1.48), CFrame.new(0, 0.16, -0.24), "Accent", pal)
	addPart(L.micro, "SideConduitL", Vector3.new(0.03, 0.04, 0.56), CFrame.new(-0.125, 0.10, -1.04), "Accent", pal)
	addPart(L.micro, "SideConduitR", Vector3.new(0.03, 0.04, 0.56), CFrame.new(0.125, 0.10, -1.04), "Accent", pal)
	addPart(L.micro, "PommelOrb", Vector3.new(0.12, 0.12, 0.12), CFrame.new(0, 0.08, 1.22), "Accent", pal, Enum.PartType.Ball)
	return { muzzlePos = Vector3.new(0, 0.10, -1.86), charmPos = Vector3.new(0.12, 0.08, 0.06), leftGrip = Vector3.new(0, 0.06, -0.52), rightGrip = Vector3.new(0, 0.06, 0.42) }
end

local function buildShardEdge(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	-- Melee #11: Shard-Edge (Glast Shard — Faceted Holo-Crystal Backstab Dagger)
	addPart(L.primary, "CrystalBladeBase", Vector3.new(0.065, 0.19, 0.72), CFrame.new(0, 0.02, -0.44), "Optic", pal)
	addPart(L.primary, "CrystalBladeMid", Vector3.new(0.052, 0.14, 0.54), CFrame.new(0, 0.03, -0.92), "Optic", pal)
	addPart(L.primary, "TangCore", Vector3.new(0.09, 0.13, 0.56), CFrame.new(0, 0, 0.34), "Primary", pal)

	addPart(L.sub, "CrystalTip", Vector3.new(0.038, 0.09, 0.36), CFrame.new(0, 0.02, -1.30) * CFrame.Angles(math.rad(-10), 0, 0), "Accent", pal)
	addPart(L.sub, "HiltWrap", Vector3.new(0.11, 0.145, 0.44), CFrame.new(0, 0, 0.34), "Grip", pal)
	addPart(L.sub, "GuardFinT", Vector3.new(0.065, 0.22, 0.10), CFrame.new(0, 0.14, -0.02) * CFrame.Angles(math.rad(-26), 0, 0), "Secondary", pal)
	addPart(L.sub, "GuardFinB", Vector3.new(0.065, 0.18, 0.10), CFrame.new(0, -0.12, -0.02) * CFrame.Angles(math.rad(26), 0, 0), "Secondary", pal)

	addPart(L.joinery, "ClampCollar1", Vector3.new(0.11, 0.22, 0.11), CFrame.new(0, 0.01, -0.06), "Metal", pal)
	addPart(L.joinery, "ClampCollar2", Vector3.new(0.09, 0.18, 0.08), CFrame.new(0, 0.02, -0.24), "Gunmetal", pal)
	addPart(L.joinery, "PommelShard", Vector3.new(0.095, 0.12, 0.16), CFrame.new(0, 0, 0.68) * CFrame.Angles(0, math.rad(45), 0), "Accent", pal)

	addPart(L.micro, "PrismSpine", Vector3.new(0.032, 0.06, 1.12), CFrame.new(0, 0.02, -0.68), "Accent", pal)
	addPart(L.micro, "RazorEdge", Vector3.new(0.022, 0.045, 1.18), CFrame.new(0, -0.055, -0.70), "Accent", pal)
	addPart(L.micro, "GuardPip", Vector3.new(0.085, 0.04, 0.04), CFrame.new(0, 0.01, -0.06), "Accent", pal)
	return { muzzlePos = Vector3.new(0, 0.02, -1.52), charmPos = Vector3.new(0.075, 0, 0.30), leftGrip = Vector3.new(-0.34, -0.16, 0.20), rightGrip = Vector3.new(0, 0, 0.34) }
end

local function buildVitalElixir(L: LayerSet, pal: Palette, addPart: AddPartFn): WeaponSpecResult
	-- Utility #15: Vital-Elixir (VNG-Safe Sci-Fi Holo-Sport Energy Flask)
	addPart(L.primary, "FlaskGlass", Vector3.new(0.46, 0.34, 0.34), CFrame.new(0, 0.0, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Optic", pal, Enum.PartType.Cylinder)
	addPart(L.primary, "BaseCup", Vector3.new(0.14, 0.38, 0.38), CFrame.new(0, -0.22, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Primary", pal, Enum.PartType.Cylinder)
	addPart(L.primary, "NeckCollar", Vector3.new(0.12, 0.24, 0.24), CFrame.new(0, 0.25, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Secondary", pal, Enum.PartType.Cylinder)

	addPart(L.sub, "ElixirCore", Vector3.new(0.36, 0.24, 0.24), CFrame.new(0, -0.02, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Accent", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "AnimBolt", Vector3.new(0.11, 0.20, 0.20), CFrame.new(0, 0.36, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Metal", pal, Enum.PartType.Cylinder)
	addPart(L.sub, "GripBand", Vector3.new(0.16, 0.39, 0.39), CFrame.new(0, -0.14, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Grip", pal, Enum.PartType.Cylinder)

	for i = 0, 3 do
		local ang = math.rad(i * 90 + 45)
		addPart(L.joinery, `CageRib_{i}`, Vector3.new(0.042, 0.44, 0.042), CFrame.new(math.cos(ang) * 0.185, 0, -0.45 + math.sin(ang) * 0.185) * CFrame.Angles(0, -ang, 0), "Metal", pal)
	end
	addPart(L.joinery, "SealRing", Vector3.new(0.05, 0.28, 0.28), CFrame.new(0, 0.20, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Gunmetal", pal, Enum.PartType.Cylinder)

	addPart(L.micro, "MeniscusRing", Vector3.new(0.036, 0.36, 0.36), CFrame.new(0, 0.10, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Accent", pal, Enum.PartType.Cylinder)
	addPart(L.micro, "CapPulse", Vector3.new(0.05, 0.14, 0.14), CFrame.new(0, 0.43, -0.45) * CFrame.Angles(0, 0, math.rad(90)), "Accent", pal, Enum.PartType.Cylinder)
	addPart(L.micro, "DoseBar", Vector3.new(0.04, 0.24, 0.04), CFrame.new(0, 0.0, -0.26), "Accent", pal)
	return { muzzlePos = Vector3.new(0, 0.16, -0.78), charmPos = Vector3.new(0.20, 0.04, -0.45), leftGrip = Vector3.new(-0.24, -0.16, -0.34), rightGrip = Vector3.new(0.14, -0.10, -0.45) }
end

WeaponModelSpecs.ExpansionBuilders = {
	arc_bow = buildArcBow,
	bolt_xbow = buildBoltXbow,
	hybrid_edge = buildHybridEdge,
	nova_rpg = buildNovaRpg,
	lynx_smg = buildLynxSmg,
	prism_rifle = buildPrismRifle,
	solar_stream = buildSolarStream,
	arc_launcher = buildArcLauncher,
	titan_gatling = buildTitanGatling,
	chroma_marker = buildChromaMarker,
	vortex_pulse = buildVortexPulse,
	cryo_carbine = buildCryoCarbine,
	scepter_nova = buildScepterNova,
	twin_darts = buildTwinDarts,
	ember_flare = buildEmberFlare,
	stub_12 = buildStub12,
	vector_spray = buildVectorSpray,
	exo_blaster = buildExoBlaster,
	kinetic_sling = buildKineticSling,
	phase_warper = buildPhaseWarper,
	prism_cannon = buildPrismCannon,
	pulse_gauntlets = buildPulseGauntlets,
	cleave_axe = buildCleaveAxe,
	rev_saw = buildRevSaw,
	holo_trowel = buildHoloTrowel,
	lance_spear = buildLanceSpear,
	quake_maul = buildQuakeMaul,
	shard_edge = buildShardEdge,
	prism_flash = buildPrismFlash,
	cryo_ray = buildCryoRay,
	holo_dome = buildHoloDome,
	bounce_pad = buildBouncePad,
	pulse_satchel = buildPulseSatchel,
	pulse_horn = buildPulseHorn,
	nano_medkit = buildNanoMedkit,
	phase_mine = buildPhaseMine,
	recall_stone = buildRecallStone,
	chaos_dice = buildChaosDice,
	vital_elixir = buildVitalElixir,
} :: { [string]: ExpansionBuilderFn }

-- ============================================================================
-- 12 PHYSICAL 3D WEAPON CHARMS MOUNTED ON `CharmAnchor`
-- ============================================================================

local function makeCharmPart(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Anchored = true
	p.CastShadow = false
	if shape ~= nil then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

function WeaponModelSpecs.BuildCharm(parent: Folder, anchorCf: CFrame, charmId: string?): ()
	if charmId == nil or charmId == "" or charmId == "none" then
		return
	end
	local def = SkinsWrapsConfig.GetCharm(charmId)
	if def.id == "none" or def.shape == "None" then
		return
	end

	local col = Color3.fromRGB(def.colorRgb[1] or 0, def.colorRgb[2] or 229, def.colorRgb[3] or 255)
	local metal = Color3.fromRGB(168, 178, 196)
	local dark = Color3.fromRGB(22, 27, 38)

	-- Swivel mounting rail ring (fixed) + invisible AnimCharm pendulum pivot + hanging bail link
	makeCharmPart(parent, "CharmMountLoop", Vector3.new(0.055, 0.045, 0.045), anchorCf, metal, Enum.Material.Metal, Enum.PartType.Cylinder)
	local pivotCf = anchorCf * CFrame.new(0.025, -0.012, 0)
	local pivot = makeCharmPart(parent, "AnimCharm", Vector3.new(0.02, 0.02, 0.02), pivotCf, metal, Enum.Material.SmoothPlastic)
	pivot.Transparency = 1
	pivot:SetAttribute("CharmPivot", pivotCf)
	pivot:SetAttribute("CharmBaseOffset", anchorCf)

	local dropCf = anchorCf * CFrame.new(0.035, -0.09, 0)
	makeCharmPart(parent, "CharmLink", Vector3.new(0.016, 0.075, 0.016), anchorCf * CFrame.new(0.025, -0.04, 0), metal, Enum.Material.Metal)

	local shape = def.shape
	if shape == "Key" then
		makeCharmPart(parent, "KeyBow", Vector3.new(0.022, 0.075, 0.075), dropCf, col, Enum.Material.Metal, Enum.PartType.Cylinder)
		makeCharmPart(parent, "KeyBlade", Vector3.new(0.018, 0.11, 0.026), dropCf * CFrame.new(0, -0.075, 0), col, Enum.Material.Metal)
		makeCharmPart(parent, "KeyTooth", Vector3.new(0.018, 0.026, 0.045), dropCf * CFrame.new(0, -0.105, -0.022), col, Enum.Material.Neon)
	elseif shape == "Star" then
		makeCharmPart(parent, "StarA", Vector3.new(0.03, 0.12, 0.036), dropCf, col, Enum.Material.Neon)
		makeCharmPart(parent, "StarB", Vector3.new(0.03, 0.036, 0.12), dropCf, col, Enum.Material.Neon)
		makeCharmPart(parent, "StarC", Vector3.new(0.032, 0.09, 0.09), dropCf * CFrame.Angles(math.rad(45), 0, 0), col, Enum.Material.Neon)
	elseif shape == "Cylinder" then
		makeCharmPart(parent, "CellCore", Vector3.new(0.11, 0.065, 0.065), dropCf * CFrame.Angles(0, 0, math.rad(90)), col, Enum.Material.Neon, Enum.PartType.Cylinder)
		makeCharmPart(parent, "CellTop", Vector3.new(0.025, 0.076, 0.076), dropCf * CFrame.new(0, 0.055, 0) * CFrame.Angles(0, 0, math.rad(90)), dark, Enum.Material.Metal, Enum.PartType.Cylinder)
		makeCharmPart(parent, "CellBot", Vector3.new(0.025, 0.076, 0.076), dropCf * CFrame.new(0, -0.055, 0) * CFrame.Angles(0, 0, math.rad(90)), dark, Enum.Material.Metal, Enum.PartType.Cylinder)
	elseif shape == "Gear" then
		makeCharmPart(parent, "GearDisc", Vector3.new(0.028, 0.11, 0.11), dropCf, col, Enum.Material.Metal, Enum.PartType.Cylinder)
		makeCharmPart(parent, "GearToothA", Vector3.new(0.024, 0.14, 0.03), dropCf, col, Enum.Material.Metal)
		makeCharmPart(parent, "GearToothB", Vector3.new(0.024, 0.03, 0.14), dropCf, col, Enum.Material.Metal)
	elseif shape == "Cube" then
		makeCharmPart(parent, "ArenaCube", Vector3.new(0.10, 0.075, 0.11), dropCf, col, Enum.Material.SmoothPlastic)
		makeCharmPart(parent, "ArenaStripe", Vector3.new(0.105, 0.018, 0.018), dropCf * CFrame.new(0, 0.035, 0), Color3.fromRGB(0, 229, 255), Enum.Material.Neon)
	elseif shape == "Disc" then
		makeCharmPart(parent, "CoinDisc", Vector3.new(0.024, 0.115, 0.115), dropCf, col, Enum.Material.Metal, Enum.PartType.Cylinder)
		makeCharmPart(parent, "CoinInner", Vector3.new(0.030, 0.06, 0.024), dropCf, Color3.fromRGB(254, 240, 138), Enum.Material.Neon)
	elseif shape == "Shield" then
		makeCharmPart(parent, "Medallion", Vector3.new(0.028, 0.12, 0.10), dropCf, dark, Enum.Material.Metal)
		makeCharmPart(parent, "MedallionCore", Vector3.new(0.034, 0.085, 0.065), dropCf, col, Enum.Material.Neon)
	elseif shape == "Diamond" then
		makeCharmPart(parent, "Crystal", Vector3.new(0.075, 0.125, 0.075), dropCf * CFrame.Angles(math.rad(16), math.rad(45), 0), col, Enum.Material.Neon)
	elseif shape == "MiniRifle" then
		makeCharmPart(parent, "ChibiRec", Vector3.new(0.032, 0.045, 0.14), dropCf, dark, Enum.Material.Metal)
		makeCharmPart(parent, "ChibiGlow", Vector3.new(0.036, 0.014, 0.10), dropCf * CFrame.new(0, 0.01, -0.01), col, Enum.Material.Neon)
		makeCharmPart(parent, "ChibiMag", Vector3.new(0.024, 0.055, 0.032), dropCf * CFrame.new(0, -0.04, -0.025) * CFrame.Angles(math.rad(18), 0, 0), dark, Enum.Material.Metal)
	elseif shape == "Crown" then
		makeCharmPart(parent, "CrownBase", Vector3.new(0.06, 0.045, 0.11), dropCf * CFrame.new(0, -0.02, 0), col, Enum.Material.Metal)
		for _, pz in { -0.04, 0, 0.04 } do
			makeCharmPart(parent, `CrownProng_{pz}`, Vector3.new(0.05, 0.055, 0.024), dropCf * CFrame.new(0, 0.025, pz), col, Enum.Material.Neon)
		end
	else
		-- Crest (Archnemesis emblem)
		makeCharmPart(parent, "CrestDiamond", Vector3.new(0.034, 0.125, 0.095), dropCf * CFrame.Angles(math.rad(45), 0, 0), col, Enum.Material.Neon)
		makeCharmPart(parent, "CrestFrame", Vector3.new(0.026, 0.145, 0.115), dropCf, Color3.fromRGB(250, 204, 21), Enum.Material.Metal)
	end

	-- Tag all hanging charm parts (excluding fixed rail loop & pivot) into AnimCharm pendulum group
	for _, child in parent:GetChildren() do
		if child:IsA("BasePart") and child.Name ~= "CharmMountLoop" and child.Name ~= "AnimCharm" then
			child:SetAttribute("AnimGroup", "AnimCharm")
		end
	end
end

-- ============================================================================
-- EXACT SIGHT-LINE ADS ANCHORS & RIGHT-SIDE SHELL EJECTION PORTS (ALL 55 WEAPONS)
-- ============================================================================

export type SightEjectSpec = {
	sightPos: Vector3,
	ejectPos: Vector3?,
}

WeaponModelSpecs.SightAndEject = {
	-- 17 Primaries (exact optic lens / iron-sight centerline + right-side ejection port)
	akv_pulse = { sightPos = Vector3.new(0, 0.44, -0.08), ejectPos = Vector3.new(0.14, 0.14, -0.22) },
	burst_vx = { sightPos = Vector3.new(0, 0.56, -0.06), ejectPos = Vector3.new(0.13, 0.16, 0.44) },
	breach_12 = { sightPos = Vector3.new(0, 0.36, 0.18), ejectPos = Vector3.new(0.16, 0.11, -0.22) },
	rail_x50 = { sightPos = Vector3.new(0, 0.44, -0.16), ejectPos = Vector3.new(0.15, 0.12, 0.02) },
	arc_bow = { sightPos = Vector3.new(0.11, 0.20, -0.48), ejectPos = nil },
	bolt_xbow = { sightPos = Vector3.new(0, 0.44, 0.02), ejectPos = nil },
	hybrid_edge = { sightPos = Vector3.new(0, 0.44, -0.06), ejectPos = Vector3.new(0.13, 0.16, -0.18) },
	nova_rpg = { sightPos = Vector3.new(-0.26, 0.24, -0.32), ejectPos = nil },
	lynx_smg = { sightPos = Vector3.new(0, 0.40, -0.10), ejectPos = Vector3.new(0.12, 0.16, -0.18) },
	prism_rifle = { sightPos = Vector3.new(0, 0.43, 0.08), ejectPos = Vector3.new(0.13, 0.14, 0.12) },
	solar_stream = { sightPos = Vector3.new(0, 0.44, -0.12), ejectPos = nil },
	arc_launcher = { sightPos = Vector3.new(0, 0.40, -0.10), ejectPos = Vector3.new(0.16, 0.12, -0.12) },
	titan_gatling = { sightPos = Vector3.new(0, 0.46, 0.10), ejectPos = Vector3.new(0.24, 0.06, 0.22) },
	chroma_marker = { sightPos = Vector3.new(0, 0.34, -0.10), ejectPos = Vector3.new(0.10, 0.14, -0.12) },
	vortex_pulse = { sightPos = Vector3.new(0, 0.38, -0.08), ejectPos = Vector3.new(0.14, 0.14, 0.08) },
	cryo_carbine = { sightPos = Vector3.new(0, 0.36, -0.02), ejectPos = Vector3.new(0.13, 0.14, -0.14) },
	scepter_nova = { sightPos = Vector3.new(0, 0.30, -0.82), ejectPos = nil },
	-- 12 Secondaries
	volt_19 = { sightPos = Vector3.new(0, 0.28, 0.06), ejectPos = Vector3.new(0.11, 0.19, -0.20) },
	uzi_flux = { sightPos = Vector3.new(0, 0.36, -0.46), ejectPos = Vector3.new(0.13, 0.18, -0.18) },
	apex_revolver = { sightPos = Vector3.new(0, 0.31, -0.20), ejectPos = Vector3.new(0.12, 0.10, -0.03) },
	ion_beam = { sightPos = Vector3.new(0, 0.36, -0.04), ejectPos = Vector3.new(0.12, 0.16, -0.08) },
	twin_darts = { sightPos = Vector3.new(0, 0.16, -0.20), ejectPos = nil },
	ember_flare = { sightPos = Vector3.new(0, 0.34, -0.32), ejectPos = Vector3.new(0.11, 0.17, 0.04) },
	stub_12 = { sightPos = Vector3.new(0, 0.26, -0.30), ejectPos = Vector3.new(0.16, 0.15, 0.06) },
	vector_spray = { sightPos = Vector3.new(0, 0.34, -0.06), ejectPos = Vector3.new(0.11, 0.18, -0.14) },
	exo_blaster = { sightPos = Vector3.new(0, 0.34, 0.04), ejectPos = Vector3.new(0.13, 0.16, -0.04) },
	kinetic_sling = { sightPos = Vector3.new(0, 0.50, -0.14), ejectPos = nil },
	phase_warper = { sightPos = Vector3.new(0, 0.42, 0.06), ejectPos = nil },
	prism_cannon = { sightPos = Vector3.new(0, 0.32, -0.24), ejectPos = Vector3.new(0.12, 0.17, 0.02) },
} :: { [string]: SightEjectSpec }

-- ============================================================================
-- STYLIZED HOLO-SPORT FIRST-PERSON ARTICULATED ARMS RIG (ANALYTICAL 2-BONE IK)
-- ============================================================================

local ARM_UPPER_LEN = 1.28
local ARM_FORE_LEN = 1.26

local function safeArmLookAt(fromPos: Vector3, toPos: Vector3, rollRad: number?): CFrame
	local diff = toPos - fromPos
	if diff.Magnitude < 1e-4 then
		return CFrame.new(fromPos)
	end
	local u = diff.Unit
	local upAxis = if math.abs(u.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
	local baseCf = CFrame.lookAt(fromPos, toPos, upAxis)
	if rollRad ~= nil and math.abs(rollRad) > 1e-5 then
		return baseCf * CFrame.Angles(0, 0, rollRad)
	end
	return baseCf
end

local function solveArmChain(
	shoulder: Vector3,
	wrist: Vector3,
	side: number,
	elbowRollRad: number?
): (Vector3, CFrame, CFrame, number, number)
	local toWrist = wrist - shoulder
	local rawDist = toWrist.Magnitude
	local dir = if rawDist > 1e-4 then toWrist / rawDist else Vector3.new(0, 0, -1)
	local minReach = math.abs(ARM_UPPER_LEN - ARM_FORE_LEN) + 0.08
	local maxReach = ARM_UPPER_LEN + ARM_FORE_LEN - 0.04
	local clampedDist = math.clamp(rawDist, minReach, maxReach)
	local effectiveWrist = shoulder + dir * clampedDist

	local cosA = math.clamp(
		(ARM_UPPER_LEN * ARM_UPPER_LEN + clampedDist * clampedDist - ARM_FORE_LEN * ARM_FORE_LEN)
			/ (2 * ARM_UPPER_LEN * clampedDist),
		-1,
		1
	)
	local sinA = math.sqrt(math.max(0, 1 - cosA * cosA))
	local roll = elbowRollRad or (side * math.rad(-14))
	-- Outward & downward elbow pole rolled cleanly so elbows dip below sightline without clipping
	local basePole = Vector3.new(side * 0.78, -0.68, 0.14).Unit
	local rolledPole = (CFrame.Angles(0, 0, roll):VectorToWorldSpace(basePole)).Unit
	local perp = rolledPole - dir * rolledPole:Dot(dir)
	if perp.Magnitude < 1e-4 then
		perp = Vector3.new(side, -1, 0).Unit
	else
		perp = perp.Unit
	end

	local elbow = shoulder + dir * (ARM_UPPER_LEN * cosA) + perp * (ARM_UPPER_LEN * sinA)
	local upperMid = (shoulder + elbow) * 0.5
	local foreMid = (elbow + effectiveWrist) * 0.5
	local upperCf = safeArmLookAt(upperMid, elbow, roll * 0.35)
	local foreCf = safeArmLookAt(foreMid, effectiveWrist, roll * 0.25)
	return effectiveWrist, upperCf, foreCf, (elbow - shoulder).Magnitude, (effectiveWrist - elbow).Magnitude
end

local function setArmPartPose(arms: Folder, name: string, rootCf: CFrame, localCf: CFrame, size: Vector3?): ()
	local inst = arms:FindFirstChild(name)
	if inst ~= nil and inst:IsA("BasePart") then
		if size ~= nil then
			inst.Size = size
		end
		inst:SetAttribute("LocalOffset", localCf)
		inst.CFrame = rootCf * localCf
	end
end

function WeaponModelSpecs.PoseFirstPersonArms(
	arms: Folder,
	rootCf: CFrame,
	leftGripLocal: Vector3,
	rightGripLocal: Vector3,
	pitchRad: number?
): ()
	-- Camera-pitch shoulder pullback prevents shoulders clipping into the near-plane when looking straight up/down
	local pitchPull = -math.abs(math.sin(pitchRad or 0)) * 0.22
	local pullVec = Vector3.new(0, pitchPull * 0.45, pitchPull)
	local sides = {
		{ prefix = "Left", side = -1, shoulder = Vector3.new(-0.88, -0.78, 1.44) + pullVec, grip = leftGripLocal },
		{ prefix = "Right", side = 1, shoulder = Vector3.new(0.86, -0.78, 1.52) + pullVec, grip = rightGripLocal },
	}
	for _, cfg in sides do
		local wristTarget = cfg.grip + Vector3.new(cfg.side * 0.04, -0.02, 0.15)
		local wrist, upperCf, foreCf, upperLen, foreLen = solveArmChain(cfg.shoulder, wristTarget, cfg.side, cfg.side * math.rad(-14))
		local handLook = cfg.grip
		if (handLook - wrist).Magnitude < 0.02 then
			handLook = wrist + Vector3.new(0, 0, -0.15)
		end
		local handCf = safeArmLookAt(cfg.grip, cfg.grip + (handLook - wrist).Unit, 0)
		local cuffCf = foreCf * CFrame.new(0, 0, -(foreLen * 0.5 - 0.14))
		local guardCf = foreCf * CFrame.new(cfg.side * 0.06, 0.08, -0.04)

		setArmPartPose(arms, `{cfg.prefix}UpperArm`, rootCf, upperCf, Vector3.new(0.26, 0.26, upperLen + 0.08))
		setArmPartPose(arms, `{cfg.prefix}Forearm`, rootCf, foreCf, Vector3.new(0.22, 0.22, foreLen + 0.06))
		setArmPartPose(arms, `{cfg.prefix}Hand`, rootCf, handCf, Vector3.new(0.21, 0.19, 0.27))
		setArmPartPose(arms, `{cfg.prefix}WristCuff`, rootCf, cuffCf, Vector3.new(0.245, 0.245, 0.072))
		setArmPartPose(arms, `{cfg.prefix}ArmGuard`, rootCf, guardCf, Vector3.new(0.12, 0.065, math.max(0.30, foreLen * 0.54)))
	end
end

function WeaponModelSpecs.BuildFirstPersonArms(
	model: Model,
	leftGripLocal: Vector3,
	rightGripLocal: Vector3,
	accentColor: Color3?
): Folder
	local existing = model:FindFirstChild("FirstPersonArms")
	if existing ~= nil then
		existing:Destroy()
	end

	local arms = Instance.new("Folder")
	arms.Name = "FirstPersonArms"
	arms.Parent = model

	local accent = accentColor or Color3.fromRGB(0, 229, 255)
	local sleeveCol = Color3.fromRGB(22, 27, 38)
	local forearmCol = Color3.fromRGB(30, 37, 52)
	local gloveCol = Color3.fromRGB(16, 20, 28)
	local guardCol = Color3.fromRGB(109, 120, 140)

	for _, prefix in { "Left", "Right" } do
		makeCharmPart(arms, `{prefix}UpperArm`, Vector3.new(0.26, 0.26, 1.28), CFrame.new(), sleeveCol, Enum.Material.Fabric)
		makeCharmPart(arms, `{prefix}Forearm`, Vector3.new(0.22, 0.22, 1.26), CFrame.new(), forearmCol, Enum.Material.SmoothPlastic)
		makeCharmPart(arms, `{prefix}Hand`, Vector3.new(0.21, 0.19, 0.27), CFrame.new(), gloveCol, Enum.Material.Fabric)
		local cuff = makeCharmPart(arms, `{prefix}WristCuff`, Vector3.new(0.245, 0.245, 0.072), CFrame.new(), accent, Enum.Material.Neon)
		cuff:SetAttribute("ColorRole", "Accent")
		makeCharmPart(arms, `{prefix}ArmGuard`, Vector3.new(0.12, 0.065, 0.68), CFrame.new(), guardCol, Enum.Material.Metal)
	end

	local root = model.PrimaryPart
	local rootCf = if root ~= nil then root.CFrame else CFrame.new()
	WeaponModelSpecs.PoseFirstPersonArms(arms, rootCf, leftGripLocal, rightGripLocal)
	return arms
end

return table.freeze(WeaponModelSpecs)
