local players = game:GetService("Players")
local input = game:GetService("UserInputService")
local run = game:GetService("RunService")
local tween = game:GetService("TweenService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local remote = require(shared:WaitForChild("Remotes"))
local config = require(shared.Configs.UpgradesConfig)
local player = players.LocalPlayer
local Scanner = {}

local function cast(ray)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = if player.Character then {player.Character} else {}
	return workspace:Raycast(ray.Origin, ray.Direction.Unit * (config.ScanDistance+18), params)
end

local function topTarget(part, targets)
	local node = part
	while node and node.Parent ~= targets do
		node = node.Parent
	end
	return node
end

-- Aim assist only selects a visible part. The server repeats both visibility checks.
local function focus(camera, targets)
	if not targets then return end
	local center = camera.ViewportSize/2
	local radius = math.min(center.X, center.Y)*0.63
	local best = radius
	local chosen
	local hasTagged = false
	for _, p in targets:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("TargetAnomalyPart") then
			hasTagged = true
			break
		end
	end
	for _, p in targets:GetDescendants() do
		if not p:IsA("BasePart") or not p.CanQuery then continue end
		local isTagged = p:GetAttribute("TargetAnomalyPart") == true
		if hasTagged and not isTagged then continue end
		local target = topTarget(p, targets)
		if not target or target:GetAttribute("Found") then continue end
		local pos, visible = camera:WorldToViewportPoint(p.Position)
		local distance = (Vector2.new(pos.X,pos.Y) - center).Magnitude
		if visible and distance < radius then
			-- Slightly favor explicit anomaly hit parts for small/hidden/moving targets.
			local score = if isTagged then distance * 0.92 else distance
			if score < best then
				local ray = camera:ViewportPointToRay(pos.X,pos.Y)
				local result = cast(ray)
				if result and result.Instance:IsDescendantOf(target) then
					chosen, best = ray, score
				end
			end
		end
	end
	return chosen
end

local function beacon(door)
	local adornee = if door:IsA("BasePart") then door else door.PrimaryPart or door:FindFirstChildWhichIsA("BasePart", true)
	local light = Instance.new("Highlight")
	light.Name = "ExitBeacon"
	light.FillColor = Color3.fromHex("2FE09E")
	light.FillTransparency = 0.58
	light.OutlineColor = Color3.new(1,1,1)
	light.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	light.Adornee, light.Parent = door, door
	if not adornee then return end
	local sign = Instance.new("BillboardGui")
	sign.Name = "ExitBeaconSign"
	sign.Adornee = adornee
	sign.AlwaysOnTop = true
	sign.Size = UDim2.fromOffset(172,38)
	sign.StudsOffsetWorldSpace = Vector3.new(0,6.5,0)
	sign.Parent = door
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1,1)
	label.BackgroundColor3 = Color3.fromHex("0D7A52")
	label.TextColor3 = Color3.new(1,1,1)
	label.Text, label.Font, label.TextSize = "▼  EXIT ELEVATOR", Enum.Font.GothamBold, 15
	label.Parent = sign
end

function Scanner.Start(hud)
	local gui = Instance.new("ScreenGui")
	gui.Name = "Viewfinder"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.Parent = player:WaitForChild("PlayerGui")
	local flash = Instance.new("Frame")
	flash.Size = UDim2.fromScale(1,1)
	flash.BackgroundColor3 = Color3.new(1,1,1)
	flash.BackgroundTransparency = 1
	flash.Parent = gui
	local frame = Instance.new("Frame")
	frame.AnchorPoint, frame.Position = Vector2.new(0.5,0.5), UDim2.fromScale(0.5,0.5)
	frame.BackgroundTransparency = 1
	frame.Visible = false
	frame.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5,0)
	corner.Parent = frame
	local outline = Instance.new("UIStroke")
	outline.Parent = frame
	local snap = Instance.new("TextButton")
	snap.Name = "Snap"
	snap.Text, snap.TextSize, snap.Font = "📷 SNAP", 16, Enum.Font.GothamBold
	snap.AnchorPoint = Vector2.new(1,0.5)
	snap.Position = UDim2.new(1,-16,0.43,0)
	snap.Size = UDim2.fromOffset(94,70)
	snap.TextColor3 = Color3.fromHex("121931")
	snap.Visible = false
	snap.Parent = hud.Gui
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0,24)
	round.Parent = snap

	local nextShot, refresh, nextLook = 0, 0, 0
	local shotRoom
	require(script.Parent.ScareEffect)(gui,remote,hud)
	local function room()
		local world = workspace:FindFirstChild("HotelParadox")
		return world and world:FindFirstChild("Run_"..player.UserId)
	end
	local function active()
		return hud.State.Location and (hud.State.Shots or 0)>0 and not hud.State.Complete and not hud.Panel.Visible
			and not hud.State.AwaitingChoice and not hud.PayoutOpen
	end
	-- The remote may arrive before the character teleport or the streamed room.
	local lastEntry
	run.RenderStepped:Connect(function()
		local current = hud.State
		local entry = if current.Location then current.Serial else 0
		if not current.Index or entry == lastEntry then return end
		local world = workspace:FindFirstChild("HotelParadox")
		local model = if current.Location then room() else world and world:FindFirstChild("Lobby")
		local marker = model and model:FindFirstChild(if current.Location then "EntryPivot" else "Arrival")
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local camera = workspace.CurrentCamera
		if not root or not marker or not camera or (root.Position-marker.Position).Magnitude > 9 then return end
		lastEntry = entry
		local center = root.Position+Vector3.new(0,1.5,0)
		local look = marker.CFrame.LookVector
		camera.Focus = CFrame.new(center)
		if current.Location then
			-- First-person entry inside the hotel looks straight down the corridor.
			camera.CFrame = CFrame.lookAt(center, center + look * 12)
		else
			-- Classic 3rd-person camera in the lobby.
			camera.CFrame = CFrame.lookAt(center - look*11 + Vector3.new(0,2,0), center)
		end
	end)
	local function shoot(point)
		local camera, model = workspace.CurrentCamera, room()
		if not active() or not camera or not model then return end
		if shotRoom == hud.State.Serial and os.clock() < nextShot then return end
		shotRoom = hud.State.Serial
		local ray
		if point then
			ray = camera:ViewportPointToRay(point.X,point.Y)
		else
			local center = camera.ViewportSize/2
			ray = focus(camera, model:FindFirstChild("Anomalies")) or camera:ViewportPointToRay(center.X,center.Y)
		end
		local result = cast(ray)
		nextShot = os.clock()+0.45
		if hud.OnSnap then hud.OnSnap() end
		flash.BackgroundTransparency = 0.32
		tween:Create(flash,TweenInfo.new(0.21),{BackgroundTransparency = 1}):Play()
		remote.Action:FireServer("Scan", hud.State.Serial, result and result.Instance, ray.Origin, ray.Direction)
	end
	snap.Activated:Connect(function() shoot(nil) end)
	-- TouchTapInWorld includes the top inset, matching ViewportPointToRay.
	input.TouchTapInWorld:Connect(function(point, processed)
		if not processed then shoot(point) end
	end)
	input.InputBegan:Connect(function(event, processed)
		if processed then return end
		if event.UserInputType == Enum.UserInputType.MouseButton1 then
			local lockedFP = (player.CameraMode == Enum.CameraMode.LockFirstPerson)
				and not (hud.HasModalOpen and hud.HasModalOpen())
			shoot(if lockedFP then nil else input:GetMouseLocation())
		elseif event.KeyCode == Enum.KeyCode.Q then
			shoot(nil)
		end
	end)
	run.Heartbeat:Connect(function()
		if os.clock() < refresh then return end
		refresh = os.clock()+0.09
		local camera, model = workspace.CurrentCamera, room()
		if hud.State.Location and camera and os.clock() >= nextLook then
			nextLook = os.clock() + 0.15
			remote.Action:FireServer("Look", camera.CFrame.Position, camera.CFrame.LookVector)
		end
		local door = model and model:FindFirstChild("ExitElevator", true)
		if hud.State.Scanned and door and not door:FindFirstChild("ExitBeacon") then beacon(door) end
		local show = active() and model ~= nil and camera ~= nil
		frame.Visible = not not show
		snap.Visible = frame.Visible and input.TouchEnabled
		if not show then return end
		local remaining = if shotRoom == hud.State.Serial then nextShot-os.clock() else 0
		snap.Text = if remaining > 0 then string.format("%.1fs",remaining) else "📷 SNAP"
		local diameter = math.min(camera.ViewportSize.X,camera.ViewportSize.Y)*0.63
		frame.Size = UDim2.fromOffset(diameter, diameter)
		outline.Color = Color3.new(1,1,1)
		outline.Thickness = 1.5
		outline.Transparency = 0.5
		snap.BackgroundColor3 = Color3.fromHex(if remaining > 0 then "AFB7CC" else "FFC374")
	end)
end

return Scanner
