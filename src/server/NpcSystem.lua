-- Friendly villager NPCs that wander the built tiles. Enemies attack them too.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Constants = require(ReplicatedStorage.Shared.Constants)

local NpcSystem = {}

function NpcSystem.SpawnVillagers(ctx, count)
	local state = ctx.state
	for i = 1, count do
		local model, humanoid = ctx.Factory.CreateVillager()
		model:PivotTo(CFrame.new(ctx.Factory.gridToWorld(0, 0) + Vector3.new(math.random(-10, 10), 2, math.random(-10, 10))))
		model.Parent = workspace:WaitForChild("NPCs")
		table.insert(state.npcs, { model = model, humanoid = humanoid })
		humanoid.Died:Connect(function()
			task.delay(Constants.RespawnTime, function()
				if model.Parent then
					model:Destroy()
				end
				for j, npc in ipairs(state.npcs) do
					if npc.model == model then
						table.remove(state.npcs, j)
						break
					end
				end
				-- respawn a villager on a random existing tile
				local tiles = {}
				for _, tile in pairs(state.tiles) do
					table.insert(tiles, tile)
				end
				if #tiles > 0 then
					local tile = tiles[math.random(#tiles)]
					local m2, h2 = ctx.Factory.CreateVillager()
					m2:PivotTo(CFrame.new(ctx.Factory.gridToWorld(tile.gx, tile.gz) + Vector3.new(0, 2, 0)))
					m2.Parent = workspace:WaitForChild("NPCs")
					table.insert(state.npcs, { model = m2, humanoid = h2 })
				end
			end)
		end)
	end
end

function NpcSystem.Start(ctx)
	task.spawn(function()
		while true do
			task.wait(3)
			local state = ctx.state
			local tiles = {}
			for _, tile in pairs(state.tiles) do
				table.insert(tiles, tile)
			end
			if #tiles == 0 then
				continue
			end
			for _, npc in ipairs(state.npcs) do
				if npc.humanoid.Health > 0 and npc.model.Parent then
					local tile = tiles[math.random(#tiles)]
					local center = ctx.Factory.gridToWorld(tile.gx, tile.gz)
					local half = Constants.TileSize / 2 - 6
					npc.humanoid:MoveTo(center + Vector3.new(math.random(-half, half), 0, math.random(-half, half)))
				end
			end
		end
	end)
end

return NpcSystem
