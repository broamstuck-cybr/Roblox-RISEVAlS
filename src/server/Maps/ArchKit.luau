--!strict

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

export type PadRef = {
	mode: string,
	teamSize: number,
	isBotDuel: boolean,
	isLtm: boolean,
	isRanked: boolean,
	isArcade: boolean,
	isPveTower: boolean,
	part: BasePart,
	label: TextLabel,
}

export type ArenaRef = {
	id: string,
	folder: Folder,
	teamASpawns: { CFrame },
	teamBSpawns: { CFrame },
	ffaSpawns: { CFrame },
	barriers: { BasePart },
	jumpPads: { BasePart },
	slideRamps: { BasePart },
	canisters: { BasePart },
	explosiveCanisters: { Model },
	hazardFloor: BasePart?,
	iceSurfaces: { BasePart },
	upPortals: { BasePart },
	bounceLavas: { BasePart },
	breakableTiles: { BasePart },
	rotatingParts: { BasePart }?,
	botSpawnPoints: { BasePart }?,
	bossPedestal: BasePart?,
}

export type LeaderboardGuis = {
	wins: SurfaceGui?,
	streak: SurfaceGui?,
	ranked: SurfaceGui?,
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
	leaderboardGuis: LeaderboardGuis,
	lightingEffects: LightingEffectNames,
	trainingZone: BasePart,
	aimTrainerBounds: BasePart,
	aimTrainerScoreLabel: TextLabel,
	seasonalPropsFolder: Folder?,
	tournamentPad: BasePart?,
}

export type ArchLayers = {
	primary: Folder,
	sub: Folder,
	joinery: Folder,
	micro: Folder,
}

local ArchKit = {}

-- Cohesive Holo-Sport Architectural Palette (disciplined tonal shifts, zero flat RGB slop)
ArchKit.COL = table.freeze({
	SLATE = Color3.fromRGB(22, 27, 38),
	SLATE_MID = Color3.fromRGB(36, 44, 60),
	SLATE_DARK = Color3.fromRGB(14, 18, 26),
	OBSIDIAN = Color3.fromRGB(18, 18, 24),
	CONCRETE = Color3.fromRGB(230, 236, 245),
	CONCRETE_MID = Color3.fromRGB(202, 210, 224),
	WARM_CONCRETE = Color3.fromRGB(218, 222, 230),
	MARBLE = Color3.fromRGB(240, 243, 248),
	SANDSTONE = Color3.fromRGB(216, 198, 166),
	SAND_DARK = Color3.fromRGB(182, 162, 126),
	WOOD = Color3.fromRGB(118, 78, 48),
	TITANIUM = Color3.fromRGB(109, 120, 140),
	GLASS = Color3.fromRGB(26, 44, 64),
	ASPHALT = Color3.fromRGB(32, 37, 48),
	WATER = Color3.fromRGB(10, 68, 108),
	POOL_WATER = Color3.fromRGB(14, 145, 196),
	ICE = Color3.fromRGB(196, 232, 250),
	SNOW = Color3.fromRGB(236, 244, 252),
	LAVA = Color3.fromRGB(242, 92, 28),
	CHROMA_GREEN = Color3.fromRGB(24, 184, 112),
	CYAN = Color3.fromRGB(0, 229, 255),
	SKY = Color3.fromRGB(56, 189, 248),
	AMBER = Color3.fromRGB(255, 152, 32),
	GOLD = Color3.fromRGB(255, 200, 32),
	MINT = Color3.fromRGB(54, 242, 154),
	CORAL = Color3.fromRGB(255, 84, 68),
	VIOLET = Color3.fromRGB(139, 92, 246),
})

function ArchKit.CreateLayers(parent: Instance): ArchLayers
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

function ArchKit.MakePart(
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
	if math.min(size.X, size.Y, size.Z) < 0.35 or p.Material == Enum.Material.Neon or not p.CanCollide then
		p.CastShadow = false
	end
	if transparency ~= nil then
		p.Transparency = transparency
	end
	p.Parent = parent
	return p
end

function ArchKit.MakeWedge(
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

function ArchKit.AttachPointLight(parent: BasePart, color: Color3, brightness: number, range: number): PointLight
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

function ArchKit.AttachSurfaceLight(
	parent: BasePart,
	face: Enum.NormalId,
	color: Color3,
	brightness: number,
	range: number
): SurfaceLight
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

function ArchKit.AddSign(adorn: BasePart, text: string, accent: Color3, studsUp: number?): TextLabel
	local bb = Instance.new("BillboardGui")
	bb.Name = "Sign"
	bb.Size = UDim2.fromOffset(230, 68)
	bb.StudsOffset = Vector3.new(0, studsUp or 6.0, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 140

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = ArchKit.COL.SLATE_DARK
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

function ArchKit.AddArchPillar(
	L: ArchLayers,
	name: string,
	basePos: Vector3,
	height: number,
	width: number,
	accent: Color3
)
	ArchKit.MakePart(L.primary, `{name}_Shaft`, Vector3.new(width, height, width), CFrame.new(basePos + Vector3.new(0, height * 0.5, 0)), ArchKit.COL.SLATE, Enum.Material.Concrete)
	ArchKit.MakePart(L.sub, `{name}_Plinth`, Vector3.new(width + 1.4, 1.8, width + 1.4), CFrame.new(basePos + Vector3.new(0, 0.9, 0)), ArchKit.COL.SLATE_MID, Enum.Material.Metal)
	ArchKit.MakePart(L.sub, `{name}_Capital`, Vector3.new(width + 1.6, 1.6, width + 1.6), CFrame.new(basePos + Vector3.new(0, height - 0.8, 0)), ArchKit.COL.CONCRETE_MID, Enum.Material.SmoothPlastic)
	ArchKit.MakePart(L.joinery, `{name}_MidCollar`, Vector3.new(width + 0.5, 0.8, width + 0.5), CFrame.new(basePos + Vector3.new(0, height * 0.52, 0)), ArchKit.COL.TITANIUM, Enum.Material.Metal)
	ArchKit.MakePart(L.micro, `{name}_GlowBand`, Vector3.new(width + 0.3, 0.45, width + 0.3), CFrame.new(basePos + Vector3.new(0, height - 2.35, 0)), accent, Enum.Material.Neon, nil, false)
end

function ArchKit.AddCoverBarricade(L: ArchLayers, name: string, cf: CFrame, size: Vector3, accent: Color3)
	ArchKit.MakePart(L.primary, `{name}_Core`, size, cf, ArchKit.COL.SLATE, Enum.Material.Concrete)
	ArchKit.MakePart(L.sub, `{name}_Curb`, Vector3.new(size.X + 0.6, 0.9, size.Z + 0.6), cf * CFrame.new(0, -size.Y * 0.5 + 0.45, 0), ArchKit.COL.SLATE_DARK, Enum.Material.Metal)
	ArchKit.MakePart(L.sub, `{name}_Cap`, Vector3.new(size.X + 0.35, 0.65, size.Z + 0.35), cf * CFrame.new(0, size.Y * 0.5 + 0.32, 0), ArchKit.COL.CONCRETE, Enum.Material.SmoothPlastic)
	for _, side in { -1, 1 } do
		ArchKit.MakePart(L.joinery, `{name}_Rib{side}`, Vector3.new(0.5, size.Y - 0.8, size.Z + 0.25), cf * CFrame.new(side * (size.X * 0.5 - 0.1), 0, 0), ArchKit.COL.TITANIUM, Enum.Material.Metal)
	end
	ArchKit.MakePart(L.micro, `{name}_NeonRail`, Vector3.new(math.max(0.8, size.X - 0.8), 0.24, size.Z + 0.22), cf * CFrame.new(0, size.Y * 0.5 - 0.25, 0), accent, Enum.Material.Neon, nil, false)
end

function ArchKit.AddSlideRamp(
	L: ArchLayers,
	name: string,
	size: Vector3,
	cf: CFrame,
	accent: Color3,
	outRamps: { BasePart }
)
	local ramp = ArchKit.MakeWedge(L.primary, name, size, cf, ArchKit.COL.CONCRETE_MID, Enum.Material.SmoothPlastic)
	ramp:SetAttribute("RampBoostMultiplier", GameConfig.rampSlideMultiplier or 1.38)
	CollectionService:AddTag(ramp, "SlideRamp")
	table.insert(outRamps, ramp)

	local slopeLen = math.sqrt(size.Y * size.Y + size.Z * size.Z)
	local slopePitch = math.atan2(size.Y, size.Z)
	for _, side in { -1, 1 } do
		local curbX = side * (size.X * 0.5 + 0.45)
		ArchKit.MakeWedge(L.sub, `{name}_Curb{side}`, Vector3.new(0.9, size.Y + 0.5, size.Z), cf * CFrame.new(curbX, 0.25, 0), ArchKit.COL.SLATE_MID, Enum.Material.Metal)
		ArchKit.MakePart(
			L.micro,
			`{name}_GlowRail{side}`,
			Vector3.new(0.25, 0.22, math.max(1, slopeLen - 0.8)),
			cf * CFrame.new(curbX, 0.55, 0) * CFrame.Angles(slopePitch, 0, 0),
			accent,
			Enum.Material.Neon,
			nil,
			false
		)
	end
end

function ArchKit.AddJumpPad(
	L: ArchLayers,
	name: string,
	floorPos: Vector3,
	accent: Color3,
	boost: number,
	outJumpPads: { BasePart }
): BasePart
	ArchKit.MakePart(L.sub, `{name}_Housing`, Vector3.new(9.6, 0.65, 9.6), CFrame.new(floorPos + Vector3.new(0, 0.32, 0)), ArchKit.COL.SLATE, Enum.Material.Metal)
	for _, cx in { -4.4, 4.4 } do
		for _, cz in { -4.4, 4.4 } do
			ArchKit.MakePart(L.joinery, `{name}_Clamp_{cx}_{cz}`, Vector3.new(1.2, 0.85, 1.2), CFrame.new(floorPos + Vector3.new(cx, 0.42, cz)), ArchKit.COL.TITANIUM, Enum.Material.Metal)
		end
	end
	local pad = ArchKit.MakePart(L.micro, name, Vector3.new(7.8, 0.40, 7.8), CFrame.new(floorPos + Vector3.new(0, 0.72, 0)), accent, Enum.Material.Neon)
	pad:SetAttribute("JumpBoost", boost)
	CollectionService:AddTag(pad, "JumpPad")
	ArchKit.AttachPointLight(pad, accent, 1.1, 18)
	table.insert(outJumpPads, pad)
	return pad
end

function ArchKit.AddSupplyCrate(L: ArchLayers, name: string, cf: CFrame, size: Vector3, accent: Color3)
	ArchKit.MakePart(L.primary, `{name}_Body`, size, cf, ArchKit.COL.SLATE_MID, Enum.Material.Metal)
	ArchKit.MakePart(L.sub, `{name}_PanelA`, Vector3.new(math.max(1, size.X - 0.8), math.max(1, size.Y - 1.2), size.Z + 0.25), cf, ArchKit.COL.CONCRETE, Enum.Material.SmoothPlastic, nil, false)
	ArchKit.MakePart(L.sub, `{name}_PanelB`, Vector3.new(size.X + 0.25, math.max(1, size.Y - 1.2), math.max(1, size.Z - 0.8)), cf, ArchKit.COL.CONCRETE, Enum.Material.SmoothPlastic, nil, false)
	ArchKit.MakePart(L.joinery, `{name}_TopRim`, Vector3.new(size.X + 0.35, 0.55, size.Z + 0.35), cf * CFrame.new(0, size.Y * 0.5 - 0.2, 0), ArchKit.COL.TITANIUM, Enum.Material.Metal)
	ArchKit.MakePart(L.micro, `{name}_Latch`, Vector3.new(size.X * 0.45, 0.26, size.Z + 0.38), cf * CFrame.new(0, size.Y * 0.22, 0), accent, Enum.Material.Neon, nil, false)
end

function ArchKit.AddOverheadTruss(L: ArchLayers, name: string, centerPos: Vector3, spanX: number, accent: Color3)
	ArchKit.MakePart(L.joinery, `{name}_BotChord`, Vector3.new(spanX, 1.1, 1.6), CFrame.new(centerPos), ArchKit.COL.SLATE_MID, Enum.Material.Metal, nil, false)
	ArchKit.MakePart(L.joinery, `{name}_TopChord`, Vector3.new(spanX, 1.1, 1.6), CFrame.new(centerPos + Vector3.new(0, 4.0, 0)), ArchKit.COL.TITANIUM, Enum.Material.Metal, nil, false)
	local strutCount = math.max(3, math.floor(spanX / 26))
	for i = 0, strutCount do
		local x = -spanX * 0.46 + (spanX * 0.92) * (i / strutCount)
		ArchKit.MakePart(L.joinery, `{name}_Web_{i}`, Vector3.new(0.8, 4.0, 1.2), CFrame.new(centerPos + Vector3.new(x, 2.0, 0)), ArchKit.COL.TITANIUM, Enum.Material.Metal, nil, false)
	end
	local lamp = ArchKit.MakePart(L.micro, `{name}_LampBar`, Vector3.new(spanX * 0.56, 0.35, 1.0), CFrame.new(centerPos + Vector3.new(0, -0.65, 0)), Color3.fromRGB(238, 246, 255), Enum.Material.Neon, nil, false)
	ArchKit.AttachSurfaceLight(lamp, Enum.NormalId.Bottom, Color3.fromRGB(235, 245, 255), 1.3, 52)
	ArchKit.MakePart(L.micro, `{name}_AccentBar`, Vector3.new(spanX * 0.26, 0.28, 1.85), CFrame.new(centerPos + Vector3.new(0, 4.65, 0)), accent, Enum.Material.Neon, nil, false)
end

function ArchKit.AddExplosiveCanister(
	L: ArchLayers,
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

	local body = Instance.new("Part")
	body.Name = "CanisterCore"
	body.Shape = Enum.PartType.Cylinder
	body.Size = Vector3.new(4.2, 2.6, 2.6)
	body.CFrame = cf * CFrame.Angles(0, 0, math.rad(90))
	body.Color = ArchKit.COL.CORAL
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

	local capTop = ArchKit.MakePart(m, "CapTop", Vector3.new(0.55, 2.95, 2.95), cf * CFrame.new(0, 2.0, 0) * CFrame.Angles(0, 0, math.rad(90)), ArchKit.COL.SLATE, Enum.Material.Metal)
	capTop.Shape = Enum.PartType.Cylinder
	local capBot = ArchKit.MakePart(m, "CapBot", Vector3.new(0.55, 2.95, 2.95), cf * CFrame.new(0, -2.0, 0) * CFrame.Angles(0, 0, math.rad(90)), ArchKit.COL.SLATE, Enum.Material.Metal)
	capBot.Shape = Enum.PartType.Cylinder
	local glow = ArchKit.MakePart(m, "HazardRing", Vector3.new(0.75, 2.82, 2.82), cf * CFrame.Angles(0, 0, math.rad(90)), ArchKit.COL.AMBER, Enum.Material.Neon, nil, false)
	glow.Shape = Enum.PartType.Cylinder
	ArchKit.AttachPointLight(glow, ArchKit.COL.AMBER, 1.1, 14)

	for i = 0, 3 do
		local ang = math.rad(i * 90 + 45)
		ArchKit.MakePart(m, `CageRib_{i}`, Vector3.new(0.28, 4.1, 0.28), cf * CFrame.new(math.cos(ang) * 1.42, 0, math.sin(ang) * 1.42), ArchKit.COL.TITANIUM, Enum.Material.Metal, nil, false)
	end

	m.PrimaryPart = body
	m:SetAttribute("Hp", hp)
	m:SetAttribute("MaxHp", hp)
	m:SetAttribute("Damage", damage)
	m:SetAttribute("Radius", 16)
	CollectionService:AddTag(body, "ExplosiveCanister")
	CollectionService:AddTag(m, "ExplosiveCanister")
	m.Parent = L.sub

	table.insert(outCanisterParts, body)
	table.insert(outCanisterModels, m)
end

function ArchKit.AddIceSurface(L: ArchLayers, name: string, size: Vector3, cf: CFrame, outIce: { BasePart }): BasePart
	local ice = ArchKit.MakePart(L.primary, name, size, cf, ArchKit.COL.ICE, Enum.Material.Ice, 0.12, true)
	ice.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.06, 0.15, 100, 1)
	ice:SetAttribute("IceFriction", 0.06)
	CollectionService:AddTag(ice, "IceSurface")
	table.insert(outIce, ice)
	return ice
end

function ArchKit.AddUpPortal(
	L: ArchLayers,
	name: string,
	floorPos: Vector3,
	targetY: number,
	launchVel: number,
	outPortals: { BasePart }
): BasePart
	ArchKit.MakePart(L.sub, `{name}_Plinth`, Vector3.new(13, 0.9, 13), CFrame.new(floorPos + Vector3.new(0, 0.45, 0)), ArchKit.COL.SLATE, Enum.Material.Metal)
	ArchKit.MakePart(L.joinery, `{name}_RingOuter`, Vector3.new(11.6, 1.2, 11.6), CFrame.new(floorPos + Vector3.new(0, 0.65, 0)), ArchKit.COL.TITANIUM, Enum.Material.Metal, nil, false)
	local portal = ArchKit.MakePart(L.micro, name, Vector3.new(9.6, 0.65, 9.6), CFrame.new(floorPos + Vector3.new(0, 0.95, 0)), ArchKit.COL.VIOLET, Enum.Material.Neon)
	portal:SetAttribute("TargetY", targetY)
	portal:SetAttribute("LaunchVelocity", launchVel)
	CollectionService:AddTag(portal, "UpPortal")
	ArchKit.AttachPointLight(portal, ArchKit.COL.VIOLET, 1.8, 30)
	-- Vertical holographic light beam cue
	ArchKit.MakePart(L.micro, `{name}_Beam`, Vector3.new(4.4, math.max(10, targetY - floorPos.Y), 4.4), CFrame.new(floorPos + Vector3.new(0, (targetY - floorPos.Y) * 0.5, 0)), ArchKit.COL.CYAN, Enum.Material.Neon, 0.78, false)
	table.insert(outPortals, portal)
	return portal
end

function ArchKit.AddBounceLava(
	L: ArchLayers,
	name: string,
	size: Vector3,
	cf: CFrame,
	outLava: { BasePart }
): BasePart
	local lava = ArchKit.MakePart(L.primary, name, size, cf, ArchKit.COL.LAVA, Enum.Material.CrackedLava, nil, true)
	lava:SetAttribute("MinDamage", 10)
	lava:SetAttribute("MaxDamage", 70)
	lava:SetAttribute("BounceVelocity", 68)
	CollectionService:AddTag(lava, "BounceLava")
	table.insert(outLava, lava)
	return lava
end

function ArchKit.AddBreakableTile(
	L: ArchLayers,
	name: string,
	size: Vector3,
	cf: CFrame,
	accent: Color3,
	layerIndex: number,
	outTiles: { BasePart }
): BasePart
	local tile = ArchKit.MakePart(L.primary, name, size, cf, accent, Enum.Material.Neon, 0.14, true)
	tile:SetAttribute("TileHp", 1)
	tile:SetAttribute("LayerIndex", layerIndex)
	tile:SetAttribute("Broken", false)
	CollectionService:AddTag(tile, "BreakableTile")
	table.insert(outTiles, tile)
	return tile
end

function ArchKit.AddHazardWater(L: ArchLayers, name: string, size: Vector3, cf: CFrame): BasePart
	local water = ArchKit.MakePart(L.micro, name, size, cf, ArchKit.COL.WATER, Enum.Material.Glass, 0.18, true)
	water:SetAttribute("InstantEliminate", true)
	CollectionService:AddTag(water, "HazardWater")
	return water
end

function ArchKit.MakeArenaBarrier(L: ArchLayers, name: string, size: Vector3, cf: CFrame, color: Color3): BasePart
	local bar = ArchKit.MakePart(L.micro, name, size, cf, color, Enum.Material.ForceField, 0.42, true)
	CollectionService:AddTag(bar, "ArenaBarrier")
	return bar
end

function ArchKit.MakeTeamSpawns(ox: number, oy: number, oz: number, zDist: number, xSpan: number?): ({ CFrame }, { CFrame })
	local dx = xSpan or 14
	local teamA: { CFrame } = {
		CFrame.new(ox, oy + 4, oz - zDist),
		CFrame.new(ox - dx, oy + 4, oz - zDist),
		CFrame.new(ox + dx, oy + 4, oz - zDist),
		CFrame.new(ox - dx * 2, oy + 4, oz - zDist + 4),
		CFrame.new(ox + dx * 2, oy + 4, oz - zDist + 4),
		CFrame.new(ox, oy + 4, oz - zDist + 6),
	}
	local teamB: { CFrame } = {
		CFrame.new(ox, oy + 4, oz + zDist) * CFrame.Angles(0, math.pi, 0),
		CFrame.new(ox - dx, oy + 4, oz + zDist) * CFrame.Angles(0, math.pi, 0),
		CFrame.new(ox + dx, oy + 4, oz + zDist) * CFrame.Angles(0, math.pi, 0),
		CFrame.new(ox - dx * 2, oy + 4, oz + zDist - 4) * CFrame.Angles(0, math.pi, 0),
		CFrame.new(ox + dx * 2, oy + 4, oz + zDist - 4) * CFrame.Angles(0, math.pi, 0),
		CFrame.new(ox, oy + 4, oz + zDist - 6) * CFrame.Angles(0, math.pi, 0),
	}
	return teamA, teamB
end

function ArchKit.MakeFfaSpawns(ox: number, oy: number, oz: number, rx: number, rz: number): { CFrame }
	return {
		CFrame.new(ox, oy + 4, oz - rz),
		CFrame.new(ox, oy + 4, oz + rz) * CFrame.Angles(0, math.pi, 0),
		CFrame.new(ox - rx, oy + 4, oz) * CFrame.Angles(0, -math.pi * 0.5, 0),
		CFrame.new(ox + rx, oy + 4, oz) * CFrame.Angles(0, math.pi * 0.5, 0),
		CFrame.new(ox - rx * 0.72, oy + 4, oz - rz * 0.72) * CFrame.Angles(0, -math.pi * 0.25, 0),
		CFrame.new(ox + rx * 0.72, oy + 4, oz - rz * 0.72) * CFrame.Angles(0, math.pi * 0.25, 0),
		CFrame.new(ox - rx * 0.72, oy + 4, oz + rz * 0.72) * CFrame.Angles(0, -math.pi * 0.75, 0),
		CFrame.new(ox + rx * 0.72, oy + 4, oz + rz * 0.72) * CFrame.Angles(0, math.pi * 0.75, 0),
	}
end

function ArchKit.AddStandardPerimeter(
	L: ArchLayers,
	ox: number,
	oy: number,
	oz: number,
	sizeX: number,
	sizeZ: number,
	wallH: number,
	colN: Color3,
	colS: Color3
)
	local hx, hz = sizeX * 0.5, sizeZ * 0.5
	ArchKit.MakePart(L.primary, "WallW", Vector3.new(4, wallH, sizeZ + 4), CFrame.new(ox - hx - 2, oy + wallH * 0.5, oz), ArchKit.COL.SLATE, Enum.Material.Concrete)
	ArchKit.MakePart(L.primary, "WallE", Vector3.new(4, wallH, sizeZ + 4), CFrame.new(ox + hx + 2, oy + wallH * 0.5, oz), ArchKit.COL.SLATE, Enum.Material.Concrete)
	ArchKit.MakePart(L.primary, "WallN", Vector3.new(sizeX + 8, wallH, 4), CFrame.new(ox, oy + wallH * 0.5, oz - hz - 2), ArchKit.COL.SLATE, Enum.Material.Concrete)
	ArchKit.MakePart(L.primary, "WallS", Vector3.new(sizeX + 8, wallH, 4), CFrame.new(ox, oy + wallH * 0.5, oz + hz + 2), ArchKit.COL.SLATE, Enum.Material.Concrete)
	ArchKit.MakePart(L.micro, "TrimN", Vector3.new(sizeX - 10, 0.7, 0.8), CFrame.new(ox, oy + wallH * 0.65, oz - hz + 0.4), colN, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(L.micro, "TrimS", Vector3.new(sizeX - 10, 0.7, 0.8), CFrame.new(ox, oy + wallH * 0.65, oz + hz - 0.4), colS, Enum.Material.Neon, nil, false)
	for _, px in { -hx + 2, hx - 2 } do
		for _, pz in { -hz + 2, 0, hz - 2 } do
			local acc = if pz < 0 then colN elseif pz > 0 then colS else ArchKit.COL.SKY
			ArchKit.AddArchPillar(L, `PerimPillar_{px}_{pz}`, Vector3.new(ox + px, oy, oz + pz), wallH + 2, 4.8, acc)
		end
	end
end

function ArchKit.AddRotatingPart(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	pivotCf: CFrame,
	angularSpeed: number,
	outRotating: { BasePart },
	canCollide: boolean?
): BasePart
	local part = ArchKit.MakePart(parent, name, size, cf, color, material, nil, canCollide)
	part:SetAttribute("PivotCFrame", pivotCf)
	part:SetAttribute("LocalOffset", pivotCf:ToObjectSpace(cf))
	part:SetAttribute("AngularSpeed", angularSpeed)
	CollectionService:AddTag(part, "RotatingPart")
	CollectionService:AddTag(part, "RotatingHazard")
	table.insert(outRotating, part)
	return part
end

function ArchKit.AddBotSpawnGate(
	L: ArchLayers,
	name: string,
	basePos: Vector3,
	lookAtPos: Vector3,
	accent: Color3,
	outBotSpawns: { BasePart }
): BasePart
	local facing = CFrame.lookAt(basePos, Vector3.new(lookAtPos.X, basePos.Y, lookAtPos.Z))

	-- 4-Layer Enemy Holo-Bot Portal Gate
	local spawnPad = ArchKit.MakePart(L.sub, name, Vector3.new(10, 0.7, 7), facing * CFrame.new(0, 0.35, 0), ArchKit.COL.SLATE_MID, Enum.Material.Metal)
	spawnPad:SetAttribute("SpawnCFrame", facing * CFrame.new(0, 4.0, -3.5))
	CollectionService:AddTag(spawnPad, "BotSpawnPoint")

	for _, side in { -1, 1 } do
		ArchKit.MakePart(L.primary, `{name}_Pier_{side}`, Vector3.new(2.2, 13.5, 2.6), facing * CFrame.new(side * 5.2, 6.75, 0), ArchKit.COL.SLATE, Enum.Material.Concrete)
		ArchKit.MakePart(L.joinery, `{name}_Clamp_{side}`, Vector3.new(2.6, 1.0, 3.0), facing * CFrame.new(side * 5.2, 1.2, 0), ArchKit.COL.TITANIUM, Enum.Material.Metal)
		ArchKit.MakePart(L.micro, `{name}_Strip_{side}`, Vector3.new(0.28, 10.5, 0.28), facing * CFrame.new(side * 4.0, 6.8, -1.2), accent, Enum.Material.Neon, nil, false)
	end
	ArchKit.MakePart(L.primary, `{name}_Lintel`, Vector3.new(13.2, 2.2, 3.2), facing * CFrame.new(0, 14.2, 0), ArchKit.COL.CONCRETE, Enum.Material.SmoothPlastic)
	local portalField = ArchKit.MakePart(L.micro, `{name}_Field`, Vector3.new(8.2, 12.2, 0.25), facing * CFrame.new(0, 6.8, 0), accent, Enum.Material.ForceField, 0.35, false)
	ArchKit.AttachPointLight(portalField, accent, 1.25, 24)

	table.insert(outBotSpawns, spawnPad)
	return spawnPad
end

return table.freeze(ArchKit)
