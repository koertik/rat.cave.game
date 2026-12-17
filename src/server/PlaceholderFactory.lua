-- Builds placeholder models entirely from code so the game is fully playable
-- before any real 3D models exist. To swap in real assets later, replace the
-- model built in each function with a clone of your asset (keep the same Name
-- and Attribute conventions documented in README.md).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Constants = require(ReplicatedStorage.Shared.Constants)

local Factory = {}

local function makePart(props)
	local p = Instance.new("Part")
	for k, v in pairs(props) do
		p[k] = v
	end
	return p
end

function Factory.gridToWorld(gx, gz)
	return Vector3.new(gx * Constants.TileSize, 0, gz * Constants.TileSize)
end

local TILE_COLORS = {
	plain = Color3.fromRGB(96, 76, 64),
	enemies = Color3.fromRGB(112, 52, 52),
	trap = Color3.fromRGB(74, 74, 86),
	spawner_swordsman = Color3.fromRGB(126, 64, 64),
	spawner_archer = Color3.fromRGB(64, 104, 64),
	spawner_bomber = Color3.fromRGB(64, 64, 128),
	bridge = Color3.fromRGB(128, 96, 54),
	animal = Color3.fromRGB(84, 116, 84),
	["end"] = Color3.fromRGB(156, 126, 44),
}

-- openEdges: set of direction names that get NO wall (passage or expandable edge)
function Factory.CreateTile(tileType, gx, gz, openEdges)
	local size = Constants.TileSize
	local center = Factory.gridToWorld(gx, gz)

	local model = Instance.new("Model")
	model.Name = string.format("Tile_%s_%d_%d", tileType, gx, gz)
	model:SetAttribute("TileType", tileType)
	model:SetAttribute("GridX", gx)
	model:SetAttribute("GridZ", gz)

	local floor = makePart({
		Name = "Floor",
		Size = Vector3.new(size, Constants.TileHeight, size),
		Position = center + Vector3.new(0, -Constants.TileHeight / 2, 0),
		Anchored = true,
		Color = TILE_COLORS[tileType] or TILE_COLORS.plain,
		Material = Enum.Material.Rock,
	})
	floor.Parent = model
	model.PrimaryPart = floor

	for dirName, dir in pairs(Constants.Directions) do
		if not openEdges[dirName] then
			local isX = dir.X ~= 0
			local wall = makePart({
				Name = "Wall_" .. dirName,
				Size = isX and Vector3.new(2, 12, size) or Vector3.new(size, 12, 2),
				Anchored = true,
				Color = Color3.fromRGB(52, 42, 36),
				Material = Enum.Material.Slate,
			})
			local off = dir * (size / 2 - 1)
			wall.Position = center + Vector3.new(off.X, 6 - Constants.TileHeight / 2, off.Z)
			wall.Parent = model
		end
	end

	if tileType == "trap" then
		for i = 1, 8 do
			local spike = makePart({
				Name = "Spike",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(1.2, 3, 1.2),
				Anchored = true,
				Color = Color3.fromRGB(190, 190, 200),
				Material = Enum.Material.Metal,
			})
			spike.CFrame = CFrame.new(center + Vector3.new(math.random(-size / 2 + 6, size / 2 - 6), 1.5, math.random(-size / 2 + 6, size / 2 - 6)))
				spike.Rotation = Vector3.new(0, 0, 90)
			spike.Parent = model
		end
		local detector = makePart({
			Name = "TrapDetector",
			Size = Vector3.new(size - 6, 3, size - 6),
			Position = center + Vector3.new(0, 1.5, 0),
			Anchored = true,
			CanCollide = false,
			Transparency = 1,
		})
		detector.Parent = model
	elseif tileType == "bridge" then
		local pit = makePart({
			Name = "Pit",
			Size = Vector3.new(size, 1, 10),
			Position = center + Vector3.new(0, -8, 0),
			Anchored = true,
			Color = Color3.fromRGB(10, 8, 8),
		})
		pit.Parent = model
		for i = -1, 1 do
			local plank = makePart({
				Name = "Plank",
				Size = Vector3.new(size, 1.2, 2.4),
				Position = center + Vector3.new(0, 0.1, i * 12),
				Anchored = true,
				Color = Color3.fromRGB(150, 110, 60),
				Material = Enum.Material.Wood,
			})
			plank.Parent = model
		end
		local detector = makePart({
			Name = "PitDetector",
			Size = Vector3.new(size - 4, 2, 9),
			Position = center + Vector3.new(0, 0.5, 0),
			Anchored = true,
			CanCollide = false,
			Transparency = 1,
		})
		detector.Parent = model
	elseif tileType:match("^spawner_") then
		local kind = tileType:sub(9)
		local obelisk = makePart({
			Name = "Spawner",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(12, 5, 5),
			Position = center + Vector3.new(size / 2 - 7, 2.5, size / 2 - 7),
			Anchored = true,
			Color = Color3.fromRGB(40, 34, 46),
			Material = Enum.Material.Neon,
		})
		obelisk.Parent = model
		model:SetAttribute("SpawnerKind", kind)
	elseif tileType == "end" then
		local chest = makePart({
			Name = "TreasureChest",
			Size = Vector3.new(7, 4, 5),
			Position = center + Vector3.new(0, 2, 0),
			Anchored = true,
			Color = Color3.fromRGB(120, 84, 30),
			Material = Enum.Material.Wood,
		})
		chest.Parent = model
		local gold = makePart({
			Name = "Gold",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(4, 4, 4),
			Position = center + Vector3.new(0, 5, 0),
			Anchored = true,
			Color = Color3.fromRGB(255, 215, 0),
			Material = Enum.Material.Neon,
		})
		gold.Parent = model
		local detector = makePart({
			Name = "TreasureDetector",
			Size = Vector3.new(10, 10, 10),
			Position = center + Vector3.new(0, 4, 0),
			Anchored = true,
			CanCollide = false,
			Transparency = 1,
		})
		detector.Parent = model
	end

	return model
end

local function buildHumanoidBody(model, bodyColor, scale)
	local s = scale or 1
	local hrp = makePart({
		Name = "HumanoidRootPart",
		Size = Vector3.new(2 * s, 2 * s, 1 * s),
		Color = bodyColor,
		CanCollide = true,
	})
	local head = makePart({
		Name = "Head",
		Size = Vector3.new(1.4 * s, 1.4 * s, 1.4 * s),
		Position = Vector3.new(0, 2.1 * s, 0),
		Color = bodyColor,
		CanCollide = true,
	})
	head.Parent = model
	hrp.Parent = model
	model.PrimaryPart = hrp

	local humanoid = Instance.new("Humanoid")
	humanoid.AutoRotate = true
	humanoid.Parent = model
	return humanoid, hrp
end

function Factory.CreateEnemy(kind, def)
	local model = Instance.new("Model")
	model.Name = "Enemy_" .. kind
	model:SetAttribute("Faction", "enemy")
	local humanoid, hrp = buildHumanoidBody(model, def.color)
	humanoid.MaxHealth = def.health
	humanoid.Health = def.health
	humanoid.WalkSpeed = def.speed
	return model, humanoid, hrp
end

function Factory.CreateAnimal()
	local model = Instance.new("Model")
	model.Name = "CuteAnimal"
	model:SetAttribute("Faction", "animal")
	local body = makePart({
		Name = "Body",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(2.4, 2.4, 2.4),
		Color = Color3.fromRGB(255, 200, 220),
		CanCollide = true,
	})
	body.Parent = model
	local head = makePart({
		Name = "Head",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(1.6, 1.6, 1.6),
		Position = Vector3.new(0, 1.6, -0.8),
		Color = Color3.fromRGB(255, 215, 230),
	})
	head.Parent = model
	model.PrimaryPart = body
	local humanoid = Instance.new("Humanoid")
	humanoid.WalkSpeed = 0
	humanoid.Parent = model
	return model
end

function Factory.CreateVillager()
	local model = Instance.new("Model")
	model.Name = "Villager"
	model:SetAttribute("Faction", "npc")
	local humanoid, hrp = buildHumanoidBody(model, Color3.fromRGB(90, 130, 200))
	humanoid.MaxHealth = 50
	humanoid.Health = 50
	humanoid.WalkSpeed = 8
	return model, humanoid, hrp
end

function Factory.CreateProjectile(faction)
	local p = makePart({
		Name = "Projectile",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(1, 1, 1),
		Color = Color3.fromRGB(255, 240, 120),
		Material = Enum.Material.Neon,
		CanCollide = true,
	})
	p:SetAttribute("Faction", faction)
	return p
end

function Factory.CreateTool(toolName)
	local tool = Instance.new("Tool")
	tool.Name = toolName
	tool.ToolTip = toolName
	local handle = makePart({
		Name = "Handle",
		Size = toolName == "Bow" and Vector3.new(0.6, 4, 0.6) or Vector3.new(0.8, 5, 0.8),
		Color = toolName == "Bow" and Color3.fromRGB(140, 100, 50) or Color3.fromRGB(200, 200, 210),
		Material = toolName == "Sword" and Enum.Material.Metal or Enum.Material.Wood,
	})
	handle.Parent = tool
	return tool
end

return Factory
