--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MapRegistry = require(Shared:WaitForChild("MapRegistry"))

local ArchKit = require(script.Parent.ArchKit)

type ArenaRef = ArchKit.ArenaRef
local C = ArchKit.COL

local MapsBigAndExp = {}

-- ============================================================================
-- BIG MAP 1 (ARENA #20): BIG SKY COURT (240x280 — EXPANDED HOLO-COURT 5v5)
-- ============================================================================

local function buildBigSkyCourt(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local sx, sz = def.sizeX, def.sizeZ
	local jumpPads: { BasePart } = {}
	local slideRamps: { BasePart } = {}

	ArchKit.MakePart(L.primary, "CourtDeck", Vector3.new(sx, 4, sz), CFrame.new(ox, oy - 2, oz), C.CONCRETE, Enum.Material.Concrete)
	ArchKit.MakePart(L.sub, "CenterPanel", Vector3.new(112, 0.28, 120), CFrame.new(ox, oy + 0.14, oz), C.CONCRETE_MID, Enum.Material.SmoothPlastic, nil, false)
	ArchKit.MakePart(L.micro, "CenterLine", Vector3.new(sx - 24, 0.10, 1.2), CFrame.new(ox, oy + 0.30, oz), C.SKY, Enum.Material.Neon, nil, false)
	ArchKit.AddStandardPerimeter(L, ox, oy, oz, sx, sz, 28, C.CYAN, C.AMBER)

	-- Elevated West/East Spectator Catwalks (+12 studs) with 4 Flank Slide Ramps & 2 Jump Pads
	for _, side in { -1, 1 } do
		local cx = ox + side * 96
		ArchKit.MakePart(L.primary, `SideCatwalk_{side}`, Vector3.new(28, 2.4, 150), CFrame.new(cx, oy + 12, oz), C.SLATE_MID, Enum.Material.Concrete)
		ArchKit.MakePart(L.micro, `CatwalkRail_{side}`, Vector3.new(0.28, 0.28, 146), CFrame.new(cx - side * 13.5, oy + 13.4, oz), C.CYAN, Enum.Material.Neon, nil, false)
		for _, pz in { -60, 0, 60 } do
			ArchKit.AddArchPillar(L, `CatwalkCol_{side}_{pz}`, Vector3.new(cx, oy, oz + pz), 12, 3.6, C.SKY)
		end
		ArchKit.AddSlideRamp(L, `CatwalkRampN_{side}`, Vector3.new(18, 12.2, 26), CFrame.new(cx, oy + 6.1, oz - 88), C.CYAN, slideRamps)
		ArchKit.AddSlideRamp(L, `CatwalkRampS_{side}`, Vector3.new(18, 12.2, 26), CFrame.new(cx, oy + 6.1, oz + 88) * CFrame.Angles(0, math.pi, 0), C.AMBER, slideRamps)
		ArchKit.AddJumpPad(L, `CourtJump_{side}`, Vector3.new(ox + side * 66, oy, oz), C.MINT, 84, jumpPads)
	end

	-- Dual Mid-Court Raised Cover Monolith Decks + Mirrored Flank Barricades
	for _, side in { -1, 1 } do
		ArchKit.MakePart(L.sub, `MidDeck_{side}`, Vector3.new(34, 4.0, 44), CFrame.new(ox + side * 34, oy + 2.0, oz), C.SLATE, Enum.Material.SmoothPlastic)
		ArchKit.MakePart(L.micro, `MidDeckTrim_{side}`, Vector3.new(34.6, 0.26, 44.6), CFrame.new(ox + side * 34, oy + 4.15, oz), C.SKY, Enum.Material.Neon, nil, false)
		ArchKit.AddCoverBarricade(L, `MidShield_{side}`, CFrame.new(ox + side * 34, oy + 7.5, oz), Vector3.new(16, 7.0, 4.0), C.CYAN)
	end
	for _, tz in { -1, 1 } do
		local acc = if tz < 0 then C.CYAN else C.AMBER
		ArchKit.AddCoverBarricade(L, `LaneCoverCenter_{tz}`, CFrame.new(ox, oy + 4.2, oz + tz * 58), Vector3.new(26, 8.4, 4.2), acc)
		for _, lx in { -54, 54 } do
			ArchKit.AddCoverBarricade(L, `LaneCoverFlank_{tz}_{lx}`, CFrame.new(ox + lx, oy + 4.0, oz + tz * 76), Vector3.new(18, 8.0, 4.0), acc)
			ArchKit.AddSupplyCrate(L, `CourtCrate_{tz}_{lx}`, CFrame.new(ox + lx * 0.65, oy + 3.2, oz + tz * 34), Vector3.new(7.5, 6.4, 7.5), acc)
		end
	end

	-- Overhead Architectural Arena Trusses
	for _, tz in { -72, 0, 72 } do
		ArchKit.AddOverheadTruss(L, `BigCourtTruss_{tz}`, Vector3.new(ox, oy + 30, oz + tz), sx - 16, if tz < 0 then C.CYAN else C.AMBER)
	end

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(sx - 8, 30, 1.5), CFrame.new(ox, oy + 15, oz - 96), C.CYAN)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(sx - 8, 30, 1.5), CFrame.new(ox, oy + 15, oz + 96), C.AMBER)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 118, 22)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 84, 108),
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
-- BIG MAP 2 (ARENA #21): BIG NEON BLOCKS (240x260 — 5-LANE CQB HOLO-MAZE)
-- ============================================================================

local function buildBigNeonBlocks(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local sx, sz = def.sizeX, def.sizeZ
	local jumpPads: { BasePart } = {}

	ArchKit.MakePart(L.primary, "MazeDeck", Vector3.new(sx, 4, sz), CFrame.new(ox, oy - 2, oz), C.SLATE_DARK, Enum.Material.Concrete)
	ArchKit.AddStandardPerimeter(L, ox, oy, oz, sx, sz, 26, C.MINT, C.CORAL)

	-- 5-Lane Mirrored Partition Walls + Luminous Floor Wayfinding Strips
	for _, lx in { -80, -40, 0, 40, 80 } do
		ArchKit.MakePart(L.micro, `LaneGlow_{lx}`, Vector3.new(0.28, 0.12, sz - 44), CFrame.new(ox + lx, oy + 0.06, oz), if lx == 0 then C.GOLD else C.CYAN, Enum.Material.Neon, nil, false)
	end
	for _, mx in { -60, 60 } do
		for _, mz in { -54, 54 } do
			ArchKit.AddCoverBarricade(L, `MazeWall_{mx}_{mz}`, CFrame.new(ox + mx, oy + 6.0, oz + mz), Vector3.new(26, 12, 4.5), if mz < 0 then C.MINT else C.CORAL)
		end
		ArchKit.AddCoverBarricade(L, `MidDivider_{mx}`, CFrame.new(ox + mx, oy + 6.0, oz), Vector3.new(5.0, 12, 34), C.SKY)
	end

	-- 4 Corner 2-Story Ambush Box Rooms + Elevated Cross-Partition Walkways (+12 studs)
	for _, cx in { -86, 86 } do
		for _, cz in { -78, 78 } do
			local acc = if cz < 0 then C.MINT else C.CORAL
			ArchKit.MakePart(L.primary, `AmbushRoof_{cx}_{cz}`, Vector3.new(36, 2.2, 36), CFrame.new(ox + cx, oy + 12, oz + cz), C.SLATE_MID, Enum.Material.Metal)
			ArchKit.MakePart(L.micro, `AmbushTrim_{cx}_{cz}`, Vector3.new(36.6, 0.28, 36.6), CFrame.new(ox + cx, oy + 13.2, oz + cz), acc, Enum.Material.Neon, nil, false)
			ArchKit.AddArchPillar(L, `AmbushPost_{cx}_{cz}`, Vector3.new(ox + cx - (if cx > 0 then 16 else -16), oy, oz + cz - (if cz > 0 then 16 else -16)), 12, 3.0, acc)
			ArchKit.AddJumpPad(L, `CornerJump_{cx}_{cz}`, Vector3.new(ox + cx * 0.65, oy, oz + cz), acc, 84, jumpPads)
		end
	end
	ArchKit.MakePart(L.sub, "CrossWalkX", Vector3.new(172, 2.0, 14), CFrame.new(ox, oy + 12, oz), C.SLATE_MID, Enum.Material.DiamondPlate)
	ArchKit.MakePart(L.sub, "CrossWalkZ", Vector3.new(14, 2.0, 156), CFrame.new(ox, oy + 12, oz), C.SLATE_MID, Enum.Material.DiamondPlate)
	ArchKit.MakePart(L.micro, "CrossHubGlow", Vector3.new(18, 0.24, 18), CFrame.new(ox, oy + 13.15, oz), C.GOLD, Enum.Material.Neon, nil, false)

	-- 2 Central Flank JumpPads + Modular Crate Clusters
	for _, side in { -1, 1 } do
		ArchKit.AddJumpPad(L, `MidJump_{side}`, Vector3.new(ox + side * 24, oy, oz), C.GOLD, 84, jumpPads)
		ArchKit.AddSupplyCrate(L, `MidCrate_{side}`, CFrame.new(ox + side * 26, oy + 3.5, oz + side * 34), Vector3.new(9, 7, 9), C.CYAN)
		ArchKit.AddSupplyCrate(L, `MidCrateOpp_{side}`, CFrame.new(ox + side * 26, oy + 3.5, oz - side * 34), Vector3.new(9, 7, 9), C.CORAL)
	end

	ArchKit.AddOverheadTruss(L, "MazeTrussN", Vector3.new(ox, oy + 28, oz - 56), sx - 20, C.MINT)
	ArchKit.AddOverheadTruss(L, "MazeTrussS", Vector3.new(ox, oy + 28, oz + 56), sx - 20, C.CORAL)

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(sx - 8, 28, 1.5), CFrame.new(ox, oy + 14, oz - 92), C.MINT)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(sx - 8, 28, 1.5), CFrame.new(ox, oy + 14, oz + 92), C.CORAL)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 112, 22)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 84, 98),
		barriers = { barA, barB },
		jumpPads = jumpPads,
		slideRamps = {},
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
-- BIG MAP 3 (ARENA #22): BIG CROSS PLAZA (280x280 — 4 QUADRANTS & 2-TIER CITADEL)
-- ============================================================================

local function buildBigCrossPlaza(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local sx, sz = def.sizeX, def.sizeZ
	local jumpPads: { BasePart } = {}
	local slideRamps: { BasePart } = {}

	ArchKit.MakePart(L.primary, "PlazaBase", Vector3.new(sx, 4, sz), CFrame.new(ox, oy - 2, oz), C.WARM_CONCRETE, Enum.Material.Concrete)
	ArchKit.AddStandardPerimeter(L, ox, oy, oz, sx, sz, 32, C.CYAN, C.GOLD)

	-- Central 2-Tier Nexus Citadel (+12 Mid Deck, +24 Crown Overlook)
	ArchKit.MakePart(L.primary, "CitadelTier1", Vector3.new(46, 12, 46), CFrame.new(ox, oy + 6, oz), C.SLATE, Enum.Material.Concrete)
	ArchKit.MakePart(L.micro, "CitadelTrim1", Vector3.new(46.8, 0.28, 46.8), CFrame.new(ox, oy + 12.15, oz), C.GOLD, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(L.sub, "CitadelTier2", Vector3.new(26, 2.4, 26), CFrame.new(ox, oy + 24, oz), C.CONCRETE, Enum.Material.SmoothPlastic)
	ArchKit.MakePart(L.micro, "CitadelTrim2", Vector3.new(26.8, 0.28, 26.8), CFrame.new(ox, oy + 25.3, oz), C.CYAN, Enum.Material.Neon, nil, false)
	for _, px in { -11, 11 } do
		for _, pz in { -11, 11 } do
			ArchKit.AddArchPillar(L, `CitadelCol_{px}_{pz}`, Vector3.new(ox + px, oy + 12, oz + pz), 12, 2.6, C.GOLD)
		end
	end

	-- 4 Mega Elevated Quadrants (+12 studs) + 8 JumpPads + 4 Diagonal SlideRamps + Dual Sky-Bridges
	for _, qx in { -1, 1 } do
		for _, qz in { -1, 1 } do
			local acc = if qz < 0 then C.CYAN else C.GOLD
			local cx = ox + qx * 86
			local cz = oz + qz * 86
			ArchKit.MakePart(L.primary, `MegaQuad_{qx}_{qz}`, Vector3.new(72, 12, 72), CFrame.new(cx, oy + 6, cz), C.SLATE_MID, Enum.Material.Concrete)
			ArchKit.MakePart(L.micro, `QuadTrim_{qx}_{qz}`, Vector3.new(72.6, 0.28, 72.6), CFrame.new(cx, oy + 12.15, cz), acc, Enum.Material.Neon, nil, false)
			ArchKit.AddCoverBarricade(L, `QuadCover_{qx}_{qz}`, CFrame.new(cx - qx * 16, oy + 15.6, cz - qz * 16), Vector3.new(18, 7.2, 3.8), acc)

			-- Outer corner JumpPad + Inner Citadel-launch JumpPad (= 8 JumpPads total)
			ArchKit.AddJumpPad(L, `OuterJump_{qx}_{qz}`, Vector3.new(ox + qx * 124, oy, oz + qz * 124), acc, 88, jumpPads)
			ArchKit.AddJumpPad(L, `InnerJump_{qx}_{qz}`, Vector3.new(ox + qx * 36, oy, oz + qz * 36), C.MINT, 94, jumpPads)

			-- 4 Diagonal SlideRamps sweeping up to the 4 Mega Quadrants
			local rampCf = CFrame.new(ox + qx * 46, oy + 6.1, oz + qz * 68)
				* CFrame.Angles(0, if qz < 0 then 0 else math.pi, 0)
			ArchKit.AddSlideRamp(L, `QuadRamp_{qx}_{qz}`, Vector3.new(16, 12.2, 26), rampCf, acc, slideRamps)
		end
	end

	-- Sky-Bridge Ring linking all 4 Quadrants around the Citadel at Y = +12
	for _, side in { -1, 1 } do
		ArchKit.MakePart(L.sub, `SkyBridgeZ_{side}`, Vector3.new(18, 2.2, 104), CFrame.new(ox + side * 86, oy + 11, oz), C.CONCRETE, Enum.Material.SmoothPlastic)
		ArchKit.MakePart(L.sub, `SkyBridgeX_{side}`, Vector3.new(104, 2.2, 18), CFrame.new(ox, oy + 11, oz + side * 86), C.CONCRETE, Enum.Material.SmoothPlastic)
	end

	ArchKit.AddOverheadTruss(L, "CrossTrussN", Vector3.new(ox, oy + 34, oz - 68), sx - 24, C.CYAN)
	ArchKit.AddOverheadTruss(L, "CrossTrussS", Vector3.new(ox, oy + 34, oz + 68), sx - 24, C.GOLD)

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(sx - 8, 34, 1.5), CFrame.new(ox, oy + 17, oz - 104), C.CYAN)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(sx - 8, 34, 1.5), CFrame.new(ox, oy + 17, oz + 104), C.GOLD)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 122, 24)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 100, 100),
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
-- BIG MAP 4 (ARENA #23): BIG MONO SPIRE (260x280 — VNG-SAFE HOLO MONOLITH)
-- ============================================================================

local function buildBigMonoSpire(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local sx, sz = def.sizeX, def.sizeZ
	local slideRamps: { BasePart } = {}

	ArchKit.MakePart(L.primary, "MonoDeck", Vector3.new(sx, 4, sz), CFrame.new(ox, oy - 2, oz), C.SLATE_DARK, Enum.Material.Granite)
	ArchKit.AddStandardPerimeter(L, ox, oy, oz, sx, sz, 30, C.VIOLET, C.SKY)

	-- Grand 2-Story Central Holo-Pavilion (+14 studs) with Playable Underpass Transit Tunnel Underneath!
	ArchKit.MakePart(L.primary, "PavilionDeck", Vector3.new(76, 2.6, 56), CFrame.new(ox, oy + 14, oz), C.SLATE, Enum.Material.Concrete)
	ArchKit.MakePart(L.micro, "PavilionTrim", Vector3.new(76.8, 0.28, 56.8), CFrame.new(ox, oy + 15.4, oz), C.VIOLET, Enum.Material.Neon, nil, false)
	for _, px in { -34, 34 } do
		for _, pz in { -24, 24 } do
			ArchKit.AddArchPillar(L, `PavCol_{px}_{pz}`, Vector3.new(ox + px, oy, oz + pz), 14, 4.2, C.VIOLET)
		end
	end
	-- Central Beacon Spire Crown rising through Pavilion
	ArchKit.AddArchPillar(L, "GrandBeaconSpire", Vector3.new(ox, oy + 15, oz), 28, 6.4, C.CYAN)
	local spireCrown = ArchKit.MakePart(L.micro, "SpireCrystal", Vector3.new(5.5, 8.5, 5.5), CFrame.new(ox, oy + 46, oz) * CFrame.Angles(0, math.rad(45), 0), C.VIOLET, Enum.Material.Neon, 0.15, false)
	ArchKit.AttachPointLight(spireCrown, C.VIOLET, 1.8, 56)

	-- 4 Flank Slide Ramps sweeping up onto the 2-Story Pavilion + Underpass Cover Walls
	for _, side in { -1, 1 } do
		ArchKit.AddSlideRamp(L, `PavRampN_{side}`, Vector3.new(18, 14.2, 28), CFrame.new(ox + side * 26, oy + 7.1, oz - 42), C.VIOLET, slideRamps)
		ArchKit.AddSlideRamp(L, `PavRampS_{side}`, Vector3.new(18, 14.2, 28), CFrame.new(ox + side * 26, oy + 7.1, oz + 42) * CFrame.Angles(0, math.pi, 0), C.SKY, slideRamps)
		ArchKit.AddCoverBarricade(L, `UnderpassCover_{side}`, CFrame.new(ox + side * 14, oy + 3.8, oz), Vector3.new(4.2, 7.6, 20), C.CYAN)
	end

	-- Twin Mirrored Obelisk Courtyards (100% VNG-safe geometric Holo-Monoliths!)
	for _, sideZ in { -1, 1 } do
		local acc = if sideZ < 0 then C.VIOLET else C.SKY
		for _, oxOff in { -86, -42, 42, 86 } do
			ArchKit.AddArchPillar(L, `CourtyardObelisk_{sideZ}_{oxOff}`, Vector3.new(ox + oxOff, oy, oz + sideZ * 78), 16, 4.4, acc)
		end
		ArchKit.AddCoverBarricade(L, `CourtMonolith_{sideZ}`, CFrame.new(ox, oy + 4.4, oz + sideZ * 88), Vector3.new(28, 8.8, 4.4), acc)
		ArchKit.AddCoverBarricade(L, `FlankMonolithW_{sideZ}`, CFrame.new(ox - 84, oy + 4.2, oz + sideZ * 40), Vector3.new(20, 8.4, 4.0), acc)
		ArchKit.AddCoverBarricade(L, `FlankMonolithE_{sideZ}`, CFrame.new(ox + 84, oy + 4.2, oz + sideZ * 40), Vector3.new(20, 8.4, 4.0), acc)
	end

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(sx - 8, 32, 1.5), CFrame.new(ox, oy + 16, oz - 102), C.VIOLET)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(sx - 8, 32, 1.5), CFrame.new(ox, oy + 16, oz + 102), C.SKY)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 120, 22)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 92, 104),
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
-- BIG MAP 5 (ARENA #24): BIG MAGMA ONYX (260x280 — CALDERA & BOUNCE LAVA)
-- ============================================================================

local function buildBigMagmaOnyx(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local sx, sz = def.sizeX, def.sizeZ
	local jumpPads: { BasePart } = {}
	local bounceLavas: { BasePart } = {}

	-- Sunken Bouncing Holo-Magma Caldera Floor (10-70 dmg + 68 bounce launch!)
	ArchKit.AddBounceLava(L, "BigMagmaCaldera", Vector3.new(sx - 8, 2.0, sz - 8), CFrame.new(ox, oy - 6.0, oz), bounceLavas)
	ArchKit.AddStandardPerimeter(L, ox, oy - 6, oz, sx, sz, 36, C.AMBER, C.CORAL)

	-- North & South Obsidian Spawn Plateaus + Central Obsidian Citadel Platform
	ArchKit.MakePart(L.primary, "OnyxSpawnN", Vector3.new(176, 6.4, 56), CFrame.new(ox, oy - 3.2, oz - 104), C.OBSIDIAN, Enum.Material.Granite)
	ArchKit.MakePart(L.primary, "OnyxSpawnS", Vector3.new(176, 6.4, 56), CFrame.new(ox, oy - 3.2, oz + 104), C.OBSIDIAN, Enum.Material.Granite)
	ArchKit.MakePart(L.primary, "OnyxCenterDeck", Vector3.new(64, 8.4, 64), CFrame.new(ox, oy - 2.2, oz), C.OBSIDIAN, Enum.Material.Granite)
	ArchKit.MakePart(L.micro, "OnyxCenterVein", Vector3.new(64.8, 0.28, 64.8), CFrame.new(ox, oy + 2.15, oz), C.AMBER, Enum.Material.Neon, nil, false)
	ArchKit.AddArchPillar(L, "OnyxSpireCore", Vector3.new(ox, oy + 2.0, oz), 26, 7.2, C.AMBER)

	-- Multi-Pillar Obsidian Stepping Islands + High-Tension Steel Catwalks + 4 JumpPads
	for _, side in { -1, 1 } do
		ArchKit.MakePart(L.primary, `OnyxFlankIsland_{side}`, Vector3.new(44, 9.0, 56), CFrame.new(ox + side * 88, oy - 1.5, oz), C.OBSIDIAN, Enum.Material.Granite)
		ArchKit.MakePart(L.micro, `OnyxIslandVein_{side}`, Vector3.new(44.6, 0.28, 56.6), CFrame.new(ox + side * 88, oy + 3.15, oz), C.CORAL, Enum.Material.Neon, nil, false)
		ArchKit.AddCoverBarricade(L, `OnyxFlankCover_{side}`, CFrame.new(ox + side * 88, oy + 7.0, oz), Vector3.new(16, 8.0, 4.2), C.AMBER)

		-- High-tension titanium catwalks linking Spawns -> Flanks -> Center
		ArchKit.MakePart(L.joinery, `CatwalkMain_{side}`, Vector3.new(16, 1.8, 152), CFrame.new(ox + side * 44, oy - 0.9, oz), C.TITANIUM, Enum.Material.DiamondPlate)
		ArchKit.MakePart(L.joinery, `CatwalkCross_{side}`, Vector3.new(54, 1.8, 14), CFrame.new(ox + side * 56, oy + 1.2, oz), C.TITANIUM, Enum.Material.DiamondPlate)
		ArchKit.MakePart(L.micro, `CatwalkGlow_{side}`, Vector3.new(0.26, 0.26, 148), CFrame.new(ox + side * 52, oy + 0.2, oz), C.AMBER, Enum.Material.Neon, nil, false)

		for _, tz in { -1, 1 } do
			ArchKit.AddJumpPad(L, `OnyxJump_{side}_{tz}`, Vector3.new(ox + side * 78, oy, oz + tz * 68), if tz < 0 then C.AMBER else C.CORAL, 92, jumpPads)
			ArchKit.AddCoverBarricade(L, `OnyxSpawnCover_{side}_{tz}`, CFrame.new(ox + side * 40, oy + 4.0, oz + tz * 86), Vector3.new(20, 8.0, 4.0), C.AMBER)
		end
	end

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(sx - 8, 32, 1.5), CFrame.new(ox, oy + 16, oz - 74), C.AMBER)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(sx - 8, 32, 1.5), CFrame.new(ox, oy + 16, oz + 74), C.CORAL)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 114, 22)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 84, 102),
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
-- BIG MAP 6 (ARENA #25): BIG AQUA SPLASH (250x270 — AQUATIC TRAMPOLINE ARENA)
-- ============================================================================

local function buildBigAquaSplash(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local sx, sz = def.sizeX, def.sizeZ
	local jumpPads: { BasePart } = {}
	local slideRamps: { BasePart } = {}

	-- Outer Bright Pool Water Ring + Expanded Floating Modular Inflatable Deck
	ArchKit.MakePart(L.primary, "PoolBasin", Vector3.new(sx, 4, sz), CFrame.new(ox, oy - 3.6, oz), C.POOL_WATER, Enum.Material.Glass, 0.20)
	ArchKit.MakePart(L.primary, "AquaMainDeck", Vector3.new(sx - 34, 3.6, sz - 34), CFrame.new(ox, oy - 1.8, oz), C.CONCRETE, Enum.Material.SmoothPlastic)
	ArchKit.MakePart(L.micro, "AquaDeckRim", Vector3.new(sx - 33.2, 0.28, sz - 33.2), CFrame.new(ox, oy + 0.14, oz), C.CYAN, Enum.Material.Neon, nil, false)
	ArchKit.AddStandardPerimeter(L, ox, oy, oz, sx, sz, 24, C.CYAN, C.GOLD)

	-- 3 Central Trampoline JumpPads (Center + West/East Mid)
	ArchKit.AddJumpPad(L, "AquaTrampCenter", Vector3.new(ox, oy, oz), C.GOLD, 98, jumpPads)
	ArchKit.AddJumpPad(L, "AquaTrampW", Vector3.new(ox - 54, oy, oz), C.CYAN, 90, jumpPads)
	ArchKit.AddJumpPad(L, "AquaTrampE", Vector3.new(ox + 54, oy, oz), C.MINT, 90, jumpPads)

	-- 6 Colorful Flank SlideRamps & Raised Splash Cabana Platforms (+10 studs)
	for _, side in { -1, 1 } do
		local cx = ox + side * 78
		ArchKit.MakePart(L.sub, `CabanaDeck_{side}`, Vector3.new(32, 2.2, 68), CFrame.new(cx, oy + 10, oz), C.MARBLE, Enum.Material.SmoothPlastic)
		ArchKit.MakePart(L.micro, `CabanaTrim_{side}`, Vector3.new(32.6, 0.28, 68.6), CFrame.new(cx, oy + 11.2, oz), C.SKY, Enum.Material.Neon, nil, false)
		for _, pz in { -28, 28 } do
			ArchKit.AddArchPillar(L, `CabanaPost_{side}_{pz}`, Vector3.new(cx, oy, oz + pz), 10, 2.8, C.CYAN)
		end
		ArchKit.AddSlideRamp(L, `AquaRampN_{side}`, Vector3.new(16, 10.2, 24), CFrame.new(cx, oy + 5.1, oz - 46), C.CYAN, slideRamps)
		ArchKit.AddSlideRamp(L, `AquaRampS_{side}`, Vector3.new(16, 10.2, 24), CFrame.new(cx, oy + 5.1, oz + 46) * CFrame.Angles(0, math.pi, 0), C.GOLD, slideRamps)
	end
	-- Center-lane Splash SlideRamps leading toward the Trampoline Hub
	ArchKit.AddSlideRamp(L, "AquaMidRampN", Vector3.new(18, 7.5, 22), CFrame.new(ox, oy + 3.75, oz - 46), C.MINT, slideRamps)
	ArchKit.AddSlideRamp(L, "AquaMidRampS", Vector3.new(18, 7.5, 22), CFrame.new(ox, oy + 3.75, oz + 46) * CFrame.Angles(0, math.pi, 0), C.AMBER, slideRamps)

	for _, tz in { -1, 1 } do
		local acc = if tz < 0 then C.CYAN else C.GOLD
		for _, lx in { -36, 36 } do
			ArchKit.AddCoverBarricade(L, `SplashFloat_{tz}_{lx}`, CFrame.new(ox + lx, oy + 3.8, oz + tz * 76), Vector3.new(20, 7.6, 4.0), acc)
		end
	end

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(sx - 8, 28, 1.5), CFrame.new(ox, oy + 14, oz - 94), C.CYAN)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(sx - 8, 28, 1.5), CFrame.new(ox, oy + 14, oz + 94), C.GOLD)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 112, 22)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 84, 100),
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
-- BIG MAP 7 (ARENA #26): BIG RAIL STATION (260x280 — TRIPLE MAGLEV & 4 CANISTERS)
-- ============================================================================

local function buildBigRailStation(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local sx, sz = def.sizeX, def.sizeZ
	local slideRamps: { BasePart } = {}
	local canisterParts: { BasePart } = {}
	local canisterModels: { Model } = {}

	ArchKit.MakePart(L.primary, "StationTrackBed", Vector3.new(sx, 4, sz), CFrame.new(ox, oy - 2, oz), C.ASPHALT, Enum.Material.Concrete)
	ArchKit.AddStandardPerimeter(L, ox, oy, oz, sx, sz, 30, C.CYAN, C.AMBER)

	-- Triple Parallel Maglev Rail Tracks running North-South
	for _, rx in { -44, 0, 44 } do
		ArchKit.MakePart(L.joinery, `MaglevRail_{rx}`, Vector3.new(8.5, 0.65, sz - 24), CFrame.new(ox + rx, oy + 0.32, oz), C.TITANIUM, Enum.Material.Metal)
		ArchKit.MakePart(L.micro, `MaglevBeam_{rx}`, Vector3.new(0.32, 0.24, sz - 28), CFrame.new(ox + rx, oy + 0.72, oz), C.CYAN, Enum.Material.Neon, nil, false)
	end

	-- 2 Futuristic Holo-Maglev Train Cars (Climbable Roofs + Symmetrical Side Cover)
	for _, side in { -1, 1 } do
		local tx = ox + side * 44
		local tz = oz + side * 14
		ArchKit.MakePart(L.primary, `MaglevCarA_{side}`, Vector3.new(14, 11.5, 42), CFrame.new(tx, oy + 6.4, tz - 34), C.SLATE, Enum.Material.Metal)
		ArchKit.MakePart(L.primary, `MaglevCarB_{side}`, Vector3.new(14, 11.5, 42), CFrame.new(tx, oy + 6.4, tz + 34), C.SLATE, Enum.Material.Metal)
		ArchKit.MakePart(L.sub, `MaglevRoofA_{side}`, Vector3.new(13.2, 1.2, 40), CFrame.new(tx, oy + 12.6, tz - 34), C.CONCRETE, Enum.Material.SmoothPlastic)
		ArchKit.MakePart(L.sub, `MaglevRoofB_{side}`, Vector3.new(13.2, 1.2, 40), CFrame.new(tx, oy + 12.6, tz + 34), C.CONCRETE, Enum.Material.SmoothPlastic)
		ArchKit.MakePart(L.micro, `MaglevStripeA_{side}`, Vector3.new(14.4, 0.30, 38), CFrame.new(tx, oy + 9.2, tz - 34), if side < 0 then C.CYAN else C.AMBER, Enum.Material.Neon, nil, false)
		ArchKit.MakePart(L.micro, `MaglevStripeB_{side}`, Vector3.new(14.4, 0.30, 38), CFrame.new(tx, oy + 9.2, tz + 34), if side < 0 then C.CYAN else C.AMBER, Enum.Material.Neon, nil, false)
	end

	-- Twin 2-Story Terminal Concourses on West/East Flanks + 4 Slide Ramps + Sniper Windows
	for _, side in { -1, 1 } do
		local cx = ox + side * 102
		ArchKit.MakePart(L.primary, `ConcourseFloor_{side}`, Vector3.new(44, 2.6, 172), CFrame.new(cx, oy + 13, oz), C.SLATE_MID, Enum.Material.Concrete)
		ArchKit.MakePart(L.sub, `ConcourseParapet_{side}`, Vector3.new(2.0, 4.0, 168), CFrame.new(cx - side * 21, oy + 16, oz), C.CONCRETE, Enum.Material.SmoothPlastic)
		ArchKit.MakePart(L.micro, `ConcourseGlow_{side}`, Vector3.new(0.28, 0.28, 164), CFrame.new(cx - side * 22.1, oy + 18.0, oz), C.SKY, Enum.Material.Neon, nil, false)
		for _, pz in { -72, 0, 72 } do
			ArchKit.AddArchPillar(L, `StationCol_{side}_{pz}`, Vector3.new(cx - side * 18, oy, oz + pz), 13, 3.8, C.SKY)
		end
		ArchKit.AddSlideRamp(L, `StationRampN_{side}`, Vector3.new(18, 13.2, 28), CFrame.new(cx - side * 6, oy + 6.6, oz - 100), C.CYAN, slideRamps)
		ArchKit.AddSlideRamp(L, `StationRampS_{side}`, Vector3.new(18, 13.2, 28), CFrame.new(cx - side * 6, oy + 6.6, oz + 100) * CFrame.Angles(0, math.pi, 0), C.AMBER, slideRamps)
	end

	-- 4 Explosive Canisters placed symmetrically along central rail choke points!
	local canHp = if def.canisterHp > 0 then def.canisterHp else 50
	local canDmg = if def.canisterDamage > 0 then def.canisterDamage else 75
	for idx, off in {
		Vector3.new(-22, 0, -48),
		Vector3.new(22, 0, -48),
		Vector3.new(-22, 0, 48),
		Vector3.new(22, 0, 48),
	} do
		ArchKit.AddExplosiveCanister(L, `StationCanister_{idx}`, Vector3.new(ox + off.X, oy, oz + off.Z), canHp, canDmg, canisterParts, canisterModels)
	end

	ArchKit.AddCoverBarricade(L, "CenterTrackBlock", CFrame.new(ox, oy + 4.2, oz), Vector3.new(18, 8.4, 8.0), C.GOLD)
	for _, tz in { -68, 0, 68 } do
		ArchKit.AddOverheadTruss(L, `StationTruss_{tz}`, Vector3.new(ox, oy + 32, oz + tz), sx - 20, C.SKY)
	end

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(sx - 8, 32, 1.5), CFrame.new(ox, oy + 16, oz - 104), C.CYAN)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(sx - 8, 32, 1.5), CFrame.new(ox, oy + 16, oz + 104), C.AMBER)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 120, 22)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 92, 104),
		barriers = { barA, barB },
		jumpPads = {},
		slideRamps = slideRamps,
		canisters = canisterParts,
		explosiveCanisters = canisterModels,
		hazardFloor = nil,
		iceSurfaces = {},
		upPortals = {},
		bounceLavas = {},
		breakableTiles = {},
	}
end

-- ============================================================================
-- EXPERIMENTAL MAP 1 (ARENA #27): SPIN FACTORY (220x240 — ROTATING HOLO-TURBINE)
-- ============================================================================

local function buildSpinFactory(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local sx, sz = def.sizeX, def.sizeZ
	local slideRamps: { BasePart } = {}
	local rotatingParts: { BasePart } = {}

	ArchKit.MakePart(L.primary, "FactoryFloor", Vector3.new(sx, 4, sz), CFrame.new(ox, oy - 2, oz), C.SLATE_MID, Enum.Material.Concrete)
	ArchKit.MakePart(L.sub, "TurbinePitRing", Vector3.new(108, 0.30, 108), CFrame.new(ox, oy + 0.15, oz), C.SLATE_DARK, Enum.Material.DiamondPlate, nil, false)
	ArchKit.MakePart(L.micro, "TurbineWarningRing", Vector3.new(112, 0.14, 112), CFrame.new(ox, oy + 0.08, oz), C.AMBER, Enum.Material.Neon, nil, false)
	ArchKit.AddStandardPerimeter(L, ox, oy, oz, sx, sz, 30, C.AMBER, C.CYAN)

	-- Central Armored Stationary Turbine Core Pedestal + Overhead Drive Shaft
	ArchKit.MakePart(L.primary, "TurbineHubBase", Vector3.new(16, 12, 16), CFrame.new(ox, oy + 6, oz), C.SLATE, Enum.Material.Metal)
	ArchKit.MakePart(L.sub, "TurbineHubCap", Vector3.new(18, 2.0, 18), CFrame.new(ox, oy + 12.6, oz), C.TITANIUM, Enum.Material.Metal)
	ArchKit.MakePart(L.micro, "TurbineHubGlow", Vector3.new(17, 0.30, 17), CFrame.new(ox, oy + 13.8, oz), C.AMBER, Enum.Material.Neon, nil, false)

	-- Central ROTATING Holo-Turbine Assembly (4 Sweeping 4-Layer Vanes tagged RotatingPart!)
	local pivotCf = CFrame.new(ox, oy + 4.5, oz)
	local angSpeed = 0.65
	for i = 0, 3 do
		local rot = CFrame.Angles(0, math.rad(i * 90), 0)
		local vaneCf = pivotCf * rot * CFrame.new(0, 0, -30)
		ArchKit.AddRotatingPart(L.primary, `TurbineVane_{i}`, Vector3.new(4.8, 7.6, 44), vaneCf, C.SLATE_DARK, Enum.Material.Metal, pivotCf, angSpeed, rotatingParts, true)
		ArchKit.AddRotatingPart(L.sub, `TurbineCap_{i}`, Vector3.new(5.4, 0.9, 44.4), vaneCf * CFrame.new(0, 4.2, 0), C.CONCRETE, Enum.Material.SmoothPlastic, pivotCf, angSpeed, rotatingParts, true)
		ArchKit.AddRotatingPart(L.micro, `TurbineEdge_{i}`, Vector3.new(5.6, 0.28, 42), vaneCf * CFrame.new(0, 2.8, 0), C.AMBER, Enum.Material.Neon, pivotCf, angSpeed, rotatingParts, false)
		ArchKit.AddRotatingPart(L.joinery, `TurbineFin_{i}`, Vector3.new(9.5, 3.2, 4.0), pivotCf * rot * CFrame.new(0, 1.0, -51), C.TITANIUM, Enum.Material.Metal, pivotCf, angSpeed, rotatingParts, true)
	end

	-- Dual Elevated Industrial Side Catwalks (+12 studs) + 4 Flank Slide Ramps
	for _, side in { -1, 1 } do
		local cx = ox + side * 84
		ArchKit.MakePart(L.primary, `FactoryCatwalk_{side}`, Vector3.new(28, 2.4, 132), CFrame.new(cx, oy + 12, oz), C.SLATE, Enum.Material.DiamondPlate)
		ArchKit.MakePart(L.micro, `FactoryCatTrim_{side}`, Vector3.new(0.28, 0.28, 128), CFrame.new(cx - side * 13.5, oy + 13.4, oz), C.AMBER, Enum.Material.Neon, nil, false)
		for _, pz in { -54, 0, 54 } do
			ArchKit.AddArchPillar(L, `FactCol_{side}_{pz}`, Vector3.new(cx, oy, oz + pz), 12, 3.4, C.AMBER)
		end
		ArchKit.AddSlideRamp(L, `FactRampN_{side}`, Vector3.new(16, 12.2, 24), CFrame.new(cx, oy + 6.1, oz - 78), C.CYAN, slideRamps)
		ArchKit.AddSlideRamp(L, `FactRampS_{side}`, Vector3.new(16, 12.2, 24), CFrame.new(cx, oy + 6.1, oz + 78) * CFrame.Angles(0, math.pi, 0), C.AMBER, slideRamps)
	end

	for _, tz in { -1, 1 } do
		local acc = if tz < 0 then C.CYAN else C.AMBER
		ArchKit.AddCoverBarricade(L, `FactCoverMid_{tz}`, CFrame.new(ox, oy + 4.0, oz + tz * 70), Vector3.new(24, 8.0, 4.2), acc)
		ArchKit.AddOverheadTruss(L, `FactTruss_{tz}`, Vector3.new(ox, oy + 32, oz + tz * 56), sx - 16, acc)
	end

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(sx - 8, 30, 1.5), CFrame.new(ox, oy + 15, oz - 84), C.CYAN)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(sx - 8, 30, 1.5), CFrame.new(ox, oy + 15, oz + 84), C.AMBER)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 102, 20)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 78, 92),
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
		rotatingParts = rotatingParts,
	}
end

-- ============================================================================
-- EXPERIMENTAL MAP 2 (ARENA #28): TITAN GATE (220x240 — 38-STUD ARMORED BLAST GATE)
-- ============================================================================

local function buildTitanGate(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local sx, sz = def.sizeX, def.sizeZ
	local jumpPads: { BasePart } = {}
	local slideRamps: { BasePart } = {}

	-- Recessed Lower HazardWater Channel running under the Blast Gate flanks
	local water = ArchKit.AddHazardWater(L, "GateChannelWater", Vector3.new(sx - 8, 2.0, 54), CFrame.new(ox, oy - 7.5, oz))

	-- North & South Armored Approaches + Central Lower Causeway through the Gate
	ArchKit.MakePart(L.primary, "GateApronN", Vector3.new(sx, 4, 96), CFrame.new(ox, oy - 2, oz - 72), C.CONCRETE, Enum.Material.Concrete)
	ArchKit.MakePart(L.primary, "GateApronS", Vector3.new(sx, 4, 96), CFrame.new(ox, oy - 2, oz + 72), C.CONCRETE, Enum.Material.Concrete)
	ArchKit.MakePart(L.primary, "GateCenterBridge", Vector3.new(44, 4, 56), CFrame.new(ox, oy - 2, oz), C.SLATE_MID, Enum.Material.Concrete)
	ArchKit.AddStandardPerimeter(L, ox, oy, oz, sx, sz, 34, C.CYAN, C.CORAL)

	-- Iconic Towering Central Armored Blast Gate (height = 38 studs!)
	for _, side in { -1, 1 } do
		local gx = ox + side * 34
		ArchKit.MakePart(L.primary, `GatePylon_{side}`, Vector3.new(22, 38, 18), CFrame.new(gx, oy + 19, oz), C.SLATE, Enum.Material.Concrete)
		ArchKit.MakePart(L.sub, `GateButtress_{side}`, Vector3.new(25, 6, 22), CFrame.new(gx, oy + 3, oz), C.SLATE_DARK, Enum.Material.Metal)
		ArchKit.MakePart(L.joinery, `GateArmorBand_{side}`, Vector3.new(23.5, 2.4, 19.5), CFrame.new(gx, oy + 20, oz), C.TITANIUM, Enum.Material.Metal)
		ArchKit.MakePart(L.micro, `GatePylonGlow_{side}`, Vector3.new(0.30, 32, 18.8), CFrame.new(gx - side * 11.2, oy + 19, oz), C.CYAN, Enum.Material.Neon, nil, false)
	end
	-- Massive Armored Blast Gate Lintel Crown (Y = 32..38 studs) + Playable Mid-Level Sniper Arch Bridge (Y = +22)
	ArchKit.MakePart(L.primary, "GateCrownLintel", Vector3.new(124, 6.0, 18), CFrame.new(ox, oy + 35, oz), C.SLATE_DARK, Enum.Material.Metal)
	ArchKit.MakePart(L.sub, "GateCrownCap", Vector3.new(128, 1.4, 20), CFrame.new(ox, oy + 38.4, oz), C.CONCRETE, Enum.Material.SmoothPlastic)
	ArchKit.MakePart(L.micro, "GateCrownBeam", Vector3.new(118, 0.32, 18.8), CFrame.new(ox, oy + 35, oz), C.GOLD, Enum.Material.Neon, nil, false)

	ArchKit.MakePart(L.primary, "GateSniperBridge", Vector3.new(152, 2.6, 16), CFrame.new(ox, oy + 22, oz), C.SLATE_MID, Enum.Material.DiamondPlate)
	ArchKit.MakePart(L.micro, "GateSniperTrim", Vector3.new(152.6, 0.28, 16.6), CFrame.new(ox, oy + 23.4, oz), C.GOLD, Enum.Material.Neon, nil, false)
	ArchKit.AddCoverBarricade(L, "GateSniperCover", CFrame.new(ox, oy + 26.2, oz), Vector3.new(20, 6.4, 3.6), C.GOLD)

	-- High / Mid / Low Flanking Ramps + Side Bridges + 4 JumpPads vaulting onto Upper Sniper Arches
	for _, side in { -1, 1 } do
		local fx = ox + side * 82
		-- Mid-height flanking side bridge across water (+10 studs)
		ArchKit.MakePart(L.sub, `FlankBridge_{side}`, Vector3.new(26, 2.2, 62), CFrame.new(fx, oy + 10, oz), C.CONCRETE_MID, Enum.Material.Concrete)
		ArchKit.AddSlideRamp(L, `GateRampN_{side}`, Vector3.new(18, 10.2, 24), CFrame.new(fx, oy + 5.1, oz - 42), C.CYAN, slideRamps)
		ArchKit.AddSlideRamp(L, `GateRampS_{side}`, Vector3.new(18, 10.2, 24), CFrame.new(fx, oy + 5.1, oz + 42) * CFrame.Angles(0, math.pi, 0), C.CORAL, slideRamps)
		for _, tz in { -1, 1 } do
			ArchKit.AddJumpPad(L, `GateVaultJump_{side}_{tz}`, Vector3.new(ox + side * 66, oy, oz + tz * 58), if tz < 0 then C.CYAN else C.CORAL, 96, jumpPads)
			ArchKit.AddCoverBarricade(L, `GateApronCover_{side}_{tz}`, CFrame.new(ox + side * 32, oy + 4.0, oz + tz * 66), Vector3.new(18, 8.0, 4.0), if tz < 0 then C.CYAN else C.CORAL)
		end
	end

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(sx - 8, 36, 1.5), CFrame.new(ox, oy + 18, oz - 84), C.CYAN)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(sx - 8, 36, 1.5), CFrame.new(ox, oy + 18, oz + 84), C.CORAL)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 102, 20)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 78, 92),
		barriers = { barA, barB },
		jumpPads = jumpPads,
		slideRamps = slideRamps,
		canisters = {},
		explosiveCanisters = {},
		hazardFloor = water,
		iceSurfaces = {},
		upPortals = {},
		bounceLavas = {},
		breakableTiles = {},
	}
end

function MapsBigAndExp.Build(world: Folder, def: MapRegistry.MapDef): ArenaRef?
	if def.id == "big_sky_court" then
		return buildBigSkyCourt(world, def)
	elseif def.id == "big_neon_blocks" then
		return buildBigNeonBlocks(world, def)
	elseif def.id == "big_cross_plaza" then
		return buildBigCrossPlaza(world, def)
	elseif def.id == "big_mono_spire" then
		return buildBigMonoSpire(world, def)
	elseif def.id == "big_magma_onyx" then
		return buildBigMagmaOnyx(world, def)
	elseif def.id == "big_aqua_splash" then
		return buildBigAquaSplash(world, def)
	elseif def.id == "big_rail_station" then
		return buildBigRailStation(world, def)
	elseif def.id == "spin_factory" then
		return buildSpinFactory(world, def)
	elseif def.id == "titan_gate" then
		return buildTitanGate(world, def)
	end
	return nil
end

return table.freeze(MapsBigAndExp)
