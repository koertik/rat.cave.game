-- Central mutable game state, created and owned by Main.
local function newState()
	return {
		tiles = {}, -- ["gx,gz"] = { gx, gz, type, model, placedOrder }
		placedCount = 0,
		animalsPlaced = 0,
		animalsSaved = 0,
		score = 0,
		multiplier = 1,
		gameWon = false,
		endTile = nil,
		pendingOffers = {}, -- [userId] = { gx, gz, dir, options }
		players = {}, -- [userId] = { class, attackReady }
		enemies = {}, -- list of { model, humanoid, def, kind, lastAttack }
		animals = {}, -- list of { model, tileKey }
		npcs = {}, -- list of { model, humanoid }
		spawners = {}, -- list of { tile, kind, nextSpawn }
	}
end

return { New = newState }
