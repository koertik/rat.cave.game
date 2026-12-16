-- Scoreboard HUD, animal-saved toasts, victory screen, and tool input relay.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local gui = Instance.new("ScreenGui")
gui.Name = "HudGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10
gui.Parent = player:WaitForChild("PlayerGui")

local stats = Instance.new("TextLabel")
stats.Name = "Stats"
stats.Size = UDim2.new(0, 320, 0, 110)
stats.Position = UDim2.new(0, 12, 0, 12)
stats.BackgroundColor3 = Color3.fromRGB(16, 14, 20)
stats.BackgroundTransparency = 0.35
stats.TextColor3 = Color3.new(1, 1, 1)
stats.TextSize = 16
stats.TextXAlignment = Enum.TextXAlignment.Left
stats.TextYAlignment = Enum.TextYAlignment.Top
stats.Text = "Loading..."
stats.Font = Enum.Font.Gotham
stats.Parent = gui
Instance.new("UIPadding", stats).PaddingLeft = UDim.new(0, 8)
Instance.new("UIPadding", stats).PaddingTop = UDim.new(0, 6)

local toast = Instance.new("TextLabel")
toast.Name = "Toast"
toast.Size = UDim2.new(0, 480, 0, 44)
toast.Position = UDim2.new(0.5, -240, 0, 70)
toast.BackgroundColor3 = Color3.fromRGB(30, 60, 30)
toast.BackgroundTransparency = 0.25
toast.TextColor3 = Color3.fromRGB(200, 255, 200)
toast.TextSize = 18
toast.Font = Enum.Font.GothamBold
toast.Visible = false
toast.Parent = gui
Instance.new("UICorner", toast).CornerRadius = UDim.new(0, 10)

local victory = Instance.new("TextLabel")
victory.Name = "Victory"
victory.Size = UDim2.new(1, 0, 0, 120)
victory.Position = UDim2.new(0, 0, 0.35, 0)
victory.BackgroundTransparency = 1
victory.TextColor3 = Color3.fromRGB(255, 225, 90)
victory.TextSize = 48
victory.Font = Enum.Font.GothamBold
victory.Visible = false
victory.Parent = gui

remotes.GameStateUpdate.OnClientEvent:Connect(function(data)
	stats.Text = string.format(
		"Tiles placed: %d / %d\nAnimals saved: %d\nScore multiplier: x%.2f\nScore: %d",
		data.placed, data.max, data.animals, data.multiplier, data.score
	)
end)

remotes.AnimalSaved.OnClientEvent:Connect(function(playerName, saved, multiplier)
	toast.Text = string.format("%s saved an animal! (%d saved, multiplier x%.2f)", playerName, saved, multiplier)
	toast.Visible = true
	task.delay(4, function()
		toast.Visible = false
	end)
end)

remotes.GameWon.OnClientEvent:Connect(function(winnerName)
	victory.Text = string.format("%s reached the treasure! YOU WIN!", winnerName)
	victory.Visible = true
end)

-- relay tool activations to the server for combat
local function hookTool(tool)
	if tool:IsA("Tool") then
		tool.Activated:Connect(function()
			remotes.Attack:FireServer()
		end)
	end
end

player.CharacterAdded:Connect(function(character)
	local backpack = character:WaitForChild("Backpack")
	for _, tool in ipairs(backpack:GetChildren()) do
		hookTool(tool)
	end
	backpack.ChildAdded:Connect(hookTool)
end)
