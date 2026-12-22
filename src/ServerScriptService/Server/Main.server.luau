local players = game:GetService("Players")
local config = require(game:GetService("ReplicatedStorage").Shared.Configs.UpgradesConfig)
local dataManager = require(script.Parent.DataManager)
local shift = require(script.Parent.ShiftManager)
require(script.Parent.LightingSetup)()
require(script.Parent.MaterialVariants).Init()
local arrival = shift.Start()
local joined = {}

local function scanner()
	local tool = Instance.new("Tool")
	tool.Name = "Scanner"
	tool.CanBeDropped = false
	tool.ManualActivationOnly = true
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(1.45,0.95,0.65)
	handle.Color = Color3.fromHex("262942")
	handle.CanCollide, handle.Massless, handle.CanTouch = false,true,false
	handle.Parent = tool
	local lens = handle:Clone()
	lens.Name = "Lens"
	lens.Size = Vector3.new(0.7,0.7,0.28)
	lens.CFrame = handle.CFrame * CFrame.new(0,0,-0.43)
	lens.Color = Color3.fromHex("6CFFE4")
	lens.Material = Enum.Material.Glass
	lens.Parent = tool
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = handle, lens
	weld.Parent = lens
	return tool
end

local function equip(player, character)
	-- CharacterAdded can precede both Workspace insertion and Backpack replacement.
	repeat
		task.wait()
		if player.Parent ~= players or player.Character ~= character then return end
	until character:IsDescendantOf(workspace)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	local hum = character:WaitForChild("Humanoid", 10)
	if not root or not hum or player.Character ~= character or not character.Parent then return end
	hum.WalkSpeed = config.WalkSpeed
	character:PivotTo(arrival.CFrame + Vector3.new(0,3.5,0))
	shift.Update(player)
	hum.Died:Connect(function()
		if player.Character == character then shift.Reset(player, false) end
	end)
	for attempt = 1, 2 do
		if attempt == 2 then task.wait(1) end
		local backpack = player:WaitForChild("Backpack", 10)
		if not backpack or player.Character ~= character or hum.Health <= 0 or character:FindFirstChild("Scanner") then return end
		local tool = backpack:FindFirstChild("Scanner") or scanner()
		tool.Parent = backpack
		hum:EquipTool(tool)
	end
end

local function join(player)
	if joined[player] then return end
	joined[player] = true
	player.RespawnLocation = arrival
	player.CameraMaxZoomDistance = 14
	-- Follow mode swings sideways when the server teleports between isolated rooms.
	player.DevTouchCameraMode = Enum.DevTouchCameraMovementMode.Classic
	player.CharacterAdded:Connect(function(character) equip(player, character) end)
	player.CharacterRemoving:Connect(function() shift.Reset(player, false) end)
	if player.Character then task.spawn(equip, player, player.Character) end
	dataManager.Load(player, shift.Loaded)
end

players.PlayerRemoving:Connect(function(player)
	joined[player] = nil
	dataManager.Close(player)
	shift.Reset(player, false)
end)
players.PlayerAdded:Connect(join)
for _, player in players:GetPlayers() do task.spawn(join, player) end
