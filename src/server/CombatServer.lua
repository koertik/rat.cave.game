-- Server-authoritative combat: melee arcs, projectiles, and medic healing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Constants = require(ReplicatedStorage.Shared.Constants)
local ClassDefs = require(ReplicatedStorage.Shared.ClassDefinitions)

local Combat = {}

function Combat.DamageHumanoid(ctx, humanoid, amount, sourcePlayer)
	if humanoid.Health <= 0 then
		return
	end
	if sourcePlayer then
		humanoid:SetAttribute("LastHitBy", sourcePlayer.UserId)
	end
	humanoid.Health -= amount
end

-- Called from the Attack remote when a player activates their class tool.
function Combat.HandleAttack(ctx, player)
	local state = ctx.state
	local entry = state.players[player.UserId]
	if not entry then
		return
	end
	local classId = entry.class or "knight"
	local def = ClassDefs[classId] or ClassDefs.knight
	if tick() < entry.attackReady then
		return
	end
	entry.attackReady = tick() + def.cooldown

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local origin = root.Position
	local dir = root.CFrame.LookVector

	if def.projectile then
		ctx.EnemySystem.SpawnProjectile(ctx, origin + dir * 4 + Vector3.new(0, 1, 0), dir, def.projectileSpeed, def.damage, "player", player)
		return
	end

	if def.heal then
		-- medic: heal nearby allies, scratch enemies in range
		for _, other in ipairs(game:GetService("Players"):GetPlayers()) do
			local oc = other.Character
			local oh = oc and oc:FindFirstChild("Humanoid")
			local oroot = oc and oc:FindFirstChild("HumanoidRootPart")
			if oh and oroot and (oroot.Position - origin).Magnitude <= def.healRadius then
				oh.Health = math.min(oh.MaxHealth, oh.Health + def.heal)
			end
		end
		for _, npc in ipairs(state.npcs) do
			local nr = npc.model.PrimaryPart
			if nr and (nr.Position - origin).Magnitude <= def.healRadius then
				npc.humanoid.Health = math.min(npc.humanoid.MaxHealth, npc.humanoid.Health + def.heal)
			end
		end
	end

	-- melee arc hit (also used by medic's weak staff poke)
	for _, enemy in ipairs(state.enemies) do
		local eroot = enemy.model.PrimaryPart
		if eroot then
			local toEnemy = eroot.Position - origin
			local dist = toEnemy.Magnitude
			if dist <= def.range and toEnemy.Unit:Dot(dir) > 0.3 then
				Combat.DamageHumanoid(ctx, enemy.humanoid, def.damage, player)
			end
		end
	end
end

return Combat
