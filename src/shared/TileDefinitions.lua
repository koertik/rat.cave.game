-- Pure data describing every tile type. Safe to require from client and server.
-- To add a new tile: add an entry here, then handle its effect in TileSystem.PlaceTile.
local Constants = require(script.Parent.Constants)

return {
	Types = {
		plain = {
			id = "plain",
			name = "Cave Floor",
			description = "A safe stretch of cave floor.",
			weight = 30,
		},
		enemies = {
			id = "enemies",
			name = "Infested Chamber",
			description = "Enemies burst out when this tile is placed!",
			weight = 18,
		},
		trap = {
			id = "trap",
			name = "Spike Trap",
			description = "Spikes erupt and damage anyone standing on it.",
			weight = 12,
		},
		spawner_swordsman = {
			id = "spawner_swordsman",
			name = "Swordsman Spawner",
			description = "Periodically spawns swordsmen.",
			weight = 12,
		},
		spawner_archer = {
			id = "spawner_archer",
			name = "Archer Spawner",
			description = "Periodically spawns archers.",
			weight = 12,
		},
		spawner_bomber = {
			id = "spawner_bomber",
			name = "Bomber Spawner",
			description = "Periodically spawns bombers.",
			weight = 8,
		},
		bridge = {
			id = "bridge",
			name = "Old Bridge",
			description = "Narrow planks over a pit. Don't fall in!",
			weight = 10,
		},
		animal = {
			id = "animal",
			name = "Animal Rescue",
			description = "A cute animal is trapped here. Touch it to save it and boost your multiplier!",
			weight = 6,
			maxPlaced = Constants.AnimalTileCount,
		},
		["end"] = {
			id = "end",
			name = "The Deep Treasure",
			description = "The final tile. Reach the treasure to win!",
			weight = 0, -- never offered randomly; forced as the last tile
		},
	},
}
