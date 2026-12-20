local lighting = game:GetService("Lighting")
local players = game:GetService("Players")
local runService = game:GetService("RunService")
local themes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Configs.HotelThemesConfig)

local DEFAULT_GRAVITY = 196.2
local VOID_GRAVITY = 135
local SPLASH_COOLDOWN = 0.24

local function effect(class, name)
	local existing = lighting:FindFirstChildOfClass(class)
	if existing then return existing end
	local instance = Instance.new(class)
	instance.Name = name
	instance.Parent = lighting
	return instance
end

local function rgb(list)
	return Color3.fromRGB(list[1], list[2], list[3])
end

local function applyLighting(cfg)
	lighting.ClockTime = cfg.ClockTime
	lighting.Ambient = rgb(cfg.Ambient)
	lighting.OutdoorAmbient = rgb(cfg.OutdoorAmbient)
	lighting.Brightness = cfg.Brightness
	lighting.ExposureCompensation = cfg.Exposure

	local air = effect("Atmosphere", "HotelAir")
	air.Density = cfg.Atmosphere.Density
	air.Offset = cfg.Atmosphere.Offset
	air.Color = rgb(cfg.Atmosphere.Color)
	air.Decay = rgb(cfg.Atmosphere.Decay)
	air.Haze = cfg.Atmosphere.Haze

	local grade = effect("ColorCorrectionEffect", "NightGrade")
	grade.Enabled = true
	grade.Contrast = cfg.ColorCorrection.Contrast
	grade.Saturation = cfg.ColorCorrection.Saturation
	grade.Brightness = cfg.ColorCorrection.Brightness
	grade.TintColor = rgb(cfg.ColorCorrection.TintColor)

	local glow = effect("BloomEffect", "LampBloom")
	glow.Enabled = true
	glow.Intensity = cfg.Bloom.Intensity
	glow.Size = cfg.Bloom.Size
	glow.Threshold = cfg.Bloom.Threshold
end

local function createSplashEmitter()
	local part = Instance.new("Part")
	part.Name = "PoolroomsSplashFX"
	part.Size = Vector3.new(0.4, 0.1, 0.4)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Parent = workspace

	local droplets = Instance.new("ParticleEmitter")
	droplets.Name = "WaterDroplets"
	droplets.Color = ColorSequence.new(Color3.fromHex("D2F0F5"), Color3.fromHex("6BB2C2"))
	droplets.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.3),
		NumberSequenceKeypoint.new(0.7, 0.6),
		NumberSequenceKeypoint.new(1, 1),
	})
	droplets.Rate = 0
	droplets.Speed = NumberRange.new(2.2, 4.5)
	droplets.Lifetime = NumberRange.new(0.28, 0.5)
	droplets.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.18),
		NumberSequenceKeypoint.new(1, 0.04),
	})
	droplets.SpreadAngle = Vector2.new(55, 55)
	droplets.Acceleration = Vector3.new(0, -18, 0)
	droplets.EmissionDirection = Enum.NormalId.Top
	droplets.Parent = part

	local ripple = Instance.new("ParticleEmitter")
	ripple.Name = "WaterRipple"
	ripple.Color = ColorSequence.new(Color3.fromHex("B5E6EE"))
	ripple.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5),
		NumberSequenceKeypoint.new(1, 1),
	})
	ripple.Rate = 0
	ripple.Speed = NumberRange.new(0.2, 0.5)
	ripple.Lifetime = NumberRange.new(0.4, 0.7)
	ripple.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(1, 1.9),
	})
	ripple.SpreadAngle = Vector2.new(180, 180)
	ripple.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	ripple.Parent = part

	return part, droplets, ripple
end

local function findPoolroomsAncestor(instance)
	local node = instance.Parent
	while node and node ~= workspace do
		if node.Name == "Poolrooms" then
			return node
		end
		node = node.Parent
	end
	return nil
end

local function findWaterSurfaceY(poolModel, hitPos, fallbackY)
	if not poolModel then
		return fallbackY
	end
	local nearestY = nil
	local bestDist = math.huge
	for _, child in poolModel:GetDescendants() do
		if child:IsA("BasePart") and child.Name == "Water" then
			local dx = hitPos.X - child.Position.X
			local dz = hitPos.Z - child.Position.Z
			local insideX = math.abs(dx) <= child.Size.X * 0.5 + 0.5
			local insideZ = math.abs(dz) <= child.Size.Z * 0.5 + 0.5
			if insideX and insideZ then
				return child.Position.Y + 0.08
			end
			local dist = dx * dx + dz * dz
			if dist < bestDist then
				bestDist = dist
				nearestY = child.Position.Y + 0.08
			end
		end
	end
	return nearestY or fallbackY
end

return function(hud)
	local localPlayer = players.LocalPlayer
	local sound = Instance.new("Sound")
	sound.Name = "HotelThemeAmbience"
	sound.Looped = true
	sound.Parent = game:GetService("SoundService")

	local splashPart, droplets, ripple = createSplashEmitter()
	local currentKey = "Lobby"
	local targetGravity = DEFAULT_GRAVITY
	local lastSplash = 0
	local alive = true

	local function restoreGravity()
		targetGravity = DEFAULT_GRAVITY
		workspace.Gravity = DEFAULT_GRAVITY
	end

	local function setThemeKey(key)
		if key == currentKey then return end
		currentKey = key
		if key == "Lobby" then
			applyLighting(themes.LobbyLighting)
			sound:Stop()
			sound.SoundId = ""
			restoreGravity()
		else
			local theme = themes.ById[key] or themes.ById.Classic
			applyLighting(theme.Lighting)
			sound:Stop()
			sound.SoundId = theme.AmbienceSoundId or ""
			sound.Volume = theme.AmbienceVolume or 0.3
			if sound.SoundId ~= "" then
				sound:Play()
			end
			if key == "Void" then
				targetGravity = VOID_GRAVITY
			else
				targetGravity = DEFAULT_GRAVITY
			end
		end
	end

	local charRemovingConn = localPlayer.CharacterRemoving:Connect(function()
		restoreGravity()
	end)

	local charAddedConn = localPlayer.CharacterAdded:Connect(function()
		if currentKey ~= "Void" then
			restoreGravity()
		end
	end)

	local physicsConn = runService.Heartbeat:Connect(function(dt)
		if not alive then return end
		-- Gently interpolate gravity toward target (135 in Void, 196.2 otherwise).
		local diff = targetGravity - workspace.Gravity
		if math.abs(diff) > 0.25 then
			local rate = if targetGravity == VOID_GRAVITY then 2.8 else 5.5
			workspace.Gravity += diff * math.min(1, dt * rate)
		elseif workspace.Gravity ~= targetGravity then
			workspace.Gravity = targetGravity
		end

		-- Light Poolrooms stepping splash/ripple burst while moving on wet floor/water.
		local now = os.clock()
		if now - lastSplash < SPLASH_COOLDOWN then return end
		local character = localPlayer.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		if not hrp then return end

		local vel = hrp.AssemblyLinearVelocity
		local horizSpeed = Vector3.new(vel.X, 0, vel.Z).Magnitude
		if horizSpeed < 2.2 then return end

		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { character, splashPart }
		local hit = workspace:Raycast(hrp.Position, Vector3.new(0, -6.5, 0), params)
		if not hit then return end

		local hitPart = hit.Instance
		local poolModel = findPoolroomsAncestor(hitPart)
		local isWaterFloor = hitPart.Material == Enum.Material.Water
			or hitPart.Name == "Water"
			or hitPart.Name == "BasinFloor"
			or (poolModel ~= nil and hitPart.Name ~= "Deck" and hitPart.Name ~= "PoolLedge" and (hitPart.Name == "PoolStep" or hitPart.Name == "Step" or string.find(string.lower(hitPart.Name), "floor", 1, true) ~= nil))

		if not isWaterFloor then return end
		lastSplash = now
		local splashY = if poolModel then findWaterSurfaceY(poolModel, hit.Position, hit.Position.Y + 0.08) else hit.Position.Y + 0.08
		splashPart.CFrame = CFrame.new(hit.Position.X, splashY, hit.Position.Z)
		droplets:Emit(4)
		ripple:Emit(1)
	end)

	local function cleanup()
		if not alive then return end
		alive = false
		restoreGravity()
		if physicsConn and physicsConn.Connected then physicsConn:Disconnect() end
		if charRemovingConn and charRemovingConn.Connected then charRemovingConn:Disconnect() end
		if charAddedConn and charAddedConn.Connected then charAddedConn:Disconnect() end
		if splashPart and splashPart.Parent then splashPart:Destroy() end
		if sound and sound.Parent then
			sound:Stop()
			sound:Destroy()
		end
	end

	script.Destroying:Connect(cleanup)

	task.spawn(function()
		while alive and task.wait(0.2) do
			local state = hud.State
			local key = if state and state.Location then (state.ThemeId or "Classic") else "Lobby"
			setThemeKey(key)
		end
	end)
end
