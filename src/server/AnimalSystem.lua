-- Cute animals hidden in animal tiles. Touching one saves it and raises the
-- global score multiplier.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Constants = require(ReplicatedStorage.Shared.Constants)

local AnimalSystem = {}

function AnimalSystem.PlaceAnimal(ctx, tile)
	local state = ctx.state
	local center = ctx.Factory.gridToWorld(tile.gx, tile.gz)
	local model = ctx.Factory.CreateAnimal()
	model:PivotTo(CFrame.new(center + Vector3.new(math.random(-8, 8), 1.2, math.random(-8, 8))))
	model.Parent = workspace:WaitForChild("Animals")
	table.insert(state.animals, { model = model, tileKey = tile.gx .. "," .. tile.gz })
end

function AnimalSystem.Start(ctx)
	local Players = game:GetService("Players")
	task.spawn(function()
		while true do
			task.wait(0.3)
			local state = ctx.state
			for i = #state.animals, 1, -1 do
				local animal = state.animals[i]
				if not animal.model.Parent then
					table.remove(state.animals, i)
				else
					local pos = animal.model.PrimaryPart.Position
					for _, player in ipairs(Players:GetPlayers()) do
						local char = player.Character
						local root = char and char:FindFirstChild("HumanoidRootPart")
						if root and (root.Position - pos).Magnitude < 4 then
							table.remove(state.animals, i)
							state.animalsSaved += 1
							state.multiplier = 1 + Constants.AnimalMultiplierBonus * state.animalsSaved
							animal.model:Destroy()
							ctx.remotes.AnimalSaved:FireAllClients(player.Name, state.animalsSaved, state.multiplier)
							if ctx.broadcastState then
								ctx.broadcastState()
							end
							break
						end
					end
				end
			end
		end
	end)
end

return AnimalSystem
