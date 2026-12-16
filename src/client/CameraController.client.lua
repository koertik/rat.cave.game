-- Toggles between the default Roblox camera and the top-down "above the whole
-- map" overview camera used while choosing a tile on an open edge.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local camera = workspace.CurrentCamera

local overviewActive = false
local bounds = nil
local savedWalkSpeed = nil

local function setOverview(active, b)
	overviewActive = active
	if active then
		bounds = b
		camera.CameraType = Enum.CameraType.Scriptable
		local humanoid = player.Character and player.Character:FindFirstChild("Humanoid")
		if humanoid then
			savedWalkSpeed = humanoid.WalkSpeed
			humanoid.WalkSpeed = 0
		end
	else
		bounds = nil
		camera.CameraType = Enum.CameraType.Custom
		local humanoid = player.Character and player.Character:FindFirstChild("Humanoid")
		if humanoid then
			humanoid.WalkSpeed = savedWalkSpeed or 16
		end
		savedWalkSpeed = nil
	end
end

remotes.SetOverview.OnClientEvent:Connect(setOverview)

RunService.RenderStepped:Connect(function()
	if not overviewActive or not bounds then
		return
	end
	local cx = (bounds.minX + bounds.maxX) / 2
	local cz = (bounds.minZ + bounds.maxZ) / 2
	local span = math.max(bounds.maxX - bounds.minX, bounds.maxZ - bounds.minZ)
	local height = span * 1.1 + 60
	local camPos = Vector3.new(cx, height, cz)
	camera.CFrame = CFrame.lookAt(camPos, Vector3.new(cx, 0, cz))
end)
