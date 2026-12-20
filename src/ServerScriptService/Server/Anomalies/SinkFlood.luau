local RunService = game:GetService("RunService")
local parts = require(script.Parent.Parent.Parts)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local SEARCH_RADIUS = 10
local WATER_SOUND_ID = "rbxasset://sounds/action_swim.mp3"

local function resolveRoomRoot(ctx)
	if ctx.RoomRoot then
		return ctx.RoomRoot
	end
	if ctx.RoomModel and ctx.RoomModel:IsA("Folder") and ctx.RoomModel.Parent then
		return ctx.RoomModel.Parent
	end
	return ctx.RoomModel
end

local function findNearestFaucet(roomRoot, origin)
	if not roomRoot then
		return nil
	end
	local best, bestDist = nil, SEARCH_RADIUS
	for _, desc in roomRoot:GetDescendants() do
		if desc:IsA("BasePart") then
			if desc.Name == "SinkFaucet" or desc:GetAttribute("InteractiveKind") == "SinkFaucet" then
				local dist = (desc.Position - origin).Magnitude
				if dist <= bestDist then
					best, bestDist = desc, dist
				end
			end
		end
	end
	return best
end

local function findFloorY(roomRoot, excludeModel, pos, fallbackY)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = {}
	if excludeModel then
		table.insert(ignore, excludeModel)
	end
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(pos + V(0, 1.0, 0), V(0, -8, 0), params)
	if hit and (not roomRoot or hit.Instance:IsDescendantOf(roomRoot)) then
		return hit.Position.Y
	end
	return fallbackY
end

local function addPart(model, name, size, cf, hex, material, transparency)
	local p = parts.Block(model, name, size, cf, hex, material)
	p.CanCollide = false
	p.CanQuery = true
	p.CanTouch = false
	if transparency then
		p.Transparency = transparency
	end
	p:SetAttribute("TargetAnomalyPart", true)
	return p
end

local function makeWaterEmitter(parent, rate, speedMin, speedMax, sizeStart, sizeEnd)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "WaterSpray"
	emitter.Color = ColorSequence.new(Color3.fromHex("BBDCE8"), Color3.fromHex("6DA1B8"))
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(0.7, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Rate = rate
	emitter.Speed = NumberRange.new(speedMin, speedMax)
	emitter.Lifetime = NumberRange.new(0.35, 0.75)
	emitter.Size = NumberSequence.new(sizeStart, sizeEnd)
	emitter.SpreadAngle = Vector2.new(28, 28)
	emitter.Acceleration = V(0, -18, 0)
	emitter.EmissionDirection = Enum.NormalId.Bottom
	emitter.Parent = parent
	return emitter
end

local anomaly = { Id = "SinkFlood" }

function anomaly.Spawn(ctx)
	local anchor = ctx.Anchor
	local anchorCF = anchor.CFrame
	local roomRoot = resolveRoomRoot(ctx)

	local model = Instance.new("Model")
	model.Name = "SinkFlood"
	model.WorldPivot = anchorCF

	local faucet = findNearestFaucet(roomRoot, anchorCF.Position)
	local baseCF
	local spoutPos
	local floorY
	local basinTopY

	if faucet then
		baseCF = CF(faucet.Position) * (faucet.CFrame - faucet.CFrame.Position)
		spoutPos = faucet.Position + baseCF.LookVector * 0.25 - V(0, 0.15, 0)
		floorY = findFloorY(roomRoot, model, faucet.Position, anchorCF.Position.Y)
		basinTopY = math.max(floorY + 2.4, faucet.Position.Y - 0.55)
		faucet:SetAttribute("FloodAnomaly", true)
	else
		-- Standalone overflowing basin fallback when no SinkFaucet prop is present.
		baseCF = anchorCF
		floorY = anchorCF.Position.Y
		basinTopY = floorY + 2.65
		addPart(model, "BasinPedestal", V(1.1, 2.0, 1.0), baseCF * CF(0, 1.0, -0.15), "C8C5BF", Enum.Material.Marble)
		addPart(model, "BasinBowl", V(2.5, 0.75, 1.85), baseCF * CF(0, 2.25, 0), "D6D3CD", Enum.Material.SmoothPlastic)
		addPart(model, "BasinBack", V(2.5, 0.85, 0.22), baseCF * CF(0, 2.75, -0.82), "CFCCC6", Enum.Material.SmoothPlastic)
		local neck = addPart(model, "FaucetPipe", V(0.22, 0.65, 0.22), baseCF * CF(0, 2.95, -0.58), "8D9399", Enum.Material.Metal)
		neck.Reflectance = 0.22
		local spout = addPart(model, "FaucetSpout", V(0.22, 0.2, 0.7), baseCF * CF(0, 3.18, -0.28), "9AA1A8", Enum.Material.Metal)
		spout.Reflectance = 0.22
		spoutPos = (baseCF * CF(0, 3.08, 0.05)).Position
	end

	local flatLook = baseCF.LookVector * V(1, 0, 1)
	if flatLook.Magnitude < 0.01 then
		flatLook = V(0, 0, 1)
	else
		flatLook = flatLook.Unit
	end
	local floorCF = CFrame.lookAt(V(spoutPos.X, floorY, spoutPos.Z), V(spoutPos.X, floorY, spoutPos.Z) + flatLook)

	-- Water geometry: realistic translucent bluish glass/water, no harsh neon.
	local basinWater = addPart(model, "BasinWater", V(2.1, 0.08, 1.35), CF(spoutPos.X, basinTopY - 0.12, spoutPos.Z) * (floorCF - floorCF.Position), "6FA6BE", Enum.Material.Glass, 0.42)
	basinWater.Reflectance = 0.18

	local streamHeight = math.max(0.4, spoutPos.Y - floorY)
	local trickle = addPart(model, "Trickle", V(0.11, streamHeight, 0.11), CF(spoutPos.X, floorY + streamHeight * 0.5, spoutPos.Z), "9CC8DA", Enum.Material.Glass, 0.34)
	trickle.Reflectance = 0.2
	local dripEmitter = makeWaterEmitter(trickle, 7, 0.5, 1.4, 0.09, 0.03)

	local overflowSheet = addPart(model, "OverflowSheet", V(0.9, 0.1, 0.1), CF(spoutPos.X, basinTopY, spoutPos.Z) * (floorCF - floorCF.Position), "7BB3CB", Enum.Material.Glass, 0.62)
	overflowSheet.Reflectance = 0.16

	local floodPlane = addPart(model, "FloodPlane", V(2.4, 0.06, 2.2), floorCF * CF(0, 0.03, 0.55), "5F9BB3", Enum.Material.Glass, 0.46)
	floodPlane.Reflectance = 0.22

	local rippleEmitter = Instance.new("ParticleEmitter")
	rippleEmitter.Name = "FloodMist"
	rippleEmitter.Color = ColorSequence.new(Color3.fromHex("A8D0E0"))
	rippleEmitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.68),
		NumberSequenceKeypoint.new(0.5, 0.8),
		NumberSequenceKeypoint.new(1, 1),
	})
	rippleEmitter.Rate = 3
	rippleEmitter.Speed = NumberRange.new(0.25, 0.6)
	rippleEmitter.Lifetime = NumberRange.new(0.7, 1.4)
	rippleEmitter.Size = NumberSequence.new(0.25, 0.9)
	rippleEmitter.SpreadAngle = Vector2.new(85, 85)
	rippleEmitter.Parent = floodPlane

	local glow = parts.Light(floodPlane, 9, 0.38)
	glow.Color = Color3.fromHex("7FBAD4")

	local sound = Instance.new("Sound")
	sound.Name = "WaterFloodLoop"
	sound.Looped = true
	sound.Volume = 0
	sound.PlaybackSpeed = 0.72
	sound.RollOffMaxDistance = 32
	sound.Parent = floodPlane
	local okSound = pcall(function()
		sound.SoundId = WATER_SOUND_ID
	end)
	if okSound and sound.SoundId ~= "" then
		pcall(function()
			sound:Play()
		end)
	end

	model.Parent = ctx.RoomModel

	local triggered = faucet ~= nil and faucet:GetAttribute("FloodTriggered") == true
	local progress = 0.0 -- 0 = subtle trickle/puddle, 1 = full floor flood past doorway
	local elapsed = 0
	local cleaned = false
	local conns = {}

	local function cleanup()
		if cleaned then
			return
		end
		cleaned = true
		for _, c in conns do
			if c and c.Connected then
				c:Disconnect()
			end
		end
		table.clear(conns)
		if faucet and faucet.Parent then
			faucet:SetAttribute("FloodAnomaly", false)
			faucet:SetAttribute("FloodTriggered", false)
			faucet:SetAttribute("FloodActive", false)
		end
		pcall(function()
			sound:Stop()
		end)
		if model.Parent then
			model:Destroy()
		end
	end

	if faucet then
		table.insert(conns, faucet:GetAttributeChangedSignal("FloodTriggered"):Connect(function()
			if faucet:GetAttribute("FloodTriggered") then
				triggered = true
			end
		end))
	end

	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		if cleaned or not model.Parent then
			cleanup()
			return
		end
		elapsed += dt
		-- Subtle eerie creep before interaction; dramatic rapid flood once triggered.
		local target = if triggered then 1.0 else math.min(0.28, elapsed / 26 * 0.28)
		local rate = if triggered then 0.34 else 0.08
		if progress < target then
			progress = math.min(target, progress + dt * rate)
		end

		local wobble = math.sin(elapsed * 2.8) * 0.015
		local curStreamW = 0.11 + progress * 0.24
		trickle.Size = V(curStreamW, streamHeight, curStreamW)
		trickle.Transparency = 0.36 - progress * 0.14
		dripEmitter.Rate = 6 + progress * 24

		local basinRise = progress * 0.26 + wobble
		basinWater.Size = V(2.1 + progress * 0.25, 0.08 + progress * 0.22, 1.35 + progress * 0.22)
		basinWater.CFrame = CF(spoutPos.X, basinTopY - 0.12 + basinRise, spoutPos.Z) * (floorCF - floorCF.Position)
		basinWater.Transparency = 0.44 - progress * 0.12

		local spillAlpha = math.clamp((progress - 0.18) / 0.82, 0, 1)
		local sheetH = math.max(0.1, (basinTopY - floorY) * spillAlpha)
		overflowSheet.Size = V(0.85 + spillAlpha * 1.35, sheetH, 0.09 + spillAlpha * 0.08)
		overflowSheet.CFrame = CF(spoutPos.X, basinTopY - sheetH * 0.5, spoutPos.Z) * (floorCF - floorCF.Position) * CF(0, 0, 0.68)
		overflowSheet.Transparency = 1 - spillAlpha * 0.68

		local puddleW = 2.4 + progress * 8.2
		local puddleL = 2.2 + progress * 10.6
		local puddleH = 0.05 + progress * 0.11
		floodPlane.Size = V(puddleW, puddleH, puddleL)
		-- Extend forward slightly past the bathroom doorway as flood grows.
		floodPlane.CFrame = floorCF * CF(0, puddleH * 0.5 + 0.01 + wobble * 0.35, 0.5 + progress * 4.4)
		floodPlane.Transparency = 0.5 - progress * 0.16
		rippleEmitter.Rate = 3 + progress * 14
		glow.Brightness = 0.32 + progress * 0.24
		sound.Volume = 0.05 + progress * 0.38
	end))

	table.insert(conns, model.Destroying:Connect(cleanup))
	if roomRoot and roomRoot ~= model then
		table.insert(conns, roomRoot.Destroying:Connect(cleanup))
	end

	return model, cleanup
end

return anomaly
