-- Class selection shown when a player joins.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local ClassDefs = require(ReplicatedStorage.Shared.ClassDefinitions)

local gui = Instance.new("ScreenGui")
gui.Name = "ClassSelectGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 30
gui.Parent = player:WaitForChild("PlayerGui")

local chosen = false

remotes.ShowClassSelect.OnClientEvent:Connect(function()
	if chosen then
		return
	end
	for _, child in ipairs(gui:GetChildren()) do
		child:Destroy()
	end

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(0, 760, 0, 240)
	frame.Position = UDim2.new(0.5, -380, 0.5, -120)
	frame.BackgroundColor3 = Color3.fromRGB(20, 24, 32)
	frame.BackgroundTransparency = 0.1
	frame.BorderSizePixel = 0
	frame.Parent = gui
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 12)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 40)
	title.BackgroundTransparency = 1
	title.Text = "Choose your class:"
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextSize = 24
	title.Font = Enum.Font.GothamBold
	title.Parent = frame

	local i = 0
	for _, def in pairs(ClassDefs) do
		i += 1
		local button = Instance.new("TextButton")
		button.Size = UDim2.new(0, 230, 0, 150)
		button.Position = UDim2.new(0, 15 + (i - 1) * 245, 0, 60)
		button.BackgroundColor3 = Color3.fromRGB(48, 56, 72)
		button.Text = ""
		button.Parent = frame
		Instance.new("UICorner", button).CornerRadius = UDim.new(0, 10)

		local nameLabel = Instance.new("TextLabel")
		nameLabel.Size = UDim2.new(1, -16, 0, 36)
		nameLabel.Position = UDim2.new(0, 8, 0, 8)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Text = def.name
		nameLabel.TextColor3 = Color3.new(1, 1, 1)
		nameLabel.TextSize = 20
		nameLabel.Font = Enum.Font.GothamBold
		nameLabel.Parent = button

		local descLabel = Instance.new("TextLabel")
		descLabel.Size = UDim2.new(1, -16, 0, 100)
		descLabel.Position = UDim2.new(0, 8, 0, 48)
		descLabel.BackgroundTransparency = 1
		descLabel.Text = def.description
		descLabel.TextColor3 = Color3.fromRGB(215, 215, 215)
		descLabel.TextSize = 13
		descLabel.TextWrapped = true
		descLabel.Parent = button

		button.MouseButton1Click:Connect(function()
			chosen = true
			remotes.ChooseClass:FireServer(def.id)
			for _, child in ipairs(gui:GetChildren()) do
				child:Destroy()
			end
		end)
	end
end)
