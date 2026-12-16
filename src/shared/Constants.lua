-- Central tuning values for the whole game.
return {
	TileSize = 48, -- studs, width/depth of one tile
	TileHeight = 4,
	MaxTiles = 50, -- total tiles to place before the end tile
	OffersPerEdge = 3, -- how many tile choices are offered per open edge
	AnimalTileCount = 5, -- max animal-rescue tiles that can appear
	EdgeTriggerDistance = 6, -- how close to an open edge before the overview camera triggers
	AnimalMultiplierBonus = 0.5, -- each saved animal adds this to the score multiplier
	RespawnTime = 5,
	EnemyLeashRange = 80, -- enemies only chase targets within this distance
	SpawnerInterval = 4,
	SpawnerCap = 4, -- max live enemies per spawner tile
	TrapDamage = 10,
	TrapInterval = 0.5,

	Directions = {
		north = Vector3.new(0, 0, -1),
		south = Vector3.new(0, 0, 1),
		east = Vector3.new(1, 0, 0),
		west = Vector3.new(-1, 0, 0),
	},
	Opposite = {
		north = "south",
		south = "north",
		east = "west",
		west = "east",
	},
	DirectionNames = { "north", "south", "east", "west" },
}
