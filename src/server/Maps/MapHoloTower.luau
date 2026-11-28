--!strict

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MapRegistry = require(Shared:WaitForChild("MapRegistry"))

local ArchKit = require(script.Parent.ArchKit)

type ArenaRef = ArchKit.ArenaRef
local C = ArchKit.COL

local MapHoloTower = {}

-- ============================================================================
-- ARENA #29: HOLO-TOWER (220x220 — 10-WAVE CO-OP PvE VERTICAL GAUNTLET)
-- ============================================================================

local function buildHoloTower(world: Folder, def: MapRegistry.MapDef): ArenaRef
	local f = Instance.new("Folder")
	f.Name = `Arena_{def.id}`
	f.Parent = world
	local L = ArchKit.CreateLayers(f)

	local ox, oy, oz = def.originOffset[1], def.originOffset[2], def.originOffset[3]
	local jumpPads: { BasePart } = {}
	local botSpawnPoints: { BasePart } = {}

	-- L1: Multi-Tier Circular Holo-Tower Deck (220x220 footprint, 104-stud radius)
	local baseDisc = ArchKit.MakePart(L.primary, "TowerMainDeck", Vector3.new(4.2, 208, 208), CFrame.new(ox, oy - 2.1, oz) * CFrame.Angles(0, 0, math.rad(90)), C.SLATE_DARK, Enum.Material.Concrete)
	baseDisc.Shape = Enum.PartType.Cylinder

	local midRing = ArchKit.MakePart(L.sub, "TowerMidDeck", Vector3.new(0.45, 148, 148), CFrame.new(ox, oy + 0.12, oz) * CFrame.Angles(0, 0, math.rad(90)), C.SLATE_MID, Enum.Material.SmoothPlastic, nil, false)
	midRing.Shape = Enum.PartType.Cylinder

	local rimGlow = ArchKit.MakePart(L.micro, "TowerOuterGlow", Vector3.new(0.30, 206, 206), CFrame.new(ox, oy + 0.16, oz) * CFrame.Angles(0, 0, math.rad(90)), C.VIOLET, Enum.Material.Neon, nil, false)
	rimGlow.Shape = Enum.PartType.Cylinder

	-- Soaring 12-Rib Octagonal/Circular Holo-Tower Perimeter Wall + Crown Halo Ring
	local wallSegs = 12
	local wallRadius = 102
	for i = 0, wallSegs - 1 do
		local ang = math.rad(i * (360 / wallSegs))
		local nextAng = math.rad((i + 1) * (360 / wallSegs))
		local midAng = (ang + nextAng) * 0.5
		local wx = ox + math.sin(midAng) * wallRadius
		local wz = oz - math.cos(midAng) * wallRadius
		local segCf = CFrame.lookAt(Vector3.new(wx, oy + 12, wz), Vector3.new(ox, oy + 12, oz))
		ArchKit.MakePart(L.primary, `TowerWallSeg_{i}`, Vector3.new(55, 24, 3.6), segCf, C.SLATE, Enum.Material.Concrete)
		ArchKit.MakePart(L.micro, `TowerWallStrip_{i}`, Vector3.new(48, 0.30, 0.30), segCf * CFrame.new(0, 8.5, -2.0), if i % 2 == 0 then C.VIOLET else C.CYAN, Enum.Material.Neon, nil, false)

		-- Monumental vertical Holo-Tower spire rib rising to Y = +46
		local rx = ox + math.sin(ang) * (wallRadius - 2)
		local rz = oz - math.cos(ang) * (wallRadius - 2)
		ArchKit.AddArchPillar(L, `TowerSpireRib_{i}`, Vector3.new(rx, oy, rz), 46, 4.8, if i % 2 == 0 then C.VIOLET else C.GOLD)
	end

	-- Overhead Holo-Tower Crown Halo Ring + Floodlights
	for i = 0, 5 do
		local ang = math.rad(i * 60)
		local hx = ox + math.sin(ang) * 76
		local hz = oz - math.cos(ang) * 76
		local hcf = CFrame.lookAt(Vector3.new(hx, oy + 44, hz), Vector3.new(ox, oy + 44, oz))
		local lamp = ArchKit.MakePart(L.micro, `CrownHaloBeam_{i}`, Vector3.new(64, 1.2, 2.2), hcf, C.VIOLET, Enum.Material.Neon, nil, false)
		ArchKit.AttachSurfaceLight(lamp, Enum.NormalId.Bottom, Color3.fromRGB(220, 210, 255), 1.4, 68)
	end

	-- Raised Central Nexus Overlord Boss Pedestal (3-Tier Stepped Dais + Corner Pylons)
	local daisBase = ArchKit.MakePart(L.primary, "NexusDaisBase", Vector3.new(2.0, 38, 38), CFrame.new(ox, oy + 1.0, oz) * CFrame.Angles(0, 0, math.rad(90)), C.OBSIDIAN, Enum.Material.Metal)
	daisBase.Shape = Enum.PartType.Cylinder

	local bossPedestal = ArchKit.MakePart(L.primary, "BossPedestal", Vector3.new(1.6, 26, 26), CFrame.new(ox, oy + 2.8, oz) * CFrame.Angles(0, 0, math.rad(90)), C.SLATE, Enum.Material.Granite)
	bossPedestal.Shape = Enum.PartType.Cylinder
	bossPedestal:SetAttribute("BossSpawnCFrame", CFrame.new(ox, oy + 7.6, oz))
	CollectionService:AddTag(bossPedestal, "BossPedestal")

	local bossHalo = ArchKit.MakePart(L.micro, "BossPedestalGlow", Vector3.new(0.28, 27.6, 27.6), CFrame.new(ox, oy + 3.65, oz) * CFrame.Angles(0, 0, math.rad(90)), C.GOLD, Enum.Material.Neon, nil, false)
	bossHalo.Shape = Enum.PartType.Cylinder
	ArchKit.AttachPointLight(bossHalo, C.GOLD, 1.6, 44)

	for i = 0, 3 do
		local ang = math.rad(i * 90 + 45)
		local px = ox + math.cos(ang) * 14.5
		local pz = oz + math.sin(ang) * 14.5
		ArchKit.MakePart(L.joinery, `BossPylon_{i}`, Vector3.new(2.0, 7.5, 2.0), CFrame.new(px, oy + 5.2, pz), C.TITANIUM, Enum.Material.Metal)
		ArchKit.MakePart(L.micro, `BossPylonCap_{i}`, Vector3.new(2.3, 0.30, 2.3), CFrame.new(px, oy + 9.1, pz), C.VIOLET, Enum.Material.Neon, nil, false)
	end

	-- 2 Concentric Luminous Cover Rings (Inner Ring R=38 [4 Barricades], Outer Ring R=64 [6 Monoliths])
	for i = 0, 3 do
		local ang = math.rad(i * 90)
		local ix = ox + math.sin(ang) * 38
		local iz = oz - math.cos(ang) * 38
		local cf = CFrame.lookAt(Vector3.new(ix, oy + 3.8, iz), Vector3.new(ox, oy + 3.8, oz))
		ArchKit.AddCoverBarricade(L, `InnerCoverRing_{i}`, cf, Vector3.new(18, 7.6, 3.6), C.CYAN)
	end
	for i = 0, 5 do
		local ang = math.rad(i * 60 + 30)
		local rx = ox + math.sin(ang) * 64
		local rz = oz - math.cos(ang) * 64
		local cf = CFrame.lookAt(Vector3.new(rx, oy + 4.4, rz), Vector3.new(ox, oy + 4.4, oz))
		ArchKit.AddCoverBarricade(L, `OuterCoverRing_{i}`, cf, Vector3.new(20, 8.8, 4.0), if i % 2 == 0 then C.MINT else C.GOLD)
	end

	-- 4 Flanking JumpPads launching onto 4 Elevated Perimeter Turret Balconies (+12 studs)
	for i = 0, 3 do
		local ang = math.rad(i * 90 + 45)
		local jx = ox + math.sin(ang) * 52
		local jz = oz - math.cos(ang) * 52
		ArchKit.AddJumpPad(L, `TowerJumpPad_{i}`, Vector3.new(jx, oy, jz), C.MINT, 88, jumpPads)

		local bx = ox + math.sin(ang) * 82
		local bz = oz - math.cos(ang) * 82
		local bcf = CFrame.lookAt(Vector3.new(bx, oy + 12, bz), Vector3.new(ox, oy + 12, oz))
		ArchKit.MakePart(L.sub, `TowerBalcony_{i}`, Vector3.new(26, 2.2, 18), bcf, C.SLATE_MID, Enum.Material.DiamondPlate)
		ArchKit.MakePart(L.micro, `TowerBalconyTrim_{i}`, Vector3.new(26.5, 0.26, 18.5), bcf * CFrame.new(0, 1.2, 0), C.CYAN, Enum.Material.Neon, nil, false)
		ArchKit.AddArchPillar(L, `TowerBalconyPost_{i}`, Vector3.new(bx, oy, bz), 12, 3.0, C.CYAN)
	end

	-- 6 Symmetrical Enemy Bot Portal Gates (BotSpawnPoint tags) around North/East/West Perimeter
	local gateAnglesDeg = { -105, -65, -25, 25, 65, 105 }
	local teamBSpawns: { CFrame } = {}
	for idx, deg in gateAnglesDeg do
		local rad = math.rad(deg)
		local gx = ox + math.sin(rad) * 86
		local gz = oz - math.cos(rad) * 86
		local accent = if idx == 3 or idx == 4 then C.CORAL else C.VIOLET
		local gatePad = ArchKit.AddBotSpawnGate(L, `BotPortalGate_{idx}`, Vector3.new(gx, oy, gz), Vector3.new(ox, oy, oz), accent, botSpawnPoints)
		local spawnCfAttr = gatePad:GetAttribute("SpawnCFrame")
		if typeof(spawnCfAttr) == "CFrame" then
			table.insert(teamBSpawns, spawnCfAttr)
		else
			table.insert(teamBSpawns, CFrame.new(gx, oy + 4, gz))
		end
	end

	-- 4 Co-Op Player Spawns on the South Rally Apron (facing North toward Boss Pedestal!)
	ArchKit.MakePart(L.sub, "CoopRallyDeck", Vector3.new(64, 0.35, 22), CFrame.new(ox, oy + 0.18, oz + 76), C.SLATE, Enum.Material.Metal, nil, false)
	ArchKit.MakePart(L.micro, "CoopRallyTrim", Vector3.new(64.6, 0.24, 22.6), CFrame.new(ox, oy + 0.24, oz + 76), C.MINT, Enum.Material.Neon, nil, false)
	local coopSpawns: { CFrame } = {
		CFrame.lookAt(Vector3.new(ox - 24, oy + 4, oz + 74), Vector3.new(ox, oy + 4, oz)),
		CFrame.lookAt(Vector3.new(ox - 8, oy + 4, oz + 78), Vector3.new(ox, oy + 4, oz)),
		CFrame.lookAt(Vector3.new(ox + 8, oy + 4, oz + 78), Vector3.new(ox, oy + 4, oz)),
		CFrame.lookAt(Vector3.new(ox + 24, oy + 4, oz + 74), Vector3.new(ox, oy + 4, oz)),
	}

	local barA = ArchKit.MakeArenaBarrier(L, "BarrierA", Vector3.new(68, 22, 1.5), CFrame.new(ox, oy + 11, oz + 62), C.MINT)

	return {
		id = def.id,
		folder = f,
		teamASpawns = coopSpawns,
		teamBSpawns = teamBSpawns,
		ffaSpawns = ArchKit.MakeFfaSpawns(ox, oy, oz, 72, 72),
		barriers = { barA },
		jumpPads = jumpPads,
		slideRamps = {},
		canisters = {},
		explosiveCanisters = {},
		hazardFloor = nil,
		iceSurfaces = {},
		upPortals = {},
		bounceLavas = {},
		breakableTiles = {},
		botSpawnPoints = botSpawnPoints,
		bossPedestal = bossPedestal,
	}
end

function MapHoloTower.Build(world: Folder, def: MapRegistry.MapDef): ArenaRef?
	if def.id == "holo_tower" then
		return buildHoloTower(world, def)
	end
	return nil
end

return table.freeze(MapHoloTower)
