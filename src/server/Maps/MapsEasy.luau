--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MapRegistry = require(Shared:WaitForChild("MapRegistry"))

local ArchKit = require(script.Parent.ArchKit)

type ArenaRef = ArchKit.ArenaRef
type ArchLayers = ArchKit.ArchLayers
local C = ArchKit.COL

local MapsEasy = {}

-- ============================================================================
-- MAP 6: GRAND CHESS (RIVALS: CHESS — CHECKERBOARD & GIANT HOLO CHESS PIECES)
-- ============================================================================

local function addChessPiece(L: ArchLayers, name: string, basePos: Vector3, kind: string, isLight: boolean, accent: Color3)
	local bodyCol = if isLight then C.CONCRETE else C.SLATE
	local trimCol = if isLight then C.TITANIUM else C.SLATE_MID

	-- Stepped Plinth Base + Tapered Columnar Body
	ArchKit.MakePart(L.sub, `{name}_Base`, Vector3.new(10, 2.2, 10), CFrame.new(basePos + Vector3.new(0, 1.1, 0)), trimCol, Enum.Material.Metal)
	ArchKit.MakePart(L.sub, `{name}_Collar`, Vector3.new(8.2, 1.4, 8.2), CFrame.new(basePos + Vector3.new(0, 2.9, 0)), bodyCol, Enum.Material.SmoothPlastic)
	ArchKit.MakePart(L.micro, `{name}_Ring`, Vector3.new(8.6, 0.35, 8.6), CFrame.new(basePos + Vector3.new(0, 2.2, 0)), accent, Enum.Material.Neon, nil, false)

	if kind == "King" then
		ArchKit.MakePart(L.primary, `{name}_Body`, Vector3.new(6.8, 13.5, 6.8), CFrame.new(basePos + Vector3.new(0, 10.3, 0)), bodyCol, Enum.Material.SmoothPlastic)
		ArchKit.MakePart(L.joinery, `{name}_Crown`, Vector3.new(8.8, 2.6, 8.8), CFrame.new(basePos + Vector3.new(0, 18.2, 0)), trimCol, Enum.Material.Metal)
		ArchKit.MakePart(L.micro, `{name}_CrossV`, Vector3.new(1.4, 5.2, 1.4), CFrame.new(basePos + Vector3.new(0, 22.0, 0)), accent, Enum.Material.Neon)
		ArchKit.MakePart(L.micro, `{name}_CrossH`, Vector3.new(4.2, 1.4, 1.4), CFrame.new(basePos + Vector3.new(0, 22.4, 0)), accent, Enum.Material.Neon)
	elseif kind == "Rook" then
		ArchKit.MakePart(L.primary, `{name}_Body`, Vector3.new(7.4, 11.2, 7.4), CFrame.new(basePos + Vector3.new(0, 9.2, 0)), bodyCol, Enum.Material.Concrete)
		ArchKit.MakePart(L.joinery, `{name}_Deck`, Vector3.new(9.2, 1.8, 9.2), CFrame.new(basePos + Vector3.new(0, 15.6, 0)), trimCol, Enum.Material.Metal)
		for _, cx in { -3.5, 3.5 } do
			for _, cz in { -3.5, 3.5 } do
				ArchKit.MakePart(L.sub, `{name}_Merlon_{cx}_{cz}`, Vector3.new(2.2, 2.4, 2.2), CFrame.new(basePos + Vector3.new(cx, 17.6, cz)), bodyCol, Enum.Material.Concrete)
			end
		end
	else
		-- Pawn / Bishop cover piece (ideal waist-to-head tactical peek cover!)
		ArchKit.MakePart(L.primary, `{name}_Body`, Vector3.new(6.2, 7.2, 6.2), CFrame.new(basePos + Vector3.new(0, 7.2, 0)), bodyCol, Enum.Material.SmoothPlastic)
		local orb = ArchKit.MakePart(L.micro, `{name}_Head`, Vector3.new(5.4, 5.4, 5.4), CFrame.new(basePos + Vector3.new(0, 13.0, 0)), accent, Enum.Material.Neon)
		orb.Shape = Enum.PartType.Ball
	end
end

local function buildGrandChess(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]

	-- 8x8 Monumental Checkerboard Deck (22 studs per square = 176x176 inside 180x180 plinth)
	ArchKit.MakePart(L.primary, "ChessPlinth", Vector3.new(184, 4, 184), CFrame.new(ox, oy - 2.4, oz), C.SLATE_DARK, Enum.Material.Metal)
	local sq = 22
	for r = 0, 7 do
		for c = 0, 7 do
			local isLight = ((r + c) % 2) == 0
			local sx = ox + (c - 3.5) * sq
			local sz = oz + (r - 3.5) * sq
			ArchKit.MakePart(
				L.primary,
				`Tile_{r}_{c}`,
				Vector3.new(sq - 0.25, 0.8, sq - 0.25),
				CFrame.new(sx, oy - 0.4, sz),
				if isLight then C.MARBLE else C.SLATE,
				if isLight then Enum.Material.Marble else Enum.Material.SmoothPlastic
			)
		end
	end
	ArchKit.MakePart(L.micro, "CenterDivide", Vector3.new(176, 0.14, 1.2), CFrame.new(ox, oy + 0.05, oz), C.GOLD, Enum.Material.Neon, nil, false)

	-- 12 Symmetrical Giant Holo Chess Pieces (Mirrored North Cyan vs South Coral)
	for _, side in { -1, 1 } do
		local isLight = side < 0
		local acc = if isLight then C.CYAN else C.CORAL
		addChessPiece(L, `King_{side}`, Vector3.new(ox + side * 12, oy, oz + side * 52), "King", isLight, acc)
		addChessPiece(L, `RookL_{side}`, Vector3.new(ox - 55, oy, oz + side * 44), "Rook", isLight, acc)
		addChessPiece(L, `RookR_{side}`, Vector3.new(ox + 55, oy, oz + side * 44), "Rook", isLight, acc)
		addChessPiece(L, `PawnA_{side}`, Vector3.new(ox - 34, oy, oz + side * 22), "Pawn", isLight, acc)
		addChessPiece(L, `PawnB_{side}`, Vector3.new(ox + 34, oy, oz + side * 22), "Pawn", isLight, acc)
		addChessPiece(L, `PawnMid_{side}`, Vector3.new(ox - side * 12, oy, oz + side * 16), "Pawn", isLight, acc)
	end

	ArchKit.AddStandardPerimeter(L, ox, oy, oz, 180, 180, 34, C.CYAN, C.CORAL)
	ArchKit.AddOverheadTruss(L, "ChessTrussN", Vector3.new(ox, oy + 34, oz - 44), 178, C.CYAN)
	ArchKit.AddOverheadTruss(L, "ChessTrussS", Vector3.new(ox, oy + 34, oz + 44), 178, C.CORAL)

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(176, 28, 1.5), CFrame.new(ox, oy + 14, oz - 66), C.CYAN)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(176, 28, 1.5), CFrame.new(ox, oy + 14, oz + 66), C.CORAL)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 78, 16)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 68, 68),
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
-- MAP 7: CLASH GROUND (RIVALS: BATTLEGROUND — CENTRAL BRIDGE & UNDERPASS)
-- ============================================================================

local function buildClashGround(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local slideRamps: { BasePart } = {}

	ArchKit.MakePart(L.primary, "GroundDeck", Vector3.new(160, 4, 200), CFrame.new(ox, oy - 2, oz), C.CONCRETE_MID, Enum.Material.Concrete)
	ArchKit.AddStandardPerimeter(L, ox, oy, oz, 160, 200, 34, C.CYAN, C.AMBER)
	ArchKit.AddOverheadTruss(L, "ClashTrussMid", Vector3.new(ox, oy + 34, oz), 158, C.SKY)

	-- Iconic Elevated Central Bridge Span over Playable Underpass (+12 studs)
	ArchKit.MakePart(L.primary, "CenterBridgeDeck", Vector3.new(36, 2.2, 68), CFrame.new(ox, oy + 12, oz), C.SLATE_MID, Enum.Material.Concrete)
	ArchKit.MakePart(L.micro, "BridgeRailW", Vector3.new(0.8, 3.2, 68), CFrame.new(ox - 17.6, oy + 14.6, oz), C.CYAN, Enum.Material.Neon, nil, false)
	ArchKit.MakePart(L.micro, "BridgeRailE", Vector3.new(0.8, 3.2, 68), CFrame.new(ox + 17.6, oy + 14.6, oz), C.AMBER, Enum.Material.Neon, nil, false)
	for _, bx in { -16, 16 } do
		for _, bz in { -28, 28 } do
			ArchKit.AddArchPillar(L, `BridgePier_{bx}_{bz}`, Vector3.new(ox + bx, oy, oz + bz), 12, 3.2, C.SKY)
		end
	end

	-- Twin North/South Bridge Slide Ramps + Flank Side Balconies + Fortified Spawn Shields
	ArchKit.AddSlideRamp(L, "BridgeRampN", Vector3.new(26, 12.6, 26), CFrame.new(ox, oy + 6.3, oz - 47), C.CYAN, slideRamps)
	ArchKit.AddSlideRamp(L, "BridgeRampS", Vector3.new(26, 12.6, 26), CFrame.new(ox, oy + 6.3, oz + 47) * CFrame.Angles(0, math.pi, 0), C.AMBER, slideRamps)

	for _, side in { -1, 1 } do
		ArchKit.AddCoverBarricade(L, `SpawnShieldN_{side}`, CFrame.new(ox + side * 28, oy + 5.2, oz - 66), Vector3.new(22, 10.4, 4.5), C.CYAN)
		ArchKit.AddCoverBarricade(L, `SpawnShieldS_{side}`, CFrame.new(ox + side * 28, oy + 5.2, oz + 66), Vector3.new(22, 10.4, 4.5), C.AMBER)
		ArchKit.MakePart(L.sub, `FlankDeck_{side}`, Vector3.new(24, 10, 44), CFrame.new(ox + side * 62, oy + 5, oz), C.SLATE_MID, Enum.Material.Concrete)
		ArchKit.AddSlideRamp(L, `FlankRampN_{side}`, Vector3.new(18, 10.2, 22), CFrame.new(ox + side * 62, oy + 5.1, oz - 33), C.CYAN, slideRamps)
		ArchKit.AddSlideRamp(L, `FlankRampS_{side}`, Vector3.new(18, 10.2, 22), CFrame.new(ox + side * 62, oy + 5.1, oz + 33) * CFrame.Angles(0, math.pi, 0), C.AMBER, slideRamps)
	end

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(156, 28, 1.5), CFrame.new(ox, oy + 14, oz - 74), C.CYAN)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(156, 28, 1.5), CFrame.new(ox, oy + 14, oz + 74), C.AMBER)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 86, 16)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 56, 78),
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
-- MAP 8: DUNE BOX (RIVALS: SANDBOX — CENTRAL HOLO-SANDCASTLE & DUNE RAMPS)
-- ============================================================================

local function buildDuneBox(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local slideRamps: { BasePart } = {}

	ArchKit.MakePart(L.primary, "SandFloor", Vector3.new(150, 4, 160), CFrame.new(ox, oy - 2, oz), C.SANDSTONE, Enum.Material.Sand)
	ArchKit.AddStandardPerimeter(L, ox, oy, oz, 150, 160, 28, C.AMBER, C.SKY)
	ArchKit.AddOverheadTruss(L, "DuneTruss", Vector3.new(ox, oy + 30, oz), 148, C.AMBER)

	-- Central 4-Layer Holo-Sandcastle Keep with 4 Corner Turrets + Walkable Roof Deck
	ArchKit.MakePart(L.primary, "KeepDeck", Vector3.new(38, 10, 38), CFrame.new(ox, oy + 5, oz), C.SAND_DARK, Enum.Material.Concrete)
	ArchKit.MakePart(L.sub, "KeepCap", Vector3.new(39, 1.0, 39), CFrame.new(ox, oy + 10.4, oz), C.SANDSTONE, Enum.Material.SmoothPlastic)
	ArchKit.MakePart(L.micro, "KeepTrim", Vector3.new(39.4, 0.35, 39.4), CFrame.new(ox, oy + 9.8, oz), C.AMBER, Enum.Material.Neon, nil, false)
	for _, tx in { -18, 18 } do
		for _, tz in { -18, 18 } do
			ArchKit.MakePart(L.sub, `Turret_{tx}_{tz}`, Vector3.new(9, 16, 9), CFrame.new(ox + tx, oy + 8, oz + tz), C.SANDSTONE, Enum.Material.Concrete)
			ArchKit.MakePart(L.joinery, `TurretCap_{tx}_{tz}`, Vector3.new(10.2, 1.6, 10.2), CFrame.new(ox + tx, oy + 16.5, oz + tz), C.SLATE_MID, Enum.Material.Metal)
			ArchKit.MakePart(L.micro, `TurretRing_{tx}_{tz}`, Vector3.new(9.6, 0.35, 9.6), CFrame.new(ox + tx, oy + 15.2, oz + tz), C.CYAN, Enum.Material.Neon, nil, false)
		end
	end

	-- 4 Sweeping Angled Dune Slide-Ramps climbing onto Central Keep
	ArchKit.AddSlideRamp(L, "DuneRampN", Vector3.new(16, 10.6, 22), CFrame.new(ox, oy + 5.3, oz - 30), C.AMBER, slideRamps)
	ArchKit.AddSlideRamp(L, "DuneRampS", Vector3.new(16, 10.6, 22), CFrame.new(ox, oy + 5.3, oz + 30) * CFrame.Angles(0, math.pi, 0), C.SKY, slideRamps)
	ArchKit.AddSlideRamp(L, "DuneRampW", Vector3.new(16, 10.6, 22), CFrame.new(ox - 30, oy + 5.3, oz) * CFrame.Angles(0, math.pi * 0.5, 0), C.GOLD, slideRamps)
	ArchKit.AddSlideRamp(L, "DuneRampE", Vector3.new(16, 10.6, 22), CFrame.new(ox + 30, oy + 5.3, oz) * CFrame.Angles(0, -math.pi * 0.5, 0), C.GOLD, slideRamps)

	-- 4 Oversized Cylindrical "Bucket" Tactical Cover Towers in Quadrants
	for _, bx in { -44, 44 } do
		for _, bz in { -40, 40 } do
			local acc = if bz < 0 then C.AMBER else C.SKY
			local cyl = ArchKit.MakePart(L.primary, `Bucket_{bx}_{bz}`, Vector3.new(11, 14, 14), CFrame.new(ox + bx, oy + 5.5, oz + bz) * CFrame.Angles(0, 0, math.rad(90)), C.CONCRETE, Enum.Material.SmoothPlastic)
			cyl.Shape = Enum.PartType.Cylinder
			local rim = ArchKit.MakePart(L.micro, `BucketRim_{bx}_{bz}`, Vector3.new(0.6, 14.6, 14.6), CFrame.new(ox + bx, oy + 10.5, oz + bz) * CFrame.Angles(0, 0, math.rad(90)), acc, Enum.Material.Neon, nil, false)
			rim.Shape = Enum.PartType.Cylinder
		end
	end

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(146, 26, 1.5), CFrame.new(ox, oy + 13, oz - 56), C.AMBER)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(146, 26, 1.5), CFrame.new(ox, oy + 13, oz + 56), C.SKY)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 68, 14)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 54, 60),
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
-- MAP 9: HOLO STUDIO (RIVALS: STUDIO — EMERALD CHROMA WALL & SET BALCONIES)
-- ============================================================================

local function buildHoloStudio(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local slideRamps: { BasePart } = {}

	ArchKit.MakePart(L.primary, "SoundstageFloor", Vector3.new(150, 4, 180), CFrame.new(ox, oy - 2, oz), C.SLATE, Enum.Material.SmoothPlastic)
	ArchKit.AddStandardPerimeter(L, ox, oy, oz, 150, 180, 36, C.MINT, C.CYAN)

	-- Signature Emerald Chroma-Key Backdrop Wall + Curved Cove Along East Wall
	ArchKit.MakePart(L.sub, "ChromaWall", Vector3.new(2.0, 26, 128), CFrame.new(ox + 72.5, oy + 13, oz), C.CHROMA_GREEN, Enum.Material.SmoothPlastic)
	ArchKit.MakePart(L.micro, "ChromaFrameTop", Vector3.new(2.4, 0.7, 128), CFrame.new(ox + 72.2, oy + 26.2, oz), C.MINT, Enum.Material.Neon, nil, false)

	-- Twin Mirrored Set Balconies with Flanking Stair Slide-Ramps
	for _, dir in { -1, 1 } do
		local acc = if dir < 0 then C.CYAN else C.MINT
		ArchKit.MakePart(L.primary, `SetBalcony_{dir}`, Vector3.new(64, 12, 24), CFrame.new(ox - 16, oy + 6, oz + dir * 32), C.CONCRETE, Enum.Material.Concrete)
		ArchKit.MakePart(L.sub, `SetParapet_{dir}`, Vector3.new(64, 3.2, 1.4), CFrame.new(ox - 16, oy + 13.6, oz + dir * 20.5), C.SLATE_MID, Enum.Material.Metal)
		ArchKit.AddSlideRamp(L, `SetRamp_{dir}`, Vector3.new(16, 12.2, 24), CFrame.new(ox - 58, oy + 6.1, oz + dir * 16) * (if dir > 0 then CFrame.Angles(0, math.pi, 0) else CFrame.new()), acc, slideRamps)
		ArchKit.AddSupplyCrate(L, `CameraCrate_{dir}`, CFrame.new(ox + 34, oy + 3.4, oz + dir * 26), Vector3.new(12, 6.8, 10), acc)
		ArchKit.AddCoverBarricade(L, `LightStand_{dir}`, CFrame.new(ox + 12, oy + 4.0, oz + dir * 56), Vector3.new(16, 8.0, 4.0), acc)
	end

	-- Central Broadcast Stage Pedestal + Overhead Studio Rig Trusses
	ArchKit.AddCoverBarricade(L, "CenterCameraRig", CFrame.new(ox + 8, oy + 4.2, oz), Vector3.new(18, 8.4, 12), C.GOLD)
	ArchKit.AddOverheadTruss(L, "StudioRigN", Vector3.new(ox, oy + 34, oz - 38), 148, C.MINT)
	ArchKit.AddOverheadTruss(L, "StudioRigC", Vector3.new(ox, oy + 34, oz), 148, C.GOLD)
	ArchKit.AddOverheadTruss(L, "StudioRigS", Vector3.new(ox, oy + 34, oz + 38), 148, C.CYAN)

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(146, 28, 1.5), CFrame.new(ox, oy + 14, oz - 66), C.CYAN)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(146, 28, 1.5), CFrame.new(ox, oy + 14, oz + 66), C.MINT)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 78, 15)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 52, 70),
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
-- MAP 10: FROST VILLAGE (RIVALS: VILLAGE — TWIN CABINS & GLACIER ICE PATCHES)
-- ============================================================================

local function buildAlpineCabin(L: ArchLayers, name: string, centerPos: Vector3, accent: Color3)
	-- Walkable Modern Alpine Cabin with Wide Open Doors & Pitched Timber/Slate Roof
	ArchKit.MakePart(L.primary, `{name}_WallL`, Vector3.new(1.8, 11, 24), CFrame.new(centerPos + Vector3.new(-13, 5.5, 0)), C.WOOD, Enum.Material.Wood)
	ArchKit.MakePart(L.primary, `{name}_WallR`, Vector3.new(1.8, 11, 24), CFrame.new(centerPos + Vector3.new(13, 5.5, 0)), C.WOOD, Enum.Material.Wood)
	ArchKit.MakePart(L.sub, `{name}_RoofA`, Vector3.new(29, 7, 14), CFrame.new(centerPos + Vector3.new(0, 14.5, -6.5)), C.SLATE_MID, Enum.Material.Concrete)
	ArchKit.MakePart(L.sub, `{name}_RoofB`, Vector3.new(29, 7, 14), CFrame.new(centerPos + Vector3.new(0, 14.5, 6.5)), C.SLATE_MID, Enum.Material.Concrete)
	ArchKit.MakePart(L.sub, `{name}_SnowCap`, Vector3.new(29.5, 1.2, 28.4), CFrame.new(centerPos + Vector3.new(0, 18.4, 0)), C.SNOW, Enum.Material.Snow)
	ArchKit.MakePart(L.micro, `{name}_EaveGlow`, Vector3.new(29.6, 0.35, 28.6), CFrame.new(centerPos + Vector3.new(0, 11.2, 0)), accent, Enum.Material.Neon, nil, false)
end

local function buildFrostVillage(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local iceSurfaces: { BasePart } = {}

	ArchKit.MakePart(L.primary, "SnowGround", Vector3.new(160, 4, 180), CFrame.new(ox, oy - 2, oz), C.SNOW, Enum.Material.Snow)
	ArchKit.AddStandardPerimeter(L, ox, oy, oz, 160, 180, 32, C.SKY, C.AMBER)
	ArchKit.AddOverheadTruss(L, "FrostTruss", Vector3.new(ox, oy + 32, oz), 158, C.SKY)

	-- Low-Friction IceSurface Frozen Pond & Flanking Ice Lanes!
	ArchKit.AddIceSurface(L, "FrozenPondCenter", Vector3.new(54, 0.5, 54), CFrame.new(ox, oy + 0.15, oz), iceSurfaces)
	ArchKit.AddIceSurface(L, "IceLaneW", Vector3.new(22, 0.5, 110), CFrame.new(ox - 54, oy + 0.15, oz), iceSurfaces)
	ArchKit.AddIceSurface(L, "IceLaneE", Vector3.new(22, 0.5, 110), CFrame.new(ox + 54, oy + 0.15, oz), iceSurfaces)

	-- Central Glowing Holo Hearth Ring + Twin Mirrored Alpine Cabins
	ArchKit.MakePart(L.sub, "HearthBase", Vector3.new(14, 1.4, 14), CFrame.new(ox, oy + 0.7, oz), C.SLATE, Enum.Material.Concrete)
	local hearth = ArchKit.MakePart(L.micro, "HearthGlow", Vector3.new(7, 3.2, 7), CFrame.new(ox, oy + 2.8, oz), C.AMBER, Enum.Material.Neon)
	ArchKit.AttachPointLight(hearth, C.AMBER, 1.5, 34)

	buildAlpineCabin(L, "CabinNW", Vector3.new(ox - 42, oy, oz - 38), C.SKY)
	buildAlpineCabin(L, "CabinSE", Vector3.new(ox + 42, oy, oz + 38), C.AMBER)
	buildAlpineCabin(L, "CabinNE", Vector3.new(ox + 42, oy, oz - 38), C.SKY)
	buildAlpineCabin(L, "CabinSW", Vector3.new(ox - 42, oy, oz + 38), C.AMBER)

	-- Stylized Cyber-Pine Cover Clusters along midfield flanks
	for _, px in { -22, 22 } do
		for _, pz in { -18, 18 } do
			ArchKit.MakePart(L.joinery, `PineTrunk_{px}_{pz}`, Vector3.new(2.4, 10, 2.4), CFrame.new(ox + px, oy + 5, oz + pz), C.WOOD, Enum.Material.Wood)
			ArchKit.MakePart(L.sub, `PineTier1_{px}_{pz}`, Vector3.new(8.5, 4.5, 8.5), CFrame.new(ox + px, oy + 8.5, oz + pz), C.SLATE_MID, Enum.Material.SmoothPlastic)
			ArchKit.MakePart(L.sub, `PineTier2_{px}_{pz}`, Vector3.new(5.8, 4.2, 5.8), CFrame.new(ox + px, oy + 12.6, oz + pz), C.SNOW, Enum.Material.Snow)
		end
	end

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(156, 28, 1.5), CFrame.new(ox, oy + 14, oz - 66), C.SKY)
	local barB = ArchKit.MakeArenaBarrier(L, "BarrierB", Vector3.new(156, 28, 1.5), CFrame.new(ox, oy + 14, oz + 66), C.AMBER)
	local teamA, teamB = ArchKit.MakeTeamSpawns(ox, oy, oz, 78, 16)

	return {
		id = def.id,
		folder = f,
		teamASpawns = teamA,
		teamBSpawns = teamB,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 56, 70),
		barriers = { barA, barB },
		jumpPads = {},
		slideRamps = {},
		canisters = {},
		explosiveCanisters = {},
		hazardFloor = nil,
		iceSurfaces = iceSurfaces,
		upPortals = {},
		bounceLavas = {},
		breakableTiles = {},
	}
end

function MapsEasy.Build(world: Folder, def: MapRegistry.MapDef): ArenaRef?
	if def.id == "grand_chess" then
		return buildGrandChess(world, def)
	elseif def.id == "clash_ground" then
		return buildClashGround(world, def)
	elseif def.id == "dune_box" then
		return buildDuneBox(world, def)
	elseif def.id == "holo_studio" then
		return buildHoloStudio(world, def)
	elseif def.id == "frost_village" then
		return buildFrostVillage(world, def)
	end
	return nil
end

return table.freeze(MapsEasy)
