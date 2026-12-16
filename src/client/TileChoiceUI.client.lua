-- Shows the 3 randomly offered tiles when the player reaches an open edge.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local TileDefs = require(ReplicatedStorage.Shared.TileDefinitions)

local gui = Instance.new("ScreenGui")
gui.Name = "TileChoiceGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.Parent = player:WaitForChild("PlayerGui")

local currentOptions = {}

local function clearGui()
	for _, child in ipairs(gui:GetChildren()) do
		child:Destroy()
	end
	currentOptions = {}
end

local function showOffers(payload)
	clearGui()
	currentOptions = payload.options or {}

	local frame = Instance.new("Frame")
	frame.Name = "ChoiceFrame"
	frame.Size = UDim2.new(0, 720, 0, 220)
	frame.Position = UDim2.new(0.5, -360, 0.5, -110)
	frame.BackgroundColor3 = Color3.fromRGB(24, 20, 28)
	frame.BackgroundTransparency = 0.15
	frame.BorderSizePixel = 0
	frame.Parent = gui
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 12)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 36)
	title.BackgroundTransparency = 1
	title.Text = "Choose a tile to place:"
	title.TextColor3 = Color3.fromRGB(255, 240, 200)
	title.TextSize = 22
	title.Font = Enum.Font.GothamBold
	title.Parent = frame

	for i, typeId in ipairs(currentOptions) do
		local def = TileDefs.Types[typeId]
		if def then
			local button = Instance.new("TextButton")
			button.Name = "Option_" .. typeId
			button.Size = UDim2.new(0, 220, 0, 140)
			button.Position = UDim2.new(0, 20 + (i - 1) * 235, 0, 60)
			button.BackgroundColor3 = typeId == "end" and Color3.fromRGB(120, 90, 20) or Color3.fromRGB(52, 44, 60)
			button.Text = ""
			button.Parent = frame
			Instance.new("UICorner", button).CornerRadius = UDim.new(0, 10)

			local nameLabel = Instance.new("TextLabel")
			nameLabel.Size = UDim2.new(1, -16, 0, 40)
			nameLabel.Position = UDim2.new(0, 8, 0, 8)
			nameLabel.BackgroundTransparency = 1
			nameLabel.Text = def.name
			nameLabel.TextColor3 = Color3.new(1, 1, 1)
			nameLabel.TextSize = 18
			nameLabel.Font = Enum.Font.GothamBold
			nameLabel.TextWrapped = true
			nameLabel.Parent = button

			local descLabel = Instance.new("TextLabel")
			descLabel.Size = UDim2.new(1, -16, 0, 80)
			descLabel.Position = UDim2.new(0, 8, 0, 52)
			descLabel.BackgroundTransparency = 1
			descLabel.Text = def.description
			descLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
			descLabel.TextSize = 13
			descLabel.TextWrapped = true
			descLabel.Parent = button

			button.MouseButton1Click:Connect(function()
				remotes.ChooseTile:FireServer(typeId)
				clearGui()
			end)
		end
	end
end

remotes.OfferTiles.OnClientEvent:Connect(function(payload)
	showOffers(payload)
end)

remotes.SetOverview.OnClientEvent:Connect(function(active)
	if not active then
		clearGui()
	end
end)
