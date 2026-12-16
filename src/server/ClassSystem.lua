-- Player classes: selection, stat application, tool granting, respawns.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Constants = require(ReplicatedStorage.Shared.Constants)
local ClassDefs = require(ReplicatedStorage.Shared.ClassDefinitions)

local ClassSystem = {}

local function applyToCharacter(ctx, player, character)
	local state = ctx.state
	local entry = state.players[player.UserId]
	local classId = (entry and entry.class) or "knight"
	local def = ClassDefs[classId] or ClassDefs.knight

	character:SetAttribute("Faction", "player")
	local humanoid = character:WaitForChild("Humanoid")
	humanoid.MaxHealth = def.health
	humanoid.Health = def.health
	humanoid.WalkSpeed = def.speed

	for _, tool in ipairs(player.Backpack:GetChildren()) do
		tool:Destroy()
	end
	local tool = ctx.Factory.CreateTool(def.tool)
	tool.Parent = player.Backpack

	humanoid.Died:Connect(function()
		if state.gameWon then
			return
		end
		task.delay(Constants.RespawnTime, function()
			if player.Parent then
				player:LoadCharacter()
			end
		end)
	end)
end

function ClassSystem.OnPlayerAdded(ctx, player)
	ctx.state.players[player.UserId] = { class = nil, attackReady = 0 }
	player.CharacterAdded:Connect(function(character)
		applyToCharacter(ctx, player, character)
	end)
end

function ClassSystem.ChooseClass(ctx, player, classId)
	local entry = ctx.state.players[player.UserId]
	if not entry or not ClassDefs[classId] then
		return
	end
	entry.class = classId
	if player.Character then
		applyToCharacter(ctx, player, player.Character)
	end
end

return ClassSystem
