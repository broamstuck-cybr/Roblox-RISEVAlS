--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MapRegistry = require(Shared:WaitForChild("MapRegistry"))

local ArchKit = require(script.Parent.ArchKit)

type ArenaRef = ArchKit.ArenaRef
local C = ArchKit.COL

local MapsHard = {}

-- ============================================================================
-- MAP 16: SKY CRANE (RIVALS: CONSTRUCTION — CRANE, SCAFFOLDING & OPEN FALL GAPS)
-- ============================================================================

local function buildSkyCrane(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local jumpPads: { BasePart } = {}
	local slideRamps: { BasePart } = {}

	-- Lethal Void / Drop Hazard below open construction skyscraper deck
	local voidFloor = ArchKit.AddHazardWater(L, "ConstructionDropZone", Vector3.new(260, 2, 280), CFrame.new(ox, oy - 24, oz))

	-- North & South Concrete Spawn Decks linked by Narrow Steel Girder Catwalks (with real fall gaps!)
	ArchKit.MakePart(L.primary, "SpawnSlabN", Vector3.new(136, 4, 48), CFrame.new(ox, oy - 2, oz - 68), C.CONCRETE_MID, Enum.Material.Concrete)
	ArchKit.MakePart(L.primary, "SpawnSlabS", Vector3.new(136, 4, 48), CFrame.new(ox, oy - 2, oz + 68), C.CONCRETE_MID, Enum.Material.Concrete)
	ArchKit.MakePart(L.primary, "CenterSlab", Vector3.new(44, 4, 44), CFrame.new(ox, oy - 2, oz), C.SLATE_MID, Enum.Material.Concrete)

	-- 3 Steel I-Beam Bridges spanning the open gaps
	for _, bx in { -44, 0, 44 } do
		ArchKit.MakePart(L.joinery, `SteelGirder_{bx}`, Vector3.new(12, 2.2, 118), CFrame.new(ox + bx, oy - 1.1, oz), C.AMBER, Enum.Material.Metal)
		ArchKit.MakePart(L.micro, `GirderStripe_{bx}`, Vector3.new(12.4, 0.3, 118), CFrame.new(ox + bx, oy + 0.1, oz), C.SLATE_DARK, Enum.Material.SmoothPlastic, nil, false)
	end

	-- Mirrored L-Shaped Elevated Steel Scaffolding Decks + SlideRamps + JumpPads
	for _, side in { -1, 1 } do
		local sx = ox + side * 56
		ArchKit.MakePart(L.primary, `ScaffoldDeck_{side}`, Vector3.new(28, 2.0, 56), CFrame.new(sx, oy + 14, oz), C.SLATE, Enum.Material.DiamondPlate)
		ArchKit.MakePart(L.micro, `ScaffoldTrim_{side}`, Vector3.new(28.5, 0.4, 56.5), CFrame.new(sx, oy + 15.1, oz), C.AMBER, Enum.Material.Neon, nil, false)
		for _, pz in { -24, 24 } do
			ArchKit.AddArchPillar(L, `ScaffLeg_{side}_{pz}`, Vector3.new(sx, oy - 4, oz + pz), 18, 2.8, C.AMBER)
		end
		ArchKit.AddSlideRamp(L, `ScaffRampN_{side}`, Vector3.new(14, 14.2, 24), CFrame.new(sx, oy + 7.1, oz - 40), C.CYAN, slideRamps)
		ArchKit.AddSlideRamp(L, `ScaffRampS_{side}`, Vector3.new(14, 14.2, 24), CFrame.new(sx, oy + 7.1, oz + 40) * CFrame.Angles(0, math.pi, 0), C.AMBER, slideRamps)
		ArchKit.AddJumpPad(L, `CraneJump_{side}`, Vector3.new(ox + side * 22, oy, oz), C.GOLD, 86, jumpPads)
	end

	-- Iconic Soaring Central Tower Crane suspending a Climbable Mid-Air Cargo Platform!
	ArchKit.AddArchPillar(L, "CraneMast", Vector3.new(ox, oy, oz), 54, 6.2, C.GOLD)
	ArchKit.MakePart(L.joinery, "CraneJib", Vector3.new(110, 4.2, 5.2), CFrame.new(ox, oy + 52, oz), C.AMBER, Enum.Material.Metal, nil, false)
	ArchKit.MakePart(L.joinery, "CraneCable", Vector3.new(0.6, 30, 0.6), CFrame.new(ox, oy + 36, oz), C.TITANIUM, Enum.Material.Metal, nil, false)
	ArchKit.MakePart(L.sub, "SuspendedCargo", Vector3.new(22, 3.0, 22), CFrame.new(ox, oy + 20, oz), C.CONCRETE, Enum.Material.DiamondPlate)
	ArchKit.MakePart(L.micro, "CargoGlow", Vector3.new(22.5, 0.45, 22.5), CFrame.new(ox, oy + 21.7, oz), C.GOLD, Enum.Material.Neon, nil, false)

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(144, 34, 1.5), CFrame.new(ox, oy + 17, oz - 50), C.CYAN)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(144, 34, 1.5), CFrame.new(ox, oy + 17, oz + 50), C.AMBER)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 76, 16)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 50, 70),
		barriers = { barA, barB },
		jumpPads = jumpPads,
		slideRamps = slideRamps,
		canisters = {},
		explosiveCanisters = {},
		hazardFloor = voidFloor,
		iceSurfaces = {},
		upPortals = {},
		bounceLavas = {},
		breakableTiles = {},
	}
end

-- ============================================================================
-- MAP 17: RIFT PRISM (RIVALS: DIMENSION — CENTRAL UP-PORTAL & FLOATING PLATFORMS)
-- ============================================================================

local function buildRiftPrism(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local upPortals: { BasePart } = {}

	local voidFloor = ArchKit.AddHazardWater(L, "DimensionVoid", Vector3.new(260, 2, 280), CFrame.new(ox, oy - 24, oz))

	-- Floating Smoked-Glass & Titanium Symmetrical Spawn Islands + Central UpPortal Hub
	ArchKit.MakePart(L.primary, "SpawnIslandN", Vector3.new(88, 3.2, 42), CFrame.new(ox, oy - 1.6, oz - 66), C.SLATE, Enum.Material.SmoothPlastic)
	ArchKit.MakePart(L.primary, "SpawnIslandS", Vector3.new(88, 3.2, 42), CFrame.new(ox, oy - 1.6, oz + 66), C.SLATE, Enum.Material.SmoothPlastic)
	ArchKit.MakePart(L.primary, "PortalHubDeck", Vector3.new(36, 3.2, 36), CFrame.new(ox, oy - 1.6, oz), C.SLATE_MID, Enum.Material.Metal)
	ArchKit.MakePart(L.micro, "HubRing", Vector3.new(37, 0.45, 37), CFrame.new(ox, oy + 0.1, oz), C.VIOLET, Enum.Material.Neon, nil, false)

	-- Iconic Central UpPortal shooting players +30 studs straight onto Upper Sky-Ring!
	ArchKit.AddUpPortal(L, "CenterUpPortal", Vector3.new(ox, oy, oz), oy + 32, 98, upPortals)

	-- Suspended Upper Sky-Ring Platforms (+28 studs) overlooking the entire Rift!
	for _, side in { -1, 1 } do
		ArchKit.MakePart(L.sub, `UpperRingSide_{side}`, Vector3.new(20, 2.2, 82), CFrame.new(ox + side * 42, oy + 26, oz), C.GLASS, Enum.Material.Glass, 0.25)
		ArchKit.MakePart(L.micro, `UpperTrim_{side}`, Vector3.new(20.6, 0.4, 82.6), CFrame.new(ox + side * 42, oy + 27.2, oz), C.CYAN, Enum.Material.Neon, nil, false)
		-- Lower Translucent Bridges connecting Spawns -> Central Hub -> Flank Floating Islands
		ArchKit.MakePart(L.sub, `GlassBridge_{side}`, Vector3.new(12, 2.0, 56), CFrame.new(ox + side * 24, oy - 1.0, oz - 32), C.GLASS, Enum.Material.Glass, 0.30)
		ArchKit.MakePart(L.sub, `GlassBridgeS_{side}`, Vector3.new(12, 2.0, 56), CFrame.new(ox + side * 24, oy - 1.0, oz + 32), C.GLASS, Enum.Material.Glass, 0.30)
		ArchKit.MakePart(L.primary, `FlankIsland_{side}`, Vector3.new(28, 3.0, 32), CFrame.new(ox + side * 56, oy + 4, oz), C.SLATE, Enum.Material.SmoothPlastic)
		ArchKit.AddUpPortal(L, `FlankUpPortal_{side}`, Vector3.new(ox + side * 56, oy + 5.5, oz), oy + 30, 88, upPortals)
		ArchKit.AddCoverBarricade(L, `PrismShardN_{side}`, CFrame.new(ox + side * 20, oy + 4.0, oz - 54), Vector3.new(12, 8.0, 3.8), C.VIOLET)
		ArchKit.AddCoverBarricade(L, `PrismShardS_{side}`, CFrame.new(ox + side * 20, oy + 4.0, oz + 54), Vector3.new(12, 8.0, 3.8), C.CYAN)
	end

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(96, 36, 1.5), CFrame.new(ox, oy + 18, oz - 46), C.VIOLET)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(96, 36, 1.5), CFrame.new(ox, oy + 18, oz + 46), C.CYAN)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 72, 14)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 48, 66),
		barriers = { barA, barB },
		jumpPads = {},
		slideRamps = {},
		canisters = {},
		explosiveCanisters = {},
		hazardFloor = voidFloor,
		iceSurfaces = {},
		upPortals = upPortals,
		bounceLavas = {},
		breakableTiles = {},
	}
end

-- ============================================================================
-- MAP 18: MAGMA ONYX (RIVALS: ONYX — OBSIDIAN PILLARS OVER BOUNCING LAVA)
-- ============================================================================

local function buildMagmaOnyx(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local bounceLavas: { BasePart } = {}
	local jumpPads: { BasePart } = {}

	-- Glowing Holo-Magma Floor below pillars (10-70 dmg bouncing lava!)
	ArchKit.AddBounceLava(L, "OnyxBounceLava", Vector3.new(172, 3, 192), CFrame.new(ox, oy - 13, oz), bounceLavas)
	ArchKit.AddStandardPerimeter(L, ox, oy - 12, oz, 170, 190, 44, C.CORAL, C.AMBER)

	-- Twin Fortified Obsidian Spawn Platforms + Center Obsidian Pillar Citadel
	ArchKit.MakePart(L.primary, "OnyxSpawnN", Vector3.new(84, 14, 38), CFrame.new(ox, oy - 7, oz - 72), C.OBSIDIAN, Enum.Material.Basalt)
	ArchKit.MakePart(L.primary, "OnyxSpawnS", Vector3.new(84, 14, 38), CFrame.new(ox, oy - 7, oz + 72), C.OBSIDIAN, Enum.Material.Basalt)
	ArchKit.MakePart(L.micro, "OnyxRimN", Vector3.new(84.6, 0.45, 38.6), CFrame.new(ox, oy + 0.1, oz - 72), C.CORAL, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(L.micro, "OnyxRimS", Vector3.new(84.6, 0.45, 38.6), CFrame.new(ox, oy + 0.1, oz + 72), C.AMBER, Enum.Material.Neon, nil, false)

	-- Symmetrical Rising Obsidian Pillars & Narrow Steel Catwalks
	local pillars = {
		{ x = 0, z = 0, sx = 28, sy = 20, sz = 28, acc = C.GOLD },
		{ x = -40, z = -26, sx = 20, sy = 16, sz = 20, acc = C.CORAL },
		{ x = 40, z = -26, sx = 20, sy = 16, sz = 20, acc = C.CORAL },
		{ x = -40, z = 26, sx = 20, sy = 16, sz = 20, acc = C.AMBER },
		{ x = 40, z = 26, sx = 20, sy = 16, sz = 20, acc = C.AMBER },
		{ x = -56, z = 0, sx = 16, sy = 22, sz = 22, acc = C.CORAL },
		{ x = 56, z = 0, sx = 16, sy = 22, sz = 22, acc = C.AMBER },
	}
	for i, pl in pillars do
		local topY = oy - 12 + pl.sy
		ArchKit.MakePart(L.primary, `OnyxPillar_{i}`, Vector3.new(pl.sx, pl.sy, pl.sz), CFrame.new(ox + pl.x, oy - 12 + pl.sy * 0.5, oz + pl.z), C.OBSIDIAN, Enum.Material.Basalt)
		ArchKit.MakePart(L.micro, `OnyxCap_{i}`, Vector3.new(pl.sx + 0.5, 0.4, pl.sz + 0.5), CFrame.new(ox + pl.x, topY + 0.15, oz + pl.z), pl.acc, Enum.Material.Neon, nil, false)
	end

	-- Narrow Steel Catwalks + Rescue JumpPads
	ArchKit.MakePart(L.joinery, "CatwalkCenter", Vector3.new(10, 1.6, 114), CFrame.new(ox, oy + 1.0, oz), C.TITANIUM, Enum.Material.Metal)
	ArchKit.MakePart(L.joinery, "CatwalkCross", Vector3.new(104, 1.6, 10), CFrame.new(ox, oy + 7.2, oz), C.TITANIUM, Enum.Material.Metal)
	ArchKit.AddJumpPad(L, "OnyxJump_NW", Vector3.new(ox - 40, oy + 4, oz - 26), C.CORAL, 82, jumpPads)
	ArchKit.AddJumpPad(L, "OnyxJump_NE", Vector3.new(ox + 40, oy + 4, oz - 26), C.CORAL, 82, jumpPads)
	ArchKit.AddJumpPad(L, "OnyxJump_SW", Vector3.new(ox - 40, oy + 4, oz + 26), C.AMBER, 82, jumpPads)
	ArchKit.AddJumpPad(L, "OnyxJump_SE", Vector3.new(ox + 40, oy + 4, oz + 26), C.AMBER, 82, jumpPads)

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(164, 34, 1.5), CFrame.new(ox, oy + 15, oz - 52), C.CORAL)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(164, 34, 1.5), CFrame.new(ox, oy + 15, oz + 52), C.AMBER)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 76, 14)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 48, 70),
		barriers = { barA, barB },
		jumpPads = jumpPads,
		slideRamps = {},
		canisters = {},
		explosiveCanisters = {},
		hazardFloor = nil,
		iceSurfaces = {},
		upPortals = {},
		bounceLavas = bounceLavas,
		breakableTiles = {},
	}
end

-- ============================================================================
-- DEDICATED LTM ARENA: SPLEEF GRID (3-STORY BREAKABLE HOLO-TILES OVER WATER)
-- ============================================================================

local function buildSpleefGrid(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local breakableTiles: { BasePart } = {}

	local water = ArchKit.AddHazardWater(L, "SpleefHazardWater", Vector3.new(180, 2, 180), CFrame.new(ox, oy - 16, oz))
	ArchKit.AddStandardPerimeter(L, ox, oy - 14, oz, 130, 130, 52, C.CYAN, C.MINT)
	ArchKit.AddOverheadTruss(L, "SpleefTruss", Vector3.new(ox, oy + 42, oz), 128, C.CYAN)

	-- 3 Stacked Layers of 7x7 Crisp Breakable Holo-Tiles (147 BreakableTile parts total!)
	local layerSpecs = {
		{ y = oy + 24, col = C.CYAN },
		{ y = oy + 12, col = C.MINT },
		{ y = oy, col = C.AMBER },
	}
	local tileSize = 15.2
	local spacing = 16.0
	for layerIdx, spec in layerSpecs do
		for r = -3, 3 do
			for c = -3, 3 do
				ArchKit.AddBreakableTile(
					L,
					`SpleefTile_L{layerIdx}_{r}_{c}`,
					Vector3.new(tileSize, 1.4, tileSize),
					CFrame.new(ox + c * spacing, spec.y, oz + r * spacing),
					spec.col,
					layerIdx,
					breakableTiles
				)
			end
		end
	end

	-- Top-Floor Spawns (Y = oy + 28.5 so everyone starts on Layer 1 above all 3 breakable floors!)
	local topY = oy + 25
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, topY, oz, 42, 12)
	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(124, 18, 1.5), CFrame.new(ox, topY + 9, oz - 26), C.CYAN)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(124, 18, 1.5), CFrame.new(ox, topY + 9, oz + 26), C.MINT)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, topY, oz, 40, 40),
		barriers = { barA, barB },
		jumpPads = {},
		slideRamps = {},
		canisters = {},
		explosiveCanisters = {},
		hazardFloor = water,
		iceSurfaces = {},
		upPortals = {},
		bounceLavas = {},
		breakableTiles = breakableTiles,
	}
end

function MapsHard.Build(world: Folder, def: MapRegistry.MapDef): ArenaRef?
	if def.id == "sky_crane" then
		return buildSkyCrane(world, def)
	elseif def.id == "rift_prism" then
		return buildRiftPrism(world, def)
	elseif def.id == "magma_onyx" then
		return buildMagmaOnyx(world, def)
	elseif def.id == "spleef_grid" then
		return buildSpleefGrid(world, def)
	end
	return nil
end

return table.freeze(MapsHard)
