-- Enemy spawning, AI, projectiles, and spawner tiles.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Constants = require(ReplicatedStorage.Shared.Constants)
local EnemyDefs = require(ReplicatedStorage.Shared.EnemyDefinitions)

local EnemySystem = {}

local function removeEnemy(state, enemy)
	for i, e in ipairs(state.enemies) do
		if e == enemy then
			table.remove(state.enemies, i)
			return
		end
	end
end

function EnemySystem.SpawnEnemy(ctx, kind, position)
	local state = ctx.state
	local def = EnemyDefs[kind]
	if not def then
		return nil
	end
	local model, humanoid = ctx.Factory.CreateEnemy(kind, def)
	model:SetAttribute("EnemyKind", kind)
	model:PivotTo(CFrame.new(position + Vector3.new(0, 2, 0)))
	model.Parent = workspace:WaitForChild("Enemies")

	local enemy = {
		model = model,
		humanoid = humanoid,
		def = def,
		kind = kind,
		lastAttack = 0,
	}
	table.insert(state.enemies, enemy)

	humanoid.Died:Connect(function()
		removeEnemy(state, enemy)
		local killerId = humanoid:GetAttribute("LastHitBy")
		if killerId then
			state.score += math.round(def.score * state.multiplier)
			if ctx.broadcastState then
				ctx.broadcastState()
			end
		end
		task.delay(1, function()
			model:Destroy()
		end)
	end)

	return enemy
end

function EnemySystem.RegisterSpawner(ctx, tile, kind)
	local state = ctx.state
	table.insert(state.spawners, {
		tile = tile,
		kind = kind,
		nextSpawn = tick() + 2,
	})
end

local function countSpawnerEnemies(state, tile)
	local n = 0
	for _, e in ipairs(state.enemies) do
		if e.model:GetAttribute("SpawnerTile") == tile.model then
			n += 1
		end
	end
	return n
end

function EnemySystem.SpawnProjectile(ctx, origin, direction, speed, damage, faction, ownerPlayer)
	local proj = ctx.Factory.CreateProjectile(faction)
	proj.CFrame = CFrame.new(origin)
	proj:SetAttribute("Damage", damage)
	local attachment = Instance.new("Attachment")
	attachment.Parent = proj
	local velocity = Instance.new("LinearVelocity")
	velocity.Attachment0 = attachment
	velocity.VectorVelocity = direction.Unit * speed
	velocity.MaxForce = math.huge
	velocity.Parent = proj
	proj.Parent = workspace:WaitForChild("Projectiles")

	proj.Touched:Connect(function(hit)
		if proj:GetAttribute("Spent") then
			return
		end
		local hitModel = hit.Parent
		if hitModel and hitModel:IsA("Model") then
			local factionAttr = hitModel:GetAttribute("Faction")
			if factionAttr and factionAttr ~= proj:GetAttribute("Faction") then
				local hum = hitModel:FindFirstChild("Humanoid")
				if hum and hum.Health > 0 then
					ctx.Combat.DamageHumanoid(ctx, hum, proj:GetAttribute("Damage"), ownerPlayer)
				end
			end
		end
		proj:SetAttribute("Spent", true)
		proj:Destroy()
	end)
	task.delay(4, function()
		if proj.Parent then
			proj:Destroy()
		end
	end)
	return proj
end

local function findNearestTarget(ctx, fromPos)
	local best, bestDist = nil, Constants.EnemyLeashRange
	local function consider(model)
		local hum = model:FindFirstChild("Humanoid")
		if not hum or hum.Health <= 0 then
			return
		end
		local root = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		local d = (root.Position - fromPos).Magnitude
		if d < bestDist then
			bestDist = d
			best = model
		end
	end
	for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
		if player.Character then
			consider(player.Character)
		end
	end
	for _, npc in ipairs(ctx.state.npcs) do
		consider(npc.model)
	end
	return best, bestDist
end

local function attack(ctx, enemy, target)
	local def = enemy.def
	local root = enemy.model.PrimaryPart
	local targetRoot = target.PrimaryPart or target:FindFirstChild("HumanoidRootPart")
	if not root or not targetRoot then
		return
	end
	if enemy.kind == "bomber" then
		-- explode: AoE damage, then the bomber dies
		for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
			local char = player.Character
			if char and char:FindFirstChild("Humanoid") and (char.PrimaryPart.Position - root.Position).Magnitude <= def.explosionRadius then
				ctx.Combat.DamageHumanoid(ctx, char.Humanoid, def.damage, nil)
			end
		end
		for _, npc in ipairs(ctx.state.npcs) do
			local nr = npc.model.PrimaryPart
			if nr and (nr.Position - root.Position).Magnitude <= def.explosionRadius then
				ctx.Combat.DamageHumanoid(ctx, npc.humanoid, def.damage, nil)
			end
		end
		enemy.humanoid.Health = 0
	elseif enemy.kind == "archer" then
		local dir = (targetRoot.Position - root.Position)
		EnemySystem.SpawnProjectile(ctx, root.Position + dir.Unit * 3, dir, def.projectileSpeed, def.damage, "enemy", nil)
	else -- swordsman melee
		local hum = target:FindFirstChild("Humanoid")
		if hum then
			ctx.Combat.DamageHumanoid(ctx, hum, def.damage, nil)
		end
	end
end

function EnemySystem.Start(ctx)
	-- main AI loop
	task.spawn(function()
		while true do
			task.wait(0.25)
			for _, enemy in ipairs(ctx.state.enemies) do
				if enemy.humanoid.Health > 0 and enemy.model.Parent then
					local root = enemy.model.PrimaryPart
					if root then
						local target, dist = findNearestTarget(ctx, root.Position)
						if target then
							if dist > enemy.def.range then
								enemy.humanoid:MoveTo(target.PrimaryPart.Position)
							else
								if tick() - enemy.lastAttack >= enemy.def.cooldown then
									enemy.lastAttack = tick()
									attack(ctx, enemy, target)
								end
							end
						end
					end
				end
			end
		end
	end)

	-- spawner tiles periodically produce enemies
	task.spawn(function()
		while true do
			task.wait(1)
			for _, spawner in ipairs(ctx.state.spawners) do
				if tick() >= spawner.nextSpawn then
					spawner.nextSpawn = tick() + Constants.SpawnerInterval
					if spawner.tile.model.Parent and countSpawnerEnemies(ctx.state, spawner.tile) < Constants.SpawnerCap then
						local center = ctx.Factory.gridToWorld(spawner.tile.gx, spawner.tile.gz)
						local pos = center + Vector3.new(math.random(-10, 10), 1, math.random(-10, 10))
						local enemy = EnemySystem.SpawnEnemy(ctx, spawner.kind, pos)
						if enemy then
							enemy.model:SetAttribute("SpawnerTile", spawner.tile.model)
						end
					end
				end
			end
		end
	end)
end

return EnemySystem
