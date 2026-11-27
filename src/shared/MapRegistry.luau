--!strict

export type MapStyle = "Balanced" | "CQB" | "LongRange" | "Vertical" | "Mobility"

export type MapDef = {
	id: string,
	nameKey: string,
	style: MapStyle,
	difficulty: "Easy" | "Medium" | "Hard",
	originOffset: { number },
	sizeX: number,
	sizeZ: number,
	hazardFloor: boolean,
	explosiveCanisters: number,
	canisterHp: number,
	canisterDamage: number,
	features: { string },
}

local Maps: { MapDef } = {
	{
		id = "sky_court",
		nameKey = "map_sky_court",
		style = "Balanced",
		difficulty = "Easy",
		originOffset = { 0, 120, 420 },
		sizeX = 140,
		sizeZ = 180,
		hazardFloor = false,
		explosiveCanisters = 0,
		canisterHp = 0,
		canisterDamage = 0,
		features = { "mirrored_grid", "twin_slide_ramps", "mid_cover_monoliths", "spectator_glass_perimeter" },
	},
	{
		id = "neon_blocks",
		nameKey = "map_neon_blocks",
		style = "CQB",
		difficulty = "Medium",
		originOffset = { 340, 120, 420 },
		sizeX = 120,
		sizeZ = 136,
		hazardFloor = false,
		explosiveCanisters = 0,
		canisterHp = 0,
		canisterDamage = 0,
		features = { "mirrored_cqb_maze", "corner_box_rooms", "4_jump_pads", "modular_crate_clusters" },
	},
	{
		id = "vista_bridge",
		nameKey = "map_vista_bridge",
		style = "LongRange",
		difficulty = "Easy",
		originOffset = { -340, 120, 420 },
		sizeX = 110,
		sizeZ = 240,
		hazardFloor = false,
		explosiveCanisters = 0,
		canisterHp = 0,
		canisterDamage = 0,
		features = { "central_climbable_bus", "roadside_barriers", "suspension_pylons", "team_gantries" },
	},
	{
		id = "harbor_docks",
		nameKey = "map_harbor_docks",
		style = "Vertical",
		difficulty = "Medium",
		originOffset = { 0, 120, 760 },
		sizeX = 180,
		sizeZ = 220,
		hazardFloor = true,
		explosiveCanisters = 4,
		canisterHp = 50,
		canisterDamage = 75,
		features = { "4_two_story_warehouses", "sniper_windows", "center_shipping_containers", "4_explosive_canisters", "hazard_water_border" },
	},
	{
		id = "cross_plaza",
		nameKey = "map_cross_plaza",
		style = "Mobility",
		difficulty = "Medium",
		originOffset = { 340, 120, 760 },
		sizeX = 200,
		sizeZ = 200,
		hazardFloor = false,
		explosiveCanisters = 0,
		canisterHp = 0,
		canisterDamage = 0,
		features = { "4_elevated_quadrants", "central_sky_bridges", "overlook_tower", "4_corner_jump_pads", "4_diagonal_slide_ramps" },
	},
}

local ById: { [string]: MapDef } = {}
for _, m in Maps do
	ById[m.id] = m
end

local MapRegistry = {}
MapRegistry.Maps = Maps
MapRegistry.ById = ById

function MapRegistry.Get(mapId: string): MapDef
	return ById[mapId] or Maps[1]
end

return table.freeze(MapRegistry)
