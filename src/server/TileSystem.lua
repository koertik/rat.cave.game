-- Grid-based tile placement: open edges, weighted offers, and placement effects.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Constants = require(ReplicatedStorage.Shared.Constants)
local TileDefs = require(ReplicatedStorage.Shared.TileDefinitions)

local TileSystem = {}

function TileSystem.key(gx, gz)
	return gx .. "," .. gz
end

function TileSystem.neighborKey(gx, gz, dirName)
	local d = Constants.Directions[dirName]
	return TileSystem.key(gx + d.X, gz + d.Z)
end

function TileSystem.HasNeighbor(state, gx, gz, dirName)
	return state.tiles[TileSystem.neighborKey(gx, gz, dirName)]
end

-- An edge is expandable when no tile is there yet and we still have tile budget.
function TileSystem.IsEdgeOpen(state, gx, gz, dirName)
	if state.tiles[TileSystem.neighborKey(gx, gz, dirName)] then
		return false
	end
	return state.placedCount < Constants.MaxTiles
end

function TileSystem.GetTileAtPosition(state, pos)
	local gx = math.floor(pos.X / Constants.TileSize + 0.5)
	local gz = math.floor(pos.Z / Constants.TileSize + 0.5)
	return state.tiles[TileSystem.key(gx, gz)], gx, gz
end

function TileSystem.GetBounds(state)
	local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
	for _, tile in pairs(state.tiles) do
		minX = math.min(minX, tile.gx)
		maxX = math.max(maxX, tile.gx)
		minZ = math.min(minZ, tile.gz)
		maxZ = math.max(maxZ, tile.gz)
	end
	if minX == math.huge then
		minX, maxX, minZ, maxZ = 0, 0, 0, 0
	end
	-- convert to world studs
	return {
		minX = minX * Constants.TileSize,
		maxX = (maxX + 1) * Constants.TileSize,
		minZ = minZ * Constants.TileSize,
		maxZ = (maxZ + 1) * Constants.TileSize,
	}
end

local function countPlaced(state, typeId)
	local n = 0
	for _, tile in pairs(state.tiles) do
		if tile.type == typeId then
			n += 1
		end
	end
	return n
end

local function weightedPick(state)
	local available = {}
	local total = 0
	for _, def in pairs(TileDefs.Types) do
		if def.id ~= "end" and not (def.maxPlaced and countPlaced(state, def.id) >= def.maxPlaced) then
			table.insert(available, def)
			total += def.weight
		end
	end
	if #available == 0 then
		return "plain"
	end
	local r = math.random() * total
	for _, def in ipairs(available) do
		r -= def.weight
		if r <= 0 then
			return def.id
		end
	end
	return available[#available].id
end

-- Returns a list of 3 tile type ids offered for the next placement.
-- The 50th (final) tile is always forced to be the end tile.
function TileSystem.GenerateOffers(state)
	if state.placedCount >= Constants.MaxTiles - 1 then
		return { "end", weightedPick(state), weightedPick(state) }
	end
	local options = {}
	local used = {}
	local guard = 0
	while #options < Constants.OffersPerEdge and guard < 50 do
		guard += 1
		local id = weightedPick(state)
		if not used[id] then
			used[id] = true
			table.insert(options, id)
		end
	end
	return options
end

local function randomPointInTile(gx, gz, Factory)
	local center = Factory.gridToWorld(gx, gz)
	local half = Constants.TileSize / 2 - 5
	return center + Vector3.new(math.random(-half, half), 1, math.random(-half, half))
end

-- Places a tile at grid position and runs its placement effect.
-- ctx: { state, Factory, EnemySystem, AnimalSystem, broadcastState }
function TileSystem.PlaceTile(ctx, gx, gz, typeId)
	local state = ctx.state
	if state.tiles[TileSystem.key(gx, gz)] then
		return nil
	end

	local openEdges = {}
	for _, dirName in ipairs(Constants.DirectionNames) do
		openEdges[dirName] = TileSystem.HasNeighbor(state, gx, gz, dirName) ~= nil
			or state.placedCount < Constants.MaxTiles
	end

	local model = ctx.Factory.CreateTile(typeId, gx, gz, openEdges)
	model.Parent = workspace:WaitForChild("Tiles")

	local tile = {
		gx = gx,
		gz = gz,
		type = typeId,
		model = model,
		placedOrder = state.placedCount + 1,
	}
	state.tiles[TileSystem.key(gx, gz)] = tile
	state.placedCount += 1

	-- open the shared walls between this tile and its neighbors
	for _, dirName in ipairs(Constants.DirectionNames) do
		local neighbor = TileSystem.HasNeighbor(state, gx, gz, dirName)
		if neighbor and neighbor.model then
			local wall = neighbor.model:FindFirstChild("Wall_" .. Constants.Opposite[dirName])
			if wall then
				wall:Destroy()
			end
		end
	end

	-- placement effects per tile type
	if typeId == "enemies" then
		local kinds = { "swordsman", "archer", "bomber" }
		local n = math.random(3, 5)
		for i = 1, n do
			local kind = kinds[math.random(#kinds)]
			ctx.EnemySystem.SpawnEnemy(ctx, kind, randomPointInTile(gx, gz, ctx.Factory))
		end
	elseif typeId:match("^spawner_") then
		ctx.EnemySystem.RegisterSpawner(ctx, tile, typeId:sub(9))
	elseif typeId == "animal" then
		state.animalsPlaced += 1
		ctx.AnimalSystem.PlaceAnimal(ctx, tile)
	elseif typeId == "end" then
		state.endTile = tile
		local detector = model:FindFirstChild("TreasureDetector")
		if detector then
			detector.Touched:Connect(function(hit)
				if state.gameWon then
					return
				end
				local player = game:GetService("Players"):GetPlayerFromCharacter(hit.Parent)
				if player then
					state.gameWon = true
					ctx.remotes.GameWon:FireAllClients(player.Name)
				end
			end)
		end
	end

	if ctx.broadcastState then
		ctx.broadcastState()
	end
	return tile
end

return TileSystem
