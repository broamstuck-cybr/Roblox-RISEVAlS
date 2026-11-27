--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MapRegistry = require(Shared:WaitForChild("MapRegistry"))

local ArchKit = require(script.Parent.ArchKit)

type ArenaRef = ArchKit.ArenaRef
type ArchLayers = ArchKit.ArchLayers
local C = ArchKit.COL

local MapsCore5 = {}

-- ============================================================================
-- MAP 1: SKY COURT (RIVALS: ARENA — BALANCED COMPETITIVE COURT)
-- ============================================================================

local function buildSkyCourt(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local slideRamps: { BasePart } = {}

	ArchKit.MakePart(L.primary, "CourtDeck", Vector3.new(140, 4, 180), CFrame.new(ox, oy - 2, oz), C.CONCRETE, Enum.Material.Concrete)
	for gx = -60, 60, 20 do
		ArchKit.MakePart(L.micro, `GridX_{gx}`, Vector3.new(0.35, 0.08, 176), CFrame.new(ox + gx, oy + 0.03, oz), C.SLATE_MID, Enum.Material.SmoothPlastic, nil, false)
	end
	for gz = -80, 80, 20 do
		if gz ~= 0 then
			ArchKit.MakePart(L.micro, `GridZ_{gz}`, Vector3.new(136, 0.08, 0.35), CFrame.new(ox, oy + 0.03, oz + gz), C.SLATE_MID, Enum.Material.SmoothPlastic, nil, false)
		end
	end
	ArchKit.MakePart(L.micro, "MidfieldLine", Vector3.new(136, 0.14, 1.6), CFrame.new(ox, oy + 0.06, oz), C.CYAN, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(L.micro, "CenterRing", Vector3.new(20, 0.12, 20), CFrame.new(ox, oy + 0.05, oz), C.SLATE, Enum.Material.SmoothPlastic, nil, false)

	ArchKit.MakePart(L.primary, "WallApronW", Vector3.new(4, 10, 184), CFrame.new(ox - 72, oy + 5, oz), C.SLATE, Enum.Material.Concrete)
	ArchKit.MakePart(L.primary, "WallApronE", Vector3.new(4, 10, 184), CFrame.new(ox + 72, oy + 5, oz), C.SLATE, Enum.Material.Concrete)
	ArchKit.MakePart(L.primary, "WallN", Vector3.new(148, 36, 4), CFrame.new(ox, oy + 18, oz - 92), C.SLATE, Enum.Material.Concrete)
	ArchKit.MakePart(L.primary, "WallS", Vector3.new(148, 36, 4), CFrame.new(ox, oy + 18, oz + 92), C.SLATE, Enum.Material.Concrete)
	ArchKit.MakePart(L.sub, "SpectatorGlassW", Vector3.new(1.2, 24, 180), CFrame.new(ox - 71.5, oy + 22, oz), C.GLASS, Enum.Material.Glass, 0.58)
	ArchKit.MakePart(L.sub, "SpectatorGlassE", Vector3.new(1.2, 24, 180), CFrame.new(ox + 71.5, oy + 22, oz), C.GLASS, Enum.Material.Glass, 0.58)
	ArchKit.MakePart(L.micro, "TeamTrimN", Vector3.new(132, 0.75, 0.8), CFrame.new(ox, oy + 24, oz - 89.6), C.CYAN, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(L.micro, "TeamTrimS", Vector3.new(132, 0.75, 0.8), CFrame.new(ox, oy + 24, oz + 89.6), C.AMBER, Enum.Material.Neon, nil, false)

	for _, px in { -70, 70 } do
		for _, pz in { -88, 0, 88 } do
			ArchKit.AddArchPillar(L, `Pillar_{px}_{pz}`, Vector3.new(ox + px, oy, oz + pz), 36, 5.2, if pz < 0 then C.CYAN elseif pz > 0 then C.AMBER else C.SKY)
		end
	end
	ArchKit.AddOverheadTruss(L, "TrussMid", Vector3.new(ox, oy + 36, oz), 144, C.CYAN)
	ArchKit.AddOverheadTruss(L, "TrussN", Vector3.new(ox, oy + 36, oz - 54), 144, C.CYAN)
	ArchKit.AddOverheadTruss(L, "TrussS", Vector3.new(ox, oy + 36, oz + 54), 144, C.AMBER)

	ArchKit.MakePart(L.primary, "CenterDeck", Vector3.new(34, 10, 30), CFrame.new(ox, oy + 5, oz), C.SLATE_MID, Enum.Material.SmoothPlastic)
	ArchKit.MakePart(L.sub, "CenterCap", Vector3.new(35, 0.8, 31), CFrame.new(ox, oy + 10.2, oz), C.CONCRETE, Enum.Material.Concrete)
	ArchKit.AddSlideRamp(L, "CenterRampN", Vector3.new(16, 10.4, 24), CFrame.new(ox, oy + 5.2, oz - 27), C.CYAN, slideRamps)
	ArchKit.AddSlideRamp(L, "CenterRampS", Vector3.new(16, 10.4, 24), CFrame.new(ox, oy + 5.2, oz + 27) * CFrame.Angles(0, math.pi, 0), C.AMBER, slideRamps)

	for _, side in { -1, 1 } do
		local sx = ox + side * 54
		ArchKit.MakePart(L.primary, `SideCatwalk_{side}`, Vector3.new(24, 14, 48), CFrame.new(sx, oy + 7, oz), C.SLATE_MID, Enum.Material.Concrete)
		ArchKit.MakePart(L.sub, `SideDeckTop_{side}`, Vector3.new(24.6, 0.8, 48.6), CFrame.new(sx, oy + 14.2, oz), C.CONCRETE, Enum.Material.SmoothPlastic)
		ArchKit.AddSlideRamp(L, `SideRampN_{side}`, Vector3.new(20, 14.4, 30), CFrame.new(sx, oy + 7.2, oz - 39), C.CYAN, slideRamps)
		ArchKit.AddSlideRamp(L, `SideRampS_{side}`, Vector3.new(20, 14.4, 30), CFrame.new(sx, oy + 7.2, oz + 39) * CFrame.Angles(0, math.pi, 0), C.AMBER, slideRamps)
		ArchKit.AddCoverBarricade(L, `MidMonolithN_{side}`, CFrame.new(ox + side * 24, oy + 4.2, oz - 48), Vector3.new(13, 8.4, 4.2), C.CYAN)
		ArchKit.AddCoverBarricade(L, `MidWingN_{side}`, CFrame.new(ox + side * 30, oy + 3.2, oz - 42), Vector3.new(3.8, 6.4, 10), C.CYAN)
		ArchKit.AddCoverBarricade(L, `MidMonolithS_{side}`, CFrame.new(ox + side * 24, oy + 4.2, oz + 48), Vector3.new(13, 8.4, 4.2), C.AMBER)
		ArchKit.AddCoverBarricade(L, `MidWingS_{side}`, CFrame.new(ox + side * 30, oy + 3.2, oz + 42), Vector3.new(3.8, 6.4, 10), C.AMBER)
	end

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(136, 26, 1.5), CFrame.new(ox, oy + 13, oz - 64), C.CYAN)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(136, 26, 1.5), CFrame.new(ox, oy + 13, oz + 64), C.AMBER)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 78, 14)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 48, 72),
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
-- MAP 2: NEON BLOCKS (RIVALS: PLAYGROUND + BACKROOMS CQB)
-- ============================================================================

local function buildNeonBlocks(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local jumpPads: { BasePart } = {}

	ArchKit.MakePart(L.primary, "CqbFloor", Vector3.new(120, 4, 136), CFrame.new(ox, oy - 2, oz), C.SLATE, Enum.Material.SmoothPlastic)
	for _, lx in { -32, 0, 32 } do
		ArchKit.MakePart(L.micro, `LaneStrip_{lx}`, Vector3.new(0.45, 0.08, 128), CFrame.new(ox + lx, oy + 0.04, oz), C.MINT, Enum.Material.Neon, nil, false)
	end
	ArchKit.AddStandardPerimeter(L, ox, oy, oz, 120, 136, 32, C.MINT, C.AMBER)
	ArchKit.AddOverheadTruss(L, "CqbTrussN", Vector3.new(ox, oy + 30, oz - 28), 122, C.MINT)
	ArchKit.AddOverheadTruss(L, "CqbTrussS", Vector3.new(ox, oy + 30, oz + 28), 122, C.AMBER)

	local partitions = {
		{ x = 0, z = 0, sx = 18, sy = 11, sz = 16, acc = C.CYAN },
		{ x = -28, z = -22, sx = 16, sy = 11, sz = 4, acc = C.MINT },
		{ x = 28, z = -22, sx = 16, sy = 11, sz = 4, acc = C.MINT },
		{ x = -28, z = 22, sx = 16, sy = 11, sz = 4, acc = C.AMBER },
		{ x = 28, z = 22, sx = 16, sy = 11, sz = 4, acc = C.AMBER },
		{ x = -38, z = 0, sx = 4, sy = 11, sz = 24, acc = C.CYAN },
		{ x = 38, z = 0, sx = 4, sy = 11, sz = 24, acc = C.CYAN },
	}
	for i, pt in partitions do
		local cf = CFrame.new(ox + pt.x, oy + pt.sy * 0.5, oz + pt.z)
		ArchKit.MakePart(L.primary, `Partition_{i}`, Vector3.new(pt.sx, pt.sy, pt.sz), cf, C.WARM_CONCRETE, Enum.Material.Concrete)
		ArchKit.MakePart(L.sub, `PartCap_{i}`, Vector3.new(pt.sx + 0.4, 0.7, pt.sz + 0.4), CFrame.new(ox + pt.x, oy + pt.sy + 0.35, oz + pt.z), C.SLATE, Enum.Material.Metal)
		ArchKit.MakePart(L.micro, `PartNeon_{i}`, Vector3.new(pt.sx + 0.25, 0.25, pt.sz + 0.25), CFrame.new(ox + pt.x, oy + pt.sy - 0.2, oz + pt.z), pt.acc, Enum.Material.Neon, nil, false)
	end

	for _, corner in { { sx = -44, sz = -44, acc = C.MINT }, { sx = 44, sz = 44, acc = C.AMBER } } do
		local rx, rz = ox + corner.sx, oz + corner.sz
		local inX = if corner.sx < 0 then 1 else -1
		local inZ = if corner.sz < 0 then 1 else -1
		ArchKit.MakePart(L.sub, `BoxRoomRoof_{corner.sx}`, Vector3.new(22, 1.2, 22), CFrame.new(rx, oy + 11.4, rz), C.SLATE_MID, Enum.Material.Metal)
		ArchKit.MakePart(L.primary, `BoxWallA_{corner.sx}`, Vector3.new(3, 11, 12), CFrame.new(rx + inX * 10, oy + 5.5, rz - inZ * 5), C.CONCRETE, Enum.Material.Concrete)
		ArchKit.MakePart(L.primary, `BoxWallB_{corner.sx}`, Vector3.new(12, 11, 3), CFrame.new(rx - inX * 5, oy + 5.5, rz + inZ * 10), C.CONCRETE, Enum.Material.Concrete)
		ArchKit.MakePart(L.micro, `BoxTrim_{corner.sx}`, Vector3.new(22.4, 0.35, 22.4), CFrame.new(rx, oy + 12.1, rz), corner.acc, Enum.Material.Neon, nil, false)
	end

	ArchKit.AddJumpPad(L, "JumpPad_NW", Vector3.new(ox - 18, oy, oz - 14), C.MINT, 78, jumpPads)
	ArchKit.AddJumpPad(L, "JumpPad_NE", Vector3.new(ox + 18, oy, oz - 14), C.CYAN, 78, jumpPads)
	ArchKit.AddJumpPad(L, "JumpPad_SW", Vector3.new(ox - 18, oy, oz + 14), C.AMBER, 78, jumpPads)
	ArchKit.AddJumpPad(L, "JumpPad_SE", Vector3.new(ox + 18, oy, oz + 14), C.CORAL, 78, jumpPads)

	ArchKit.AddSupplyCrate(L, "Crate_N1", CFrame.new(ox - 10, oy + 2.8, oz - 34), Vector3.new(6, 5.6, 6), C.MINT)
	ArchKit.AddSupplyCrate(L, "Crate_N2", CFrame.new(ox + 10, oy + 2.8, oz - 34), Vector3.new(6, 5.6, 6), C.MINT)
	ArchKit.AddSupplyCrate(L, "Crate_S1", CFrame.new(ox - 10, oy + 2.8, oz + 34), Vector3.new(6, 5.6, 6), C.AMBER)
	ArchKit.AddSupplyCrate(L, "Crate_S2", CFrame.new(ox + 10, oy + 2.8, oz + 34), Vector3.new(6, 5.6, 6), C.AMBER)

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(116, 24, 1.5), CFrame.new(ox, oy + 12, oz - 46), C.MINT)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(116, 24, 1.5), CFrame.new(ox, oy + 12, oz + 46), C.AMBER)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 58, 12)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 44, 54),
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
-- MAP 3: VISTA BRIDGE (RIVALS: BRIDGE — SEOUL HANGANG WITH CENTRAL BUS)
-- ============================================================================

local function buildVistaBridge(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]

	ArchKit.MakePart(L.primary, "RoadwayDeck", Vector3.new(76, 4, 240), CFrame.new(ox, oy - 2, oz), C.ASPHALT, Enum.Material.Concrete)
	ArchKit.MakePart(L.sub, "SidewalkW", Vector3.new(17, 5.5, 240), CFrame.new(ox - 46.5, oy - 1.25, oz), C.CONCRETE_MID, Enum.Material.Concrete)
	ArchKit.MakePart(L.sub, "SidewalkE", Vector3.new(17, 5.5, 240), CFrame.new(ox + 46.5, oy - 1.25, oz), C.CONCRETE_MID, Enum.Material.Concrete)
	for zOff = -100, 100, 20 do
		ArchKit.MakePart(L.micro, `LaneDash_{zOff}`, Vector3.new(1.1, 0.08, 10), CFrame.new(ox, oy + 0.04, oz + zOff), C.GOLD, Enum.Material.Neon, nil, false)
	end

	-- Iconic 4-Layer Climbable Electric Transit Shuttle Bus
	local busCf = CFrame.new(ox, oy + 6.2, oz) * CFrame.Angles(0, math.rad(14), 0)
	ArchKit.MakePart(L.primary, "BusChassis", Vector3.new(14, 10.6, 34), busCf, C.AMBER, Enum.Material.SmoothPlastic)
	ArchKit.MakePart(L.sub, "BusLowerSkirt", Vector3.new(14.4, 2.6, 34.4), busCf * CFrame.new(0, -4.1, 0), C.SLATE, Enum.Material.Metal)
	ArchKit.MakePart(L.sub, "BusRoofDeck", Vector3.new(13.6, 1.0, 33.4), busCf * CFrame.new(0, 5.6, 0), C.CONCRETE, Enum.Material.SmoothPlastic)
	ArchKit.MakePart(L.sub, "BusCabinGlass", Vector3.new(14.3, 4.2, 26.5), busCf * CFrame.new(0, 1.2, 0), C.GLASS, Enum.Material.Glass, 0.35, false)
	ArchKit.MakePart(L.joinery, "BusAC_1", Vector3.new(6.8, 1.6, 5.8), busCf * CFrame.new(0, 6.7, -6.5), C.TITANIUM, Enum.Material.Metal)
	ArchKit.MakePart(L.joinery, "BusAC_2", Vector3.new(6.8, 1.6, 5.8), busCf * CFrame.new(0, 6.7, 6.5), C.TITANIUM, Enum.Material.Metal)
	for _, wx in { -6.8, 6.8 } do
		for _, wz in { -10.5, 10.5 } do
			local wheel = ArchKit.MakePart(L.joinery, `BusWheel_{wx}_{wz}`, Vector3.new(1.8, 3.6, 3.6), busCf * CFrame.new(wx, -4.4, wz), C.SLATE_DARK, Enum.Material.SmoothPlastic)
			wheel.Shape = Enum.PartType.Cylinder
		end
	end
	ArchKit.MakePart(L.micro, "BusHeadlights", Vector3.new(11, 0.85, 0.4), busCf * CFrame.new(0, -2.5, -17.15), C.CYAN, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(L.micro, "BusTaillights", Vector3.new(11, 0.85, 0.4), busCf * CFrame.new(0, -2.5, 17.15), C.CORAL, Enum.Material.Neon, nil, false)

	for _, dir in { -1, 1 } do
		local teamCol = if dir < 0 then C.CYAN else C.CORAL
		ArchKit.AddCoverBarricade(L, `JerseyIn_{dir}`, CFrame.new(ox - dir * 18, oy + 2.8, oz + dir * 38), Vector3.new(14, 5.6, 3.6), teamCol)
		ArchKit.AddCoverBarricade(L, `JerseyOut_{dir}`, CFrame.new(ox + dir * 22, oy + 2.8, oz + dir * 56), Vector3.new(14, 5.6, 3.6), teamCol)
		ArchKit.AddCoverBarricade(L, `SpawnCover_{dir}`, CFrame.new(ox, oy + 4.4, oz + dir * 82), Vector3.new(20, 8.8, 4.4), teamCol)
		for _, side in { -1, 1 } do
			ArchKit.AddSupplyCrate(L, `Kiosk_{dir}_{side}`, CFrame.new(ox + side * 44, oy + 5.2, oz + dir * 32), Vector3.new(8, 7.6, 12), teamCol)
		end
		for _, sx in { -53, 53 } do
			local pylonZ = oz + dir * 68
			ArchKit.AddArchPillar(L, `BridgePylon_{dir}_{sx}`, Vector3.new(ox + sx, oy, pylonZ), 52, 5.6, teamCol)
			for _, cableOff in { -32, 32 } do
				local pTop = Vector3.new(ox + sx, oy + 48, pylonZ)
				local pDeck = Vector3.new(ox + sx, oy + 2, pylonZ + cableOff)
				local diff = pDeck - pTop
				ArchKit.MakePart(L.joinery, `StayCable_{dir}_{sx}_{cableOff}`, Vector3.new(0.45, 0.45, diff.Magnitude), CFrame.lookAt(pTop + diff * 0.5, pDeck), C.TITANIUM, Enum.Material.Metal, nil, false)
			end
		end
		ArchKit.AddOverheadTruss(L, `HighwayGantry_{dir}`, Vector3.new(ox, oy + 26, oz + dir * 68), 108, teamCol)
	end

	ArchKit.MakePart(L.sub, "GuardRailW", Vector3.new(2.2, 6, 242), CFrame.new(ox - 55, oy + 3, oz), C.SLATE_MID, Enum.Material.Metal)
	ArchKit.MakePart(L.sub, "GuardRailE", Vector3.new(2.2, 6, 242), CFrame.new(ox + 55, oy + 3, oz), C.SLATE_MID, Enum.Material.Metal)
	ArchKit.MakePart(L.sub, "SideGlassW", Vector3.new(1.0, 28, 242), CFrame.new(ox - 55.2, oy + 20, oz), C.GLASS, Enum.Material.Glass, 0.62)
	ArchKit.MakePart(L.sub, "SideGlassE", Vector3.new(1.0, 28, 242), CFrame.new(ox + 55.2, oy + 20, oz), C.GLASS, Enum.Material.Glass, 0.62)
	ArchKit.MakePart(L.primary, "BridgeEndN", Vector3.new(114, 34, 4), CFrame.new(ox, oy + 17, oz - 122), C.SLATE, Enum.Material.Concrete)
	ArchKit.MakePart(L.primary, "BridgeEndS", Vector3.new(114, 34, 4), CFrame.new(ox, oy + 17, oz + 122), C.SLATE, Enum.Material.Concrete)

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(108, 28, 1.5), CFrame.new(ox, oy + 14, oz - 92), C.CYAN)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(108, 28, 1.5), CFrame.new(ox, oy + 14, oz + 92), C.CORAL)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 108, 12)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 36, 98),
		barriers = { barA, barB },
		jumpPads = {},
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
-- MAP 4: HARBOR DOCKS (RIVALS: DOCKS — 4 WAREHOUSES, CANISTERS & WATER)
-- ============================================================================

local function buildWarehouse(L: ArchLayers, name: string, centerPos: Vector3, rampFacingZ: number, accent: Color3, slideRamps: { BasePart })
	local wX, wZ, h = 28, 32, 22
	ArchKit.MakePart(L.primary, `{name}_Floor2`, Vector3.new(wX - 2, 1.2, wZ - 2), CFrame.new(centerPos + Vector3.new(0, 11, 0)), C.SLATE_MID, Enum.Material.Concrete)
	ArchKit.MakePart(L.primary, `{name}_Roof`, Vector3.new(wX + 1.2, 1.5, wZ + 1.2), CFrame.new(centerPos + Vector3.new(0, h, 0)), C.CONCRETE_MID, Enum.Material.Concrete)
	ArchKit.MakePart(L.sub, `{name}_ParapetN`, Vector3.new(wX + 1.2, 3.2, 1.4), CFrame.new(centerPos + Vector3.new(0, h + 2.2, -wZ * 0.5)), C.SLATE, Enum.Material.Concrete)
	ArchKit.MakePart(L.sub, `{name}_ParapetS`, Vector3.new(wX + 1.2, 3.2, 1.4), CFrame.new(centerPos + Vector3.new(0, h + 2.2, wZ * 0.5)), C.SLATE, Enum.Material.Concrete)
	ArchKit.MakePart(L.micro, `{name}_RoofTrim`, Vector3.new(wX + 1.5, 0.35, wZ + 1.5), CFrame.new(centerPos + Vector3.new(0, h + 0.85, 0)), accent, Enum.Material.Neon, nil, false)

	for _, side in { -1, 1 } do
		local sx = side * (wX * 0.5 - 0.75)
		ArchKit.MakePart(L.primary, `{name}_WallG1_{side}`, Vector3.new(1.5, 10.4, 9), CFrame.new(centerPos + Vector3.new(sx, 5.2, -10)), C.CONCRETE, Enum.Material.Concrete)
		ArchKit.MakePart(L.primary, `{name}_WallG2_{side}`, Vector3.new(1.5, 10.4, 9), CFrame.new(centerPos + Vector3.new(sx, 5.2, 10)), C.CONCRETE, Enum.Material.Concrete)
		ArchKit.MakePart(L.primary, `{name}_WallU_Bot_{side}`, Vector3.new(1.5, 3.4, wZ - 3), CFrame.new(centerPos + Vector3.new(sx, 13.2, 0)), C.WARM_CONCRETE, Enum.Material.Concrete)
		ArchKit.MakePart(L.primary, `{name}_WallU_Top_{side}`, Vector3.new(1.5, 2.6, wZ - 3), CFrame.new(centerPos + Vector3.new(sx, 20.2, 0)), C.SLATE_MID, Enum.Material.Metal)
		ArchKit.MakePart(L.joinery, `{name}_Mullion1_{side}`, Vector3.new(1.8, 5.0, 1.4), CFrame.new(centerPos + Vector3.new(sx, 17.0, -7)), C.TITANIUM, Enum.Material.Metal)
		ArchKit.MakePart(L.joinery, `{name}_Mullion2_{side}`, Vector3.new(1.8, 5.0, 1.4), CFrame.new(centerPos + Vector3.new(sx, 17.0, 7)), C.TITANIUM, Enum.Material.Metal)
	end

	local rampSideX = if centerPos.X >= 0 then -(wX * 0.5 + 5.2) else (wX * 0.5 + 5.2)
	local rampRot = if rampFacingZ > 0 then CFrame.Angles(0, math.pi, 0) else CFrame.new()
	ArchKit.AddSlideRamp(L, `{name}_RoofRamp`, Vector3.new(8.5, h, 30), CFrame.new(centerPos + Vector3.new(rampSideX, h * 0.5, 0)) * rampRot, accent, slideRamps)
end

local function buildHarborDocks(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local slideRamps: { BasePart } = {}
	local canisterParts: { BasePart } = {}
	local canisterModels: { Model } = {}

	ArchKit.MakePart(L.primary, "PierDeck", Vector3.new(180, 5, 220), CFrame.new(ox, oy - 2.5, oz), C.CONCRETE_MID, Enum.Material.Concrete)
	for _, cx in { -89.2, 89.2 } do
		ArchKit.MakePart(L.sub, `PierCurbX_{cx}`, Vector3.new(1.6, 1.2, 220), CFrame.new(ox + cx, oy + 0.4, oz), C.AMBER, Enum.Material.Metal)
	end
	local water = ArchKit.AddHazardWater(L, "HarborHazardWater", Vector3.new(300, 2, 320), CFrame.new(ox, oy - 16, oz))

	buildWarehouse(L, "Warehouse_NW", Vector3.new(ox - 54, oy, oz - 50), -1, C.CYAN, slideRamps)
	buildWarehouse(L, "Warehouse_NE", Vector3.new(ox + 54, oy, oz - 50), -1, C.CYAN, slideRamps)
	buildWarehouse(L, "Warehouse_SW", Vector3.new(ox - 54, oy, oz + 50), 1, C.AMBER, slideRamps)
	buildWarehouse(L, "Warehouse_SE", Vector3.new(ox + 54, oy, oz + 50), 1, C.AMBER, slideRamps)

	local containers = {
		{ x = 0, z = 0, yOff = 0, sx = 12, sy = 10, sz = 28, col = C.SLATE_MID, acc = C.SKY },
		{ x = -22, z = -14, yOff = 0, sx = 24, sy = 9.5, sz = 10, col = C.SLATE, acc = C.CYAN },
		{ x = 22, z = 14, yOff = 0, sx = 24, sy = 9.5, sz = 10, col = C.SLATE, acc = C.AMBER },
		{ x = 0, z = 0, yOff = 10, sx = 11.4, sy = 9.5, sz = 18, col = C.CONCRETE, acc = C.GOLD },
	}
	for i, c in containers do
		local cy = oy + c.yOff + c.sy * 0.5
		ArchKit.MakePart(L.primary, `Container_{i}`, Vector3.new(c.sx, c.sy, c.sz), CFrame.new(ox + c.x, cy, oz + c.z), c.col, Enum.Material.DiamondPlate)
		ArchKit.MakePart(L.micro, `ContStrip_{i}`, Vector3.new(c.sx + 0.3, 0.35, c.sz * 0.65), CFrame.new(ox + c.x, cy + 1.5, oz + c.z), c.acc, Enum.Material.Neon, nil, false)
	end

	local canisterHp = if def.canisterHp > 0 then def.canisterHp else 50
	local canisterDmg = if def.canisterDamage > 0 then def.canisterDamage else 75
	ArchKit.AddExplosiveCanister(L, "ExplosiveCanister_NW", Vector3.new(ox - 16, oy, oz - 24), canisterHp, canisterDmg, canisterParts, canisterModels)
	ArchKit.AddExplosiveCanister(L, "ExplosiveCanister_NE", Vector3.new(ox + 16, oy, oz - 24), canisterHp, canisterDmg, canisterParts, canisterModels)
	ArchKit.AddExplosiveCanister(L, "ExplosiveCanister_SW", Vector3.new(ox - 16, oy, oz + 24), canisterHp, canisterDmg, canisterParts, canisterModels)
	ArchKit.AddExplosiveCanister(L, "ExplosiveCanister_SE", Vector3.new(ox + 16, oy, oz + 24), canisterHp, canisterDmg, canisterParts, canisterModels)

	for _, side in { -1, 1 } do
		local gx = ox + side * 98
		ArchKit.AddArchPillar(L, `CraneLegN_{side}`, Vector3.new(gx, oy - 16, oz - 34), 68, 4.8, C.AMBER)
		ArchKit.AddArchPillar(L, `CraneLegS_{side}`, Vector3.new(gx, oy - 16, oz + 34), 68, 4.8, C.AMBER)
		ArchKit.MakePart(L.joinery, `CraneBoom_{side}`, Vector3.new(44, 3.2, 74), CFrame.new(gx - side * 12, oy + 52, oz), C.SLATE_MID, Enum.Material.Metal, nil, false)
	end

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(172, 34, 1.5), CFrame.new(ox, oy + 17, oz - 78), C.CYAN)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(172, 34, 1.5), CFrame.new(ox, oy + 17, oz + 78), C.AMBER)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 94, 16)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 68, 86),
		barriers = { barA, barB },
		jumpPads = {},
		slideRamps = slideRamps,
		canisters = canisterParts,
		explosiveCanisters = canisterModels,
		hazardFloor = water,
		iceSurfaces = {},
		upPortals = {},
		bounceLavas = {},
		breakableTiles = {},
	}
end

-- ============================================================================
-- MAP 5: CROSS PLAZA (RIVALS: CROSSROADS — 4 QUADRANTS, TOWER, JUMP PADS)
-- ============================================================================

local function buildCrossPlaza(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local jumpPads: { BasePart } = {}
	local slideRamps: { BasePart } = {}

	ArchKit.MakePart(L.primary, "CrossroadsBase", Vector3.new(200, 4, 200), CFrame.new(ox, oy - 8, oz), C.SLATE, Enum.Material.Concrete)
	ArchKit.MakePart(L.micro, "CrossAvenueX", Vector3.new(194, 0.14, 1.8), CFrame.new(ox, oy - 5.9, oz), C.CYAN, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(L.micro, "CrossAvenueZ", Vector3.new(1.8, 0.14, 194), CFrame.new(ox, oy - 5.9, oz), C.MINT, Enum.Material.Neon, nil, false)

	for _, qx in { -1, 1 } do
		for _, qz in { -1, 1 } do
			local acc = if qz < 0 then C.CYAN else C.MINT
			local cx, cz = ox + qx * 56, oz + qz * 56
			ArchKit.MakePart(L.primary, `Quadrant_{qx}_{qz}`, Vector3.new(72, 6, 72), CFrame.new(cx, oy - 3, cz), C.CONCRETE, Enum.Material.Concrete)
			ArchKit.MakePart(L.micro, `QuadTrim_{qx}_{qz}`, Vector3.new(72.6, 0.30, 72.6), CFrame.new(cx, oy - 0.1, cz), acc, Enum.Material.Neon, nil, false)
			ArchKit.AddArchPillar(L, `BeaconSpire_{qx}_{qz}`, Vector3.new(ox + qx * 88, oy, oz + qz * 88), 34, 5.4, acc)
			ArchKit.AddCoverBarricade(L, `BattlementA_{qx}_{qz}`, CFrame.new(cx - qx * 16, oy + 3.4, cz - qz * 26), Vector3.new(16, 6.8, 3.8), acc)
			ArchKit.AddCoverBarricade(L, `BattlementB_{qx}_{qz}`, CFrame.new(cx - qx * 26, oy + 3.4, cz - qz * 16), Vector3.new(3.8, 6.8, 16), acc)
			ArchKit.AddJumpPad(L, `CrossJump_{qx}_{qz}`, Vector3.new(ox + qx * 32, oy - 6, oz + qz * 32), acc, 86, jumpPads)
			local rampCf = CFrame.lookAt(Vector3.new(ox + qx * 26, oy - 3, oz + qz * 52), Vector3.new(cx, oy - 3, oz + qz * 52))
			ArchKit.AddSlideRamp(L, `QuadRamp_{qx}_{qz}`, Vector3.new(14, 6.2, 16), rampCf, acc, slideRamps)
		end
	end

	ArchKit.MakePart(L.sub, "SkyBridgeN", Vector3.new(40, 2.2, 16), CFrame.new(ox, oy - 1.1, oz - 54), C.CONCRETE_MID, Enum.Material.SmoothPlastic)
	ArchKit.MakePart(L.sub, "SkyBridgeS", Vector3.new(40, 2.2, 16), CFrame.new(ox, oy - 1.1, oz + 54), C.CONCRETE_MID, Enum.Material.SmoothPlastic)
	ArchKit.MakePart(L.sub, "SkyBridgeW", Vector3.new(16, 2.2, 40), CFrame.new(ox - 54, oy - 1.1, oz), C.CONCRETE_MID, Enum.Material.SmoothPlastic)
	ArchKit.MakePart(L.sub, "SkyBridgeE", Vector3.new(16, 2.2, 40), CFrame.new(ox + 54, oy - 1.1, oz), C.CONCRETE_MID, Enum.Material.SmoothPlastic)

	local towerY = oy - 6
	ArchKit.MakePart(L.primary, "TowerTier1", Vector3.new(26, 2.2, 26), CFrame.new(ox, towerY + 12, oz), C.SLATE_MID, Enum.Material.Metal)
	ArchKit.MakePart(L.primary, "TowerTier2", Vector3.new(20, 2.0, 20), CFrame.new(ox, towerY + 24, oz), C.CONCRETE, Enum.Material.Concrete)
	ArchKit.MakePart(L.micro, "TowerCrownTrim", Vector3.new(20.6, 0.45, 20.6), CFrame.new(ox, towerY + 25.1, oz), C.GOLD, Enum.Material.Neon, nil, false)
	for _, tx in { -11, 11 } do
		for _, tz in { -11, 11 } do
			ArchKit.AddArchPillar(L, `TowerLeg_{tx}_{tz}`, Vector3.new(ox + tx, towerY, oz + tz), 26, 3.2, C.GOLD)
		end
	end
	local towerLamp = ArchKit.MakePart(L.micro, "TowerCoreBeacon", Vector3.new(6, 0.5, 6), CFrame.new(ox, towerY + 22.7, oz), C.CYAN, Enum.Material.Neon, nil, false)
	ArchKit.AttachPointLight(towerLamp, C.CYAN, 1.5, 46)

	ArchKit.AddStandardPerimeter(L, ox, oy - 6, oz, 200, 200, 36, C.CYAN, C.MINT)
	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(196, 34, 1.5), CFrame.new(ox, oy + 15, oz - 68), C.CYAN)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(196, 34, 1.5), CFrame.new(ox, oy + 15, oz + 68), C.MINT)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 80, 22)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 72, 72),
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

function MapsCore5.Build(world: Folder, def: MapRegistry.MapDef): ArenaRef?
	if def.id == "sky_court" then
		return buildSkyCourt(world, def)
	elseif def.id == "neon_blocks" then
		return buildNeonBlocks(world, def)
	elseif def.id == "vista_bridge" then
		return buildVistaBridge(world, def)
	elseif def.id == "harbor_docks" then
		return buildHarborDocks(world, def)
	elseif def.id == "cross_plaza" then
		return buildCrossPlaza(world, def)
	end
	return nil
end

return table.freeze(MapsCore5)
