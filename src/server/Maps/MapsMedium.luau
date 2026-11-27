--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MapRegistry = require(Shared:WaitForChild("MapRegistry"))

local ArchKit = require(script.Parent.ArchKit)

type ArenaRef = ArchKit.ArenaRef
type ArchLayers = ArchKit.ArchLayers
local C = ArchKit.COL

local MapsMedium = {}

-- ============================================================================
-- MAP 11: MONO SPIRE (VNG-SAFE HOLO MONOLITH SANCTUARY — GRAVEYARD EQUIV.)
-- ============================================================================

local function buildMonoSpire(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local slideRamps: { BasePart } = {}

	ArchKit.MakePart(L.primary, "SanctuaryFloor", Vector3.new(180, 4, 200), CFrame.new(ox, oy - 2, oz), C.SLATE, Enum.Material.Concrete)
	ArchKit.AddStandardPerimeter(L, ox, oy, oz, 180, 200, 36, C.CYAN, C.VIOLET)

	-- Central Towering Holo-Beacon Spire + Raised Sanctuary Dais
	ArchKit.MakePart(L.sub, "CentralDais", Vector3.new(36, 4, 36), CFrame.new(ox, oy + 2, oz), C.CONCRETE_MID, Enum.Material.Concrete)
	ArchKit.AddArchPillar(L, "CentralSpire", Vector3.new(ox, oy + 4, oz), 30, 7.2, C.CYAN)
	local spireOrb = ArchKit.MakePart(L.micro, "SpireCrystal", Vector3.new(6.5, 6.5, 6.5), CFrame.new(ox, oy + 38, oz), C.CYAN, Enum.Material.Neon)
	spireOrb.Shape = Enum.PartType.Ball
	ArchKit.AttachPointLight(spireOrb, C.CYAN, 1.8, 52)

	-- Symmetrical 2-Story Open Holo-Pavilions on East/West Flanks with SlideRamps
	for _, side in { -1, 1 } do
		local sx = ox + side * 62
		ArchKit.MakePart(L.primary, `PavilionDeck_{side}`, Vector3.new(30, 1.8, 48), CFrame.new(sx, oy + 14, oz), C.CONCRETE, Enum.Material.Concrete)
		ArchKit.MakePart(L.micro, `PavilionTrim_{side}`, Vector3.new(30.5, 0.4, 48.5), CFrame.new(sx, oy + 15.1, oz), C.VIOLET, Enum.Material.Neon, nil, false)
		for _, pz in { -22, 22 } do
			ArchKit.AddArchPillar(L, `PavCol_{side}_{pz}`, Vector3.new(sx - side * 12, oy, oz + pz), 14, 3.0, C.VIOLET)
		end
		ArchKit.AddSlideRamp(L, `PavRampN_{side}`, Vector3.new(16, 14.2, 26), CFrame.new(sx, oy + 7.1, oz - 37), C.CYAN, slideRamps)
		ArchKit.AddSlideRamp(L, `PavRampS_{side}`, Vector3.new(16, 14.2, 26), CFrame.new(sx, oy + 7.1, oz + 37) * CFrame.Angles(0, math.pi, 0), C.VIOLET, slideRamps)
	end

	-- Clean Architectural Obelisk Parkour Cover Lanes (zero skulls/macabre props!)
	for _, oxOff in { -32, 0, 32 } do
		for _, ozOff in { -44, 44 } do
			local acc = if ozOff < 0 then C.CYAN else C.VIOLET
			ArchKit.AddCoverBarricade(L, `Monolith_{oxOff}_{ozOff}`, CFrame.new(ox + oxOff, oy + 4.5, oz + ozOff), Vector3.new(10, 9.0, 4.2), acc)
		end
	end

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(176, 30, 1.5), CFrame.new(ox, oy + 15, oz - 74), C.CYAN)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(176, 30, 1.5), CFrame.new(ox, oy + 15, oz + 74), C.VIOLET)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 86, 16)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 66, 78),
		barriers = { barA, barB },
		jumpPads = {},
		slideRamps = slideRamps,
		canisters = {},
		explosiveCanisters = {},
		hazardFloor = nil,
		iceSurfaces = {},
		upPortals = {},
		bounceLavas = {},
		breakableTiles = {},
	}
end

-- ============================================================================
-- MAP 12: GLACIER BERG (RIVALS: ICEBERG — ICE DECK, COMMS TOWERS, CANISTERS)
-- ============================================================================

local function buildGlacierBerg(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local iceSurfaces: { BasePart } = {}
	local slideRamps: { BasePart } = {}
	local canisterParts: { BasePart } = {}
	local canisterModels: { Model } = {}

	-- Floating Fractured Low-Friction Glacier Deck over Lethal Arctic HazardWater!
	ArchKit.AddIceSurface(L, "MainGlacierDeck", Vector3.new(152, 5, 192), CFrame.new(ox, oy - 2.5, oz), iceSurfaces)
	ArchKit.MakePart(L.sub, "GlacierRimN", Vector3.new(154, 1.4, 2.2), CFrame.new(ox, oy + 0.4, oz - 96), C.SKY, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(L.sub, "GlacierRimS", Vector3.new(154, 1.4, 2.2), CFrame.new(ox, oy + 0.4, oz + 96), C.SKY, Enum.Material.Neon, nil, false)
	local water = ArchKit.AddHazardWater(L, "ArcticWater", Vector3.new(280, 2, 300), CFrame.new(ox, oy - 16, oz))

	-- Twin Brushed-Titanium Polar Comms Sniper Towers + Climb Ramps
	for _, side in { -1, 1 } do
		local tx, tz = ox + side * 48, oz
		ArchKit.MakePart(L.primary, `CommsDeck_{side}`, Vector3.new(24, 1.8, 24), CFrame.new(tx, oy + 16, tz), C.SLATE_MID, Enum.Material.Metal)
		ArchKit.MakePart(L.micro, `CommsTrim_{side}`, Vector3.new(24.6, 0.4, 24.6), CFrame.new(tx, oy + 17.1, tz), C.SKY, Enum.Material.Neon, nil, false)
		for _, cx in { -10, 10 } do
			for _, cz in { -10, 10 } do
				ArchKit.MakePart(L.joinery, `CommsLeg_{side}_{cx}_{cz}`, Vector3.new(2.2, 16, 2.2), CFrame.new(tx + cx, oy + 8, tz + cz), C.TITANIUM, Enum.Material.Metal)
			end
		end
		ArchKit.AddArchPillar(L, `CommsMast_{side}`, Vector3.new(tx, oy + 17, tz), 22, 2.4, C.CYAN)
		ArchKit.AddSlideRamp(L, `CommsRampN_{side}`, Vector3.new(12, 16.2, 24), CFrame.new(tx, oy + 8.1, tz - 24), C.SKY, slideRamps)
		ArchKit.AddSlideRamp(L, `CommsRampS_{side}`, Vector3.new(12, 16.2, 24), CFrame.new(tx, oy + 8.1, tz + 24) * CFrame.Angles(0, math.pi, 0), C.CYAN, slideRamps)
	end

	-- Sculpted Glacial Ridge Cover Walls + 2 Symmetrical ExplosiveCanisters (50 HP -> 75 AoE)
	for _, dir in { -1, 1 } do
		ArchKit.AddCoverBarricade(L, `IceRidgeA_{dir}`, CFrame.new(ox - 18, oy + 4.4, oz + dir * 44), Vector3.new(18, 8.8, 4.5), C.SKY)
		ArchKit.AddCoverBarricade(L, `IceRidgeB_{dir}`, CFrame.new(ox + 18, oy + 4.4, oz + dir * 44), Vector3.new(18, 8.8, 4.5), C.SKY)
	end
	ArchKit.AddCoverBarricade(L, "CenterGlacierShard", CFrame.new(ox, oy + 5.2, oz), Vector3.new(22, 10.4, 10), C.CYAN)
	ArchKit.AddExplosiveCanister(L, "GlacierCanister_N", Vector3.new(ox, oy, oz - 24), 50, 75, canisterParts, canisterModels)
	ArchKit.AddExplosiveCanister(L, "GlacierCanister_S", Vector3.new(ox, oy, oz + 24), 50, 75, canisterParts, canisterModels)

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(150, 32, 1.5), CFrame.new(ox, oy + 16, oz - 70), C.SKY)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(150, 32, 1.5), CFrame.new(ox, oy + 16, oz + 70), C.CYAN)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 84, 15)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 54, 74),
		barriers = { barA, barB },
		jumpPads = {},
		slideRamps = slideRamps,
		canisters = canisterParts,
		explosiveCanisters = canisterModels,
		hazardFloor = water,
		iceSurfaces = iceSurfaces,
		upPortals = {},
		bounceLavas = {},
		breakableTiles = {},
	}
end

-- ============================================================================
-- MAP 13: APEX MUSEUM (RIVALS: MUSEUM — 2-FLOOR MARBLE GALLERY & DISPLAYS)
-- ============================================================================

local function buildApexMuseum(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local slideRamps: { BasePart } = {}

	ArchKit.MakePart(L.primary, "MarbleFloor", Vector3.new(170, 4, 190), CFrame.new(ox, oy - 2, oz), C.MARBLE, Enum.Material.Marble)
	ArchKit.AddStandardPerimeter(L, ox, oy, oz, 170, 190, 36, C.GOLD, C.CYAN)
	ArchKit.AddOverheadTruss(L, "GallerySkylightN", Vector3.new(ox, oy + 34, oz - 38), 168, C.GOLD)
	ArchKit.AddOverheadTruss(L, "GallerySkylightS", Vector3.new(ox, oy + 34, oz + 38), 168, C.CYAN)

	-- Wrap-Around Second-Floor Mezzanine Galleries on East & West + Central Atrium Stair Ramps
	for _, side in { -1, 1 } do
		local mx = ox + side * 62
		ArchKit.MakePart(L.primary, `MezzDeck_{side}`, Vector3.new(42, 2.0, 140), CFrame.new(mx, oy + 14, oz), C.MARBLE, Enum.Material.Marble)
		ArchKit.MakePart(L.sub, `MezzGlassRail_{side}`, Vector3.new(1.0, 3.8, 138), CFrame.new(mx - side * 20.4, oy + 16.9, oz), C.GLASS, Enum.Material.Glass, 0.45)
		ArchKit.MakePart(L.micro, `MezzGoldTrim_{side}`, Vector3.new(1.2, 0.35, 138), CFrame.new(mx - side * 20.4, oy + 18.9, oz), C.GOLD, Enum.Material.Neon, nil, false)
		ArchKit.AddSlideRamp(L, `AtriumRampN_{side}`, Vector3.new(16, 14.2, 26), CFrame.new(mx - side * 12, oy + 7.1, oz - 42), C.GOLD, slideRamps)
		ArchKit.AddSlideRamp(L, `AtriumRampS_{side}`, Vector3.new(16, 14.2, 26), CFrame.new(mx - side * 12, oy + 7.1, oz + 42) * CFrame.Angles(0, math.pi, 0), C.CYAN, slideRamps)
	end

	-- Illuminated Glass Exhibit Plinths housing Floating Geometric Holo-Sculptures
	local exhibits = {
		{ x = 0, z = 0, sx = 18, sz = 18, acc = C.GOLD },
		{ x = -22, z = -34, sx = 12, sz = 10, acc = C.CYAN },
		{ x = 22, z = -34, sx = 12, sz = 10, acc = C.CYAN },
		{ x = -22, z = 34, sx = 12, sz = 10, acc = C.GOLD },
		{ x = 22, z = 34, sx = 12, sz = 10, acc = C.GOLD },
	}
	for i, ex in exhibits do
		ArchKit.MakePart(L.primary, `ExhibitPlinth_{i}`, Vector3.new(ex.sx, 5.5, ex.sz), CFrame.new(ox + ex.x, oy + 2.75, oz + ex.z), C.SLATE, Enum.Material.SmoothPlastic)
		ArchKit.MakePart(L.sub, `ExhibitCase_{i}`, Vector3.new(ex.sx - 1.4, 7.0, ex.sz - 1.4), CFrame.new(ox + ex.x, oy + 9.0, oz + ex.z), C.GLASS, Enum.Material.Glass, 0.55)
		ArchKit.MakePart(L.micro, `ExhibitSculpt_{i}`, Vector3.new(ex.sx * 0.35, 3.6, ex.sz * 0.35), CFrame.new(ox + ex.x, oy + 8.8, oz + ex.z) * CFrame.Angles(math.rad(25), math.rad(45), 0), ex.acc, Enum.Material.Neon, nil, false)
	end

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(166, 30, 1.5), CFrame.new(ox, oy + 15, oz - 68), C.GOLD)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(166, 30, 1.5), CFrame.new(ox, oy + 15, oz + 68), C.CYAN)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 80, 15)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 54, 72),
		barriers = { barA, barB },
		jumpPads = {},
		slideRamps = slideRamps,
		canisters = {},
		explosiveCanisters = {},
		hazardFloor = nil,
		iceSurfaces = {},
		upPortals = {},
		bounceLavas = {},
		breakableTiles = {},
	}
end

-- ============================================================================
-- MAP 14: AQUA SPLASH (RIVALS: SPLASH — FLOATING AQUATIC ARENA & BOUNCERS)
-- ============================================================================

local function buildAquaSplash(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local jumpPads: { BasePart } = {}
	local slideRamps: { BasePart } = {}

	-- Shimmering Non-Lethal Shallow Pool Ring + Bright Floating Sport-Inflatable Main Deck
	ArchKit.MakePart(L.primary, "PoolBasin", Vector3.new(160, 4, 180), CFrame.new(ox, oy - 3.5, oz), C.POOL_WATER, Enum.Material.Glass, 0.20, true)
	ArchKit.MakePart(L.primary, "FloatingDeck", Vector3.new(124, 2.6, 148), CFrame.new(ox, oy - 1.3, oz), C.CONCRETE, Enum.Material.SmoothPlastic)
	ArchKit.MakePart(L.micro, "FloatRim", Vector3.new(126, 0.8, 150), CFrame.new(ox, oy - 0.5, oz), C.CYAN, Enum.Material.Neon, nil, false)
	ArchKit.AddStandardPerimeter(L, ox, oy - 1.5, oz, 160, 180, 28, C.CYAN, C.CORAL)

	-- Central Trampoline JumpPad + 2 Flank JumpPads + 4 Angled Pool-Slide Ramps!
	ArchKit.AddJumpPad(L, "SplashCenterTramp", Vector3.new(ox, oy, oz), C.GOLD, 88, jumpPads)
	ArchKit.AddJumpPad(L, "SplashJumpW", Vector3.new(ox - 46, oy, oz), C.CYAN, 82, jumpPads)
	ArchKit.AddJumpPad(L, "SplashJumpE", Vector3.new(ox + 46, oy, oz), C.CORAL, 82, jumpPads)

	for _, side in { -1, 1 } do
		local sx = ox + side * 34
		ArchKit.MakePart(L.sub, `SlidePlatform_{side}`, Vector3.new(22, 11, 24), CFrame.new(sx, oy + 5.5, oz), C.SKY, Enum.Material.SmoothPlastic)
		ArchKit.AddSlideRamp(L, `WaterSlideN_{side}`, Vector3.new(16, 11.2, 24), CFrame.new(sx, oy + 5.6, oz - 24), C.CYAN, slideRamps)
		ArchKit.AddSlideRamp(L, `WaterSlideS_{side}`, Vector3.new(16, 11.2, 24), CFrame.new(sx, oy + 5.6, oz + 24) * CFrame.Angles(0, math.pi, 0), C.CORAL, slideRamps)
		ArchKit.AddCoverBarricade(L, `PoolFloatN_{side}`, CFrame.new(ox + side * 24, oy + 3.6, oz - 48), Vector3.new(16, 7.2, 4.2), C.CYAN)
		ArchKit.AddCoverBarricade(L, `PoolFloatS_{side}`, CFrame.new(ox + side * 24, oy + 3.6, oz + 48), Vector3.new(16, 7.2, 4.2), C.CORAL)
	end

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(156, 26, 1.5), CFrame.new(ox, oy + 13, oz - 60), C.CYAN)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(156, 26, 1.5), CFrame.new(ox, oy + 13, oz + 60), C.CORAL)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 72, 14)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 50, 66),
		barriers = { barA, barB },
		jumpPads = jumpPads,
		slideRamps = slideRamps,
		canisters = {},
		explosiveCanisters = {},
		hazardFloor = nil,
		iceSurfaces = {},
		upPortals = {},
		bounceLavas = {},
		breakableTiles = {},
	}
end

-- ============================================================================
-- MAP 15: RAIL STATION (RIVALS: STATION + WESTOWN — MAGLEV TRAINS & DEPOTS)
-- ============================================================================

local function addMaglevTrain(L: ArchLayers, name: string, centerPos: Vector3, accent: Color3)
	ArchKit.MakePart(L.primary, `{name}_Body`, Vector3.new(14, 11, 78), CFrame.new(centerPos + Vector3.new(0, 6.2, 0)), C.CONCRETE, Enum.Material.SmoothPlastic)
	ArchKit.MakePart(L.sub, `{name}_Skirt`, Vector3.new(14.5, 2.6, 78.5), CFrame.new(centerPos + Vector3.new(0, 1.8, 0)), C.SLATE, Enum.Material.Metal)
	ArchKit.MakePart(L.sub, `{name}_Windows`, Vector3.new(14.4, 4.0, 66), CFrame.new(centerPos + Vector3.new(0, 7.2, 0)), C.GLASS, Enum.Material.Glass, 0.35, false)
	ArchKit.MakePart(L.micro, `{name}_Stripe`, Vector3.new(14.6, 0.75, 76), CFrame.new(centerPos + Vector3.new(0, 4.4, 0)), accent, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(L.joinery, `{name}_RoofPod`, Vector3.new(7.5, 1.6, 36), CFrame.new(centerPos + Vector3.new(0, 12.4, 0)), C.TITANIUM, Enum.Material.Metal)
end

local function buildRailStation(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local slideRamps: { BasePart } = {}

	ArchKit.MakePart(L.primary, "StationConcourse", Vector3.new(180, 4, 210), CFrame.new(ox, oy - 2, oz), C.SLATE_MID, Enum.Material.Concrete)
	ArchKit.AddStandardPerimeter(L, ox, oy, oz, 180, 210, 38, C.CYAN, C.AMBER)
	ArchKit.AddOverheadTruss(L, "StationCanopyN", Vector3.new(ox, oy + 36, oz - 42), 178, C.CYAN)
	ArchKit.AddOverheadTruss(L, "StationCanopyS", Vector3.new(ox, oy + 36, oz + 42), 178, C.AMBER)

	-- Twin Parallel Maglev Express Trains with Climbable Rooftops + Central Crossing Overpass
	addMaglevTrain(L, "MaglevW", Vector3.new(ox - 22, oy, oz - 8), C.CYAN)
	addMaglevTrain(L, "MaglevE", Vector3.new(ox + 22, oy, oz + 8), C.AMBER)
	ArchKit.MakePart(L.sub, "Footbridge", Vector3.new(112, 2.0, 16), CFrame.new(ox, oy + 14.5, oz), C.CONCRETE_MID, Enum.Material.Concrete)
	ArchKit.MakePart(L.micro, "FootbridgeRail", Vector3.new(112, 0.45, 16.5), CFrame.new(ox, oy + 15.6, oz), C.GOLD, Enum.Material.Neon, nil, false)

	-- Twin 2-Story Frontier-Modern Depot Buildings on East & West Platforms + SlideRamps
	for _, side in { -1, 1 } do
		local dx = ox + side * 66
		local acc = if side < 0 then C.CYAN else C.AMBER
		ArchKit.MakePart(L.primary, `DepotDeck_{side}`, Vector3.new(34, 14, 72), CFrame.new(dx, oy + 7, oz), C.WARM_CONCRETE, Enum.Material.Concrete)
		ArchKit.MakePart(L.sub, `DepotParapet_{side}`, Vector3.new(1.8, 3.6, 68), CFrame.new(dx - side * 16, oy + 15.8, oz), C.SLATE, Enum.Material.Metal)
		ArchKit.AddSlideRamp(L, `DepotRampN_{side}`, Vector3.new(18, 14.2, 26), CFrame.new(dx, oy + 7.1, oz - 49), C.CYAN, slideRamps)
		ArchKit.AddSlideRamp(L, `DepotRampS_{side}`, Vector3.new(18, 14.2, 26), CFrame.new(dx, oy + 7.1, oz + 49) * CFrame.Angles(0, math.pi, 0), C.AMBER, slideRamps)
		ArchKit.AddCoverBarricade(L, `TicketBoothN_{side}`, CFrame.new(ox + side * 44, oy + 4.0, oz - 68), Vector3.new(14, 8.0, 4.2), acc)
		ArchKit.AddCoverBarricade(L, `TicketBoothS_{side}`, CFrame.new(ox + side * 44, oy + 4.0, oz + 68), Vector3.new(14, 8.0, 4.2), acc)
	end

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(176, 32, 1.5), CFrame.new(ox, oy + 16, oz - 78), C.CYAN)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(176, 32, 1.5), CFrame.new(ox, oy + 16, oz + 78), C.AMBER)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 92, 16)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 62, 82),
		barriers = { barA, barB },
		jumpPads = {},
		slideRamps = slideRamps,
		canisters = {},
		explosiveCanisters = {},
		hazardFloor = nil,
		iceSurfaces = {},
		upPortals = {},
		bounceLavas = {},
		breakableTiles = {},
	}
end

function MapsMedium.Build(world: Folder, def: MapRegistry.MapDef): ArenaRef?
	if def.id == "mono_spire" then
		return buildMonoSpire(world, def)
	elseif def.id == "glacier_berg" then
		return buildGlacierBerg(world, def)
	elseif def.id == "apex_museum" then
		return buildApexMuseum(world, def)
	elseif def.id == "aqua_splash" then
		return buildAquaSplash(world, def)
	elseif def.id == "rail_station" then
		return buildRailStation(world, def)
	end
	return nil
end

return table.freeze(MapsMedium)
