local RunService = game:GetService("RunService")
local parts = require(script.Parent.Parent.Parts)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local SEARCH_RADIUS = 10
local FLOOD_SOUND_ID = "rbxasset://sounds/action_swim.mp3"

-- Deep glossy crimson blood palette (NO harsh neon).
local BLOOD_MAIN = "6E0B10"
local BLOOD_DARK = "52070B"
local BLOOD_BRIGHT = "8C1219"
local BLOOD_LIGHT = "9B1820"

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

local function makeBloodEmitter(parent, rate, speedMin, speedMax, sizeStart, sizeEnd)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "BloodSpray"
	emitter.Color = ColorSequence.new(Color3.fromHex("8E141B"), Color3.fromHex("4B070B"))
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.16),
		NumberSequenceKeypoint.new(0.7, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Rate = rate
	emitter.Speed = NumberRange.new(speedMin, speedMax)
	emitter.Lifetime = NumberRange.new(0.35, 0.72)
	emitter.Size = NumberSequence.new(sizeStart, sizeEnd)
	emitter.SpreadAngle = Vector2.new(26, 26)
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
	local faucetCF
	local spoutPos
	local basinPos
	local overflowEdgeCF
	local floorY
	local basinTopY
	local roomOrigin
	local roomW
	local roomD

	if faucet then
		-- Interior.luau builds vanity with local -Z facing INTO the bathroom.
		faucetCF = faucet.CFrame
		spoutPos = (faucetCF * CF(0, 0.2, -0.54)).Position
		basinPos = (faucetCF * CF(0, -0.34, -0.87)).Position
		overflowEdgeCF = faucetCF * CF(0, 0, -1.96)
		floorY = findFloorY(roomRoot, model, faucet.Position, anchorCF.Position.Y)
		basinTopY = math.max(floorY + 2.45, faucet.Position.Y - 0.34)
		faucet:SetAttribute("FloodAnomaly", true)

		local attrOrigin = faucet:GetAttribute("RoomOrigin")
		if typeof(attrOrigin) == "CFrame" then
			roomOrigin = attrOrigin
			floorY = attrOrigin.Position.Y
		else
			local look = faucetCF.LookVector * V(1, 0, 1)
			local dir = if look.Magnitude > 0.01 then look.Unit else V(0, 0, 1)
			roomOrigin = CFrame.lookAt(V(faucet.Position.X, floorY, faucet.Position.Z), V(faucet.Position.X, floorY, faucet.Position.Z) + dir)
		end
		roomW = tonumber(faucet:GetAttribute("RoomWidth")) or 12
		roomD = tonumber(faucet:GetAttribute("RoomDepth")) or 13
	else
		-- Standalone overflowing basin fallback when no SinkFaucet prop is present.
		faucetCF = anchorCF
		floorY = anchorCF.Position.Y
		basinTopY = floorY + 2.65
		roomOrigin = anchorCF
		roomW = 12
		roomD = 13
		addPart(model, "BasinPedestal", V(1.1, 2.0, 1.0), faucetCF * CF(0, 1.0, 0.15), "C8C5BF", Enum.Material.Marble)
		addPart(model, "BasinBowl", V(2.5, 0.75, 1.85), faucetCF * CF(0, 2.25, 0), "D6D3CD", Enum.Material.SmoothPlastic)
		addPart(model, "BasinBack", V(2.5, 0.85, 0.22), faucetCF * CF(0, 2.75, 0.82), "CFCCC6", Enum.Material.SmoothPlastic)
		local neck = addPart(model, "FaucetPipe", V(0.22, 0.65, 0.22), faucetCF * CF(0, 2.95, 0.58), "8D9399", Enum.Material.Metal)
		neck.Reflectance = 0.22
		local spout = addPart(model, "FaucetSpout", V(0.22, 0.2, 0.7), faucetCF * CF(0, 3.18, 0.28), "9AA1A8", Enum.Material.Metal)
		spout.Reflectance = 0.22
		spoutPos = (faucetCF * CF(0, 3.08, -0.05)).Position
		basinPos = (faucetCF * CF(0, 2.55, -0.05)).Position
		overflowEdgeCF = faucetCF * CF(0, 0, -0.95)
	end

	local faucetRot = faucetCF - faucetCF.Position
	local streamHeight = math.max(0.4, spoutPos.Y - basinPos.Y)
	local bloodStream = addPart(model, "BloodStream", V(0.14, streamHeight, 0.14), CF(spoutPos.X, basinPos.Y + streamHeight * 0.5, spoutPos.Z), BLOOD_BRIGHT, Enum.Material.Glass, 0.18)
	bloodStream.Reflectance = 0.25
	local dripEmitter = makeBloodEmitter(bloodStream, 9, 0.6, 1.7, 0.11, 0.04)

	local basinBlood = addPart(model, "BasinBlood", V(2.4, 0.1, 1.45), CF(basinPos.X, basinTopY, basinPos.Z) * faucetRot, BLOOD_MAIN, Enum.Material.Glass, 0.22)
	basinBlood.Reflectance = 0.26

	local overflowSheet = addPart(model, "OverflowSheet", V(1.1, 0.1, 0.1), CF(overflowEdgeCF.Position.X, basinTopY, overflowEdgeCF.Position.Z) * faucetRot, BLOOD_BRIGHT, Enum.Material.Glass, 0.6)
	overflowSheet.Reflectance = 0.24

	-- Stage 1: Full-bathroom blood pool (local roomOrigin: doorway at z = 0, interior z = 0..roomD).
	local roomPool = addPart(model, "RoomBloodPool", V(2.6, 0.06, 2.4), roomOrigin * CF(0, 0.04, roomD * 0.42), BLOOD_MAIN, Enum.Material.Glass, 0.28)
	roomPool.Reflectance = 0.26

	-- Stage 2: Blood rushing through the doorway threshold (z = -1.6..+0.8).
	local doorwayStream = addPart(model, "DoorwayBloodStream", V(0.2, 0.06, 0.2), roomOrigin * CF(0, 0.042, 0), BLOOD_DARK, Enum.Material.Glass, 1)
	doorwayStream.Reflectance = 0.24

	-- Stage 3: Blood spilling several meters (-Z) out into the corridor!
	local corridorSpill = addPart(model, "CorridorBloodSpill", V(0.2, 0.06, 0.2), roomOrigin * CF(0, 0.04, -1.6), BLOOD_MAIN, Enum.Material.Glass, 1)
	corridorSpill.Reflectance = 0.26
	local corridorLobe = addPart(model, "CorridorBloodLobe", V(0.2, 0.055, 0.2), roomOrigin * CF(0.6, 0.036, -6.5) * A(0, 0.18, 0), BLOOD_DARK, Enum.Material.Glass, 1)
	corridorLobe.Reflectance = 0.24

	local rippleEmitter = Instance.new("ParticleEmitter")
	rippleEmitter.Name = "BloodMist"
	rippleEmitter.Color = ColorSequence.new(Color3.fromHex("8A141A"), Color3.fromHex("420609"))
	rippleEmitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(0.5, 0.78),
		NumberSequenceKeypoint.new(1, 1),
	})
	rippleEmitter.Rate = 4
	rippleEmitter.Speed = NumberRange.new(0.25, 0.65)
	rippleEmitter.Lifetime = NumberRange.new(0.65, 1.35)
	rippleEmitter.Size = NumberSequence.new(0.28, 1.05)
	rippleEmitter.SpreadAngle = Vector2.new(85, 85)
	rippleEmitter.Parent = roomPool

	local glow = parts.Light(roomPool, 12, 0.28)
	glow.Color = Color3.fromHex(BLOOD_LIGHT)

	local sound = Instance.new("Sound")
	sound.Name = "BloodFloodLoop"
	sound.Looped = true
	sound.Volume = 0
	sound.PlaybackSpeed = 0.62
	sound.RollOffMaxDistance = 38
	sound.Parent = roomPool
	local okSound = pcall(function()
		sound.SoundId = FLOOD_SOUND_ID
	end)
	if okSound and sound.SoundId ~= "" then
		pcall(function()
			sound:Play()
		end)
	end

	model.Parent = ctx.RoomModel

	local triggered = faucet ~= nil and faucet:GetAttribute("FloodTriggered") == true
	local progress = 0.0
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

	local fullW = math.max(8, roomW - 1.1)
	local fullD = math.max(8, roomD - 0.9)

	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		if cleaned or not model.Parent then
			cleanup()
			return
		end
		elapsed += dt
		-- Creeps dramatically across the entire bathroom & into the corridor even before E/tap; surges faster once triggered.
		local target = if triggered then 1.0 else math.min(0.85, elapsed / 16 * 0.85)
		local rate = if triggered then 0.36 else 0.14
		if progress < target then
			progress = math.min(target, progress + dt * rate)
		end

		local wobble = math.sin(elapsed * 2.6) * 0.014
		local curStreamW = 0.14 + progress * 0.24
		bloodStream.Size = V(curStreamW, streamHeight, curStreamW)
		bloodStream.Transparency = 0.22 - progress * 0.1
		dripEmitter.Rate = 8 + progress * 28

		local basinRise = progress * 0.24 + wobble
		basinBlood.Size = V(2.4 + progress * 0.35, 0.1 + progress * 0.22, 1.45 + progress * 0.3)
		basinBlood.CFrame = CF(basinPos.X, basinTopY + basinRise, basinPos.Z) * faucetRot
		basinBlood.Transparency = 0.26 - progress * 0.1

		local spillAlpha = math.clamp((progress - 0.1) / 0.9, 0, 1)
		local sheetH = math.max(0.1, (basinTopY - floorY) * spillAlpha)
		overflowSheet.Size = V(0.95 + spillAlpha * 1.45, sheetH, 0.1 + spillAlpha * 0.1)
		overflowSheet.CFrame = CF(overflowEdgeCF.Position.X, basinTopY - sheetH * 0.5, overflowEdgeCF.Position.Z) * faucetRot
		overflowSheet.Transparency = 1 - spillAlpha * 0.82

		-- Stage 1: Flood expands from faucet vanity across the ENTIRE bathroom floor.
		local poolAlpha = math.clamp(progress / 0.55, 0, 1)
		local poolW = 2.6 + (fullW - 2.6) * poolAlpha
		local poolD = 2.4 + (fullD - 2.4) * poolAlpha
		local poolH = 0.06 + progress * 0.08
		roomPool.Size = V(poolW, poolH, poolD)
		roomPool.CFrame = roomOrigin * CF(0, poolH * 0.5 + 0.02 + wobble * 0.3, roomD * 0.5)
		roomPool.Transparency = 0.32 - progress * 0.12

		-- Stage 2: Doorway blood stream pouring out to z = -1.6.
		local doorAlpha = math.clamp((progress - 0.35) / 0.22, 0, 1)
		if doorAlpha > 0 then
			local dw = 1.6 + doorAlpha * 2.5
			local dl = 0.6 + doorAlpha * 1.8
			doorwayStream.Size = V(dw, poolH, dl)
			doorwayStream.CFrame = roomOrigin * CF(0, poolH * 0.5 + 0.022 + wobble * 0.25, 0.8 - dl * 0.5)
			doorwayStream.Transparency = 0.26 - doorAlpha * 0.08
		else
			doorwayStream.Transparency = 1
		end

		-- Stage 3: Corridor blood spill flowing ~13–15 studs (-Z) out into the hallway!
		local corrAlpha = math.clamp((progress - 0.45) / 0.55, 0, 1)
		if corrAlpha > 0 then
			local cw = 3.2 + corrAlpha * 3.6
			local cl = 0.8 + corrAlpha * 11.7 -- reaches z = -1.6 - 12.5 = -14.1
			corridorSpill.Size = V(cw, poolH, cl)
			corridorSpill.CFrame = roomOrigin * CF(0, poolH * 0.5 + 0.02 + wobble * 0.25, -1.6 - cl * 0.5)
			corridorSpill.Transparency = 0.26 - corrAlpha * 0.08

			local lobeAlpha = math.clamp((corrAlpha - 0.22) / 0.78, 0, 1)
			if lobeAlpha > 0 then
				local lw = 2.4 + lobeAlpha * 3.0
				local ll = 1.4 + lobeAlpha * 6.1
				corridorLobe.Size = V(lw, poolH * 0.92, ll)
				corridorLobe.CFrame = roomOrigin * CF(0.65, poolH * 0.46 + 0.018, -4.8 - ll * 0.45) * A(0, 0.18, 0)
				corridorLobe.Transparency = 0.3 - lobeAlpha * 0.08
			else
				corridorLobe.Transparency = 1
			end
		else
			corridorSpill.Transparency = 1
			corridorLobe.Transparency = 1
		end

		rippleEmitter.Rate = 4 + progress * 16
		glow.Brightness = 0.24 + progress * 0.31
		sound.Volume = 0.06 + progress * 0.38
	end))

	table.insert(conns, model.Destroying:Connect(cleanup))
	if roomRoot and roomRoot ~= model then
		table.insert(conns, roomRoot.Destroying:Connect(cleanup))
	end

	return model, cleanup
end

return anomaly
