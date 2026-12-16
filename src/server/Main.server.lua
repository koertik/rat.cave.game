-- Entry point: builds remotes, state, and all systems; runs the game loops.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Constants = require(ReplicatedStorage.Shared.Constants)

local function ensureFolder(parent, name)
	local f = parent:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = parent
	end
	return f
end

ensureFolder(workspace, "Tiles")
ensureFolder(workspace, "Enemies")
ensureFolder(workspace, "Animals")
ensureFolder(workspace, "NPCs")
ensureFolder(workspace, "Projectiles")

local remotesFolder = ensureFolder(ReplicatedStorage, "Remotes")
local function remote(name)
	local r = remotesFolder:FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = remotesFolder
	end
	return r
end

local remotes = {
	SetOverview = remote("SetOverview"), -- S->C: (active, bounds) toggle map camera
	OfferTiles = remote("OfferTiles"), -- S->C: { options } 3 tile choices
	ChooseTile = remote("ChooseTile"), -- C->S: chosen tile type id
	Attack = remote("Attack"), -- C->S: player used class tool
	ShowClassSelect = remote("ShowClassSelect"), -- S->C
	ChooseClass = remote("ChooseClass"), -- C->S: class id
	GameStateUpdate = remote("GameStateUpdate"), -- S->C: scoreboard payload
	AnimalSaved = remote("AnimalSaved"), -- S->C: (playerName, saved, multiplier)
	GameWon = remote("GameWon"), -- S->C: winner name
}

local GameState = require(ServerScriptService.Server.GameState)
local Factory = require(ServerScriptService.Server.PlaceholderFactory)
local TileSystem = require(ServerScriptService.Server.TileSystem)
local EnemySystem = require(ServerScriptService.Server.EnemySystem)
local AnimalSystem = require(ServerScriptService.Server.AnimalSystem)
local NpcSystem = require(ServerScriptService.Server.NpcSystem)
local ClassSystem = require(ServerScriptService.Server.ClassSystem)
local Combat = require(ServerScriptService.Server.CombatServer)

local state = GameState.New()

local function broadcastState()
	remotes.GameStateUpdate:FireAllClients({
		placed = state.placedCount,
		max = Constants.MaxTiles,
		animals = state.animalsSaved,
		multiplier = state.multiplier,
		score = state.score,
		won = state.gameWon,
	})
end

local ctx = {
	state = state,
	remotes = remotes,
	Factory = Factory,
	TileSystem = TileSystem,
	EnemySystem = EnemySystem,
	AnimalSystem = AnimalSystem,
	NpcSystem = NpcSystem,
	ClassSystem = ClassSystem,
	Combat = Combat,
	broadcastState = broadcastState,
}

-- entrance tile
TileSystem.PlaceTile(ctx, 0, 0, "plain")
NpcSystem.SpawnVillagers(ctx, 3)
EnemySystem.Start(ctx)
AnimalSystem.Start(ctx)
NpcSystem.Start(ctx)

-- players
Players.PlayerAdded:Connect(function(player)
	ClassSystem.OnPlayerAdded(ctx, player)
	remotes.ShowClassSelect:FireClient(player)
end)
for _, player in ipairs(Players:GetPlayers()) do
	ClassSystem.OnPlayerAdded(ctx, player)
	remotes.ShowClassSelect:FireClient(player)
end

Players.PlayerRemoving:Connect(function(player)
	state.players[player.UserId] = nil
	state.pendingOffers[player.UserId] = nil
end)

remotes.ChooseClass.OnServerEvent:Connect(function(player, classId)
	ClassSystem.ChooseClass(ctx, player, classId)
end)

remotes.Attack.OnServerEvent:Connect(function(player)
	Combat.HandleAttack(ctx, player)
end)

-- choosing a tile on an open edge
remotes.ChooseTile.OnServerEvent:Connect(function(player, typeId)
	local pending = state.pendingOffers[player.UserId]
	if not pending then
		return
	end
	if not table.find(pending.options, typeId) then
		return
	end
	local dir = Constants.Directions[pending.dir]
	local gx = pending.gx + dir.X
	local gz = pending.gz + dir.Z
	state.pendingOffers[player.UserId] = nil
	if state.tiles[TileSystem.key(gx, gz)] then
		remotes.SetOverview:FireClient(player, false)
		return
	end
	TileSystem.PlaceTile(ctx, gx, gz, typeId)
	remotes.SetOverview:FireClient(player, false)
	-- if another player was waiting on the edge we just filled, cancel their offer
	for userId, p in pairs(state.pendingOffers) do
		if p.gx == gx and p.gz == gz then
			state.pendingOffers[userId] = nil
			local other = Players:GetPlayerByUserId(userId)
			if other then
				remotes.SetOverview:FireClient(other, false)
			end
		end
	end
end)

-- edge detection: walking to an open edge triggers the overview camera + offers
task.spawn(function()
	while true do
		task.wait(0.3)
		for _, player in ipairs(Players:GetPlayers()) do
			if state.pendingOffers[player.UserId] or state.gameWon then
				continue
			end
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not root then
				continue
			end
			local tile, gx, gz = TileSystem.GetTileAtPosition(state, root.Position)
			if not tile then
				continue
			end
			for _, dirName in ipairs(Constants.DirectionNames) do
				if TileSystem.IsEdgeOpen(state, gx, gz, dirName) then
					local edgePos = Factory.gridToWorld(gx, gz) + Constants.Directions[dirName] * (Constants.TileSize / 2)
					if (root.Position - edgePos).Magnitude < Constants.EdgeTriggerDistance then
						local options = TileSystem.GenerateOffers(state)
						state.pendingOffers[player.UserId] = { gx = gx, gz = gz, dir = dirName, options = options }
						local bounds = TileSystem.GetBounds(state)
						remotes.OfferTiles:FireClient(player, { options = options })
						remotes.SetOverview:FireClient(player, true, bounds)
						break
					end
				end
			end
		end
	end
end)

-- trap tiles damage anything standing on them
task.spawn(function()
	while true do
		task.wait(Constants.TrapInterval)
		for _, tile in pairs(state.tiles) do
			if tile.type == "trap" and tile.model.Parent then
				local detector = tile.model:FindFirstChild("TrapDetector")
				if detector then
					local center = detector.Position
					local half = Constants.TileSize / 2 - 3
					for _, player in ipairs(Players:GetPlayers()) do
						local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
						if root and math.abs(root.Position.X - center.X) < half and math.abs(root.Position.Z - center.Z) < half then
							local hum = player.Character:FindFirstChild("Humanoid")
							if hum then
								Combat.DamageHumanoid(ctx, hum, Constants.TrapDamage, nil)
							end
						end
					end
					for _, npc in ipairs(state.npcs) do
						local nr = npc.model.PrimaryPart
						if nr and math.abs(nr.Position.X - center.X) < half and math.abs(nr.Position.Z - center.Z) < half then
							Combat.DamageHumanoid(ctx, npc.humanoid, Constants.TrapDamage, nil)
						end
					end
				end
			end
		end
	end
end)

-- bridge pits: falling in teleports the player back to their tile
task.spawn(function()
	while true do
		task.wait(0.2)
		for _, player in ipairs(Players:GetPlayers()) do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root and root.Position.Y < -5 then
				local tile, gx, gz = TileSystem.GetTileAtPosition(state, Vector3.new(root.Position.X, 0, root.Position.Z))
				if not tile then
					tile, gx, gz = state.tiles[TileSystem.key(0, 0)], 0, 0
				end
				root.CFrame = CFrame.new(Factory.gridToWorld(gx, gz) + Vector3.new(0, 3, 0))
				local hum = player.Character:FindFirstChild("Humanoid")
				if hum then
					Combat.DamageHumanoid(ctx, hum, 15, nil)
				end
			end
		end
	end
end)

-- periodic scoreboard refresh (score changes between placements)
task.spawn(function()
	while true do
		task.wait(2)
		broadcastState()
	end
end)

broadcastState()
