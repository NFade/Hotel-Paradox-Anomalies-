local RunService = game:GetService("RunService")
local parts = require(script.Parent.Parent.Parts)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local SEARCH_RADIUS = 10
local DOOR_SEARCH_RADIUS = 5.0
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

local function findNearestDoor(roomRoot, originPos)
	if not roomRoot then
		return nil
	end
	local doorsFolder = roomRoot:FindFirstChild("Doors")
	if not doorsFolder then
		return nil
	end
	local best, bestDist = nil, DOOR_SEARCH_RADIUS
	for _, child in doorsFolder:GetChildren() do
		if child:IsA("Model") then
			local ref = child:FindFirstChild("Threshold") or child.PrimaryPart
			local pos = if ref then ref.Position else child:GetPivot().Position
			local dist = (pos - originPos).Magnitude
			if dist <= bestDist then
				best, bestDist = child, dist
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

local function addEmitterAnchor(model, name, size, cf)
	local p = parts.Block(model, name, size, cf, BLOOD_DARK, Enum.Material.SmoothPlastic)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	return p
end

local function makeBloodEmitter(parent, rate, speedMin, speedMax, sizeStart, sizeEnd, spread)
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
	local s = spread or 16
	emitter.SpreadAngle = Vector2.new(s, s)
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
	local vanityCF
	local basinBottomY
	local basinRimY
	local roomOrigin
	local roomW
	local roomD

	if faucet then
		-- Interior.luau builds vanity with local -Z facing INTO the bathroom.
		faucet:SetAttribute("FloodAnomaly", true)
		local floorY = findFloorY(roomRoot, model, faucet.Position, anchorCF.Position.Y)
		-- SinkFaucet sits at vanityCF * CF(0, 3.21, 0.72).
		vanityCF = faucet.CFrame * CF(0, -3.21, -0.72)
		local relOrigin = faucet:GetAttribute("RoomOriginRel")
		if typeof(relOrigin) == "CFrame" then
			roomOrigin = vanityCF * relOrigin
		else
			local look = faucet.CFrame.LookVector * V(1, 0, 1)
			local dir = if look.Magnitude > 0.01 then look.Unit else V(0, 0, 1)
			roomOrigin = CFrame.lookAt(V(faucet.Position.X, floorY, faucet.Position.Z), V(faucet.Position.X, floorY, faucet.Position.Z) + dir)
		end
		basinBottomY = tonumber(faucet:GetAttribute("BasinBottomY")) or 2.32
		basinRimY = tonumber(faucet:GetAttribute("BasinRimY")) or 2.85
		roomW = tonumber(faucet:GetAttribute("RoomWidth")) or 12
		roomD = tonumber(faucet:GetAttribute("RoomDepth")) or 13
	else
		-- Standalone recessed basin fallback when no SinkFaucet prop is present.
		vanityCF = anchorCF
		basinBottomY = 2.32
		basinRimY = 2.85
		roomOrigin = anchorCF
		roomW = 12
		roomD = 13
		addPart(model, "CounterLeft", V(0.90, 0.18, 2.40), vanityCF * CF(-1.75, 2.76, 0), "DDDCD5", Enum.Material.CeramicTiles)
		addPart(model, "CounterRight", V(0.90, 0.18, 2.40), vanityCF * CF(1.75, 2.76, 0), "DDDCD5", Enum.Material.CeramicTiles)
		addPart(model, "CounterBack", V(2.60, 0.18, 0.72), vanityCF * CF(0, 2.76, 0.84), "DDDCD5", Enum.Material.CeramicTiles)
		addPart(model, "CounterFront", V(2.60, 0.18, 0.32), vanityCF * CF(0, 2.76, -1.04), "DDDCD5", Enum.Material.CeramicTiles)
		addPart(model, "BowlBottom", V(2.76, 0.10, 1.52), vanityCF * CF(0, 2.27, -0.20), "ECECE8", Enum.Material.SmoothPlastic)
		addPart(model, "BowlWallL", V(0.10, 0.56, 1.36), vanityCF * CF(-1.35, 2.58, -0.20), "ECECE8", Enum.Material.SmoothPlastic)
		addPart(model, "BowlWallR", V(0.10, 0.56, 1.36), vanityCF * CF(1.35, 2.58, -0.20), "ECECE8", Enum.Material.SmoothPlastic)
		addPart(model, "BowlWallBack", V(2.60, 0.56, 0.10), vanityCF * CF(0, 2.58, 0.53), "ECECE8", Enum.Material.SmoothPlastic)
		addPart(model, "BowlWallFront", V(2.60, 0.56, 0.10), vanityCF * CF(0, 2.58, -0.93), "ECECE8", Enum.Material.SmoothPlastic)
		local neck = addPart(model, "FaucetPipe", V(0.24, 0.68, 0.24), vanityCF * CF(0, 3.19, 0.72), "8D9399", Enum.Material.Metal)
		neck.Reflectance = 0.22
		local spout = addPart(model, "FaucetSpout", V(0.18, 0.14, 0.56), vanityCF * CF(0, 3.44, 0.44), "9AA1A8", Enum.Material.Metal)
		spout.Reflectance = 0.22
	end

	model:SetAttribute("WorldRoomOrigin", roomOrigin)

	local bathroomDoor = findNearestDoor(roomRoot, roomOrigin.Position)
	local function isDoorOpen()
		if not bathroomDoor or not bathroomDoor.Parent then
			return true
		end
		return bathroomDoor:GetAttribute("Open") == true
	end

	local spoutLocalY = 3.40
	local spoutLocalZ = 0.18
	local basinLocalZ = -0.20
	local spoutPos = (vanityCF * CF(0, spoutLocalY, spoutLocalZ)).Position

	-- Tiny queryable sensor at the faucet so the anomaly always has a valid target even while completely dry.
	addPart(model, "FaucetSensor", V(0.5, 0.5, 0.5), CF(spoutPos), BLOOD_MAIN, Enum.Material.SmoothPlastic, 1)

	-- Stage 1: Blood pouring into and filling the real recessed porcelain bowl (y = 2.34..2.86).
	local initialStreamH = math.max(0.4, spoutLocalY - (basinBottomY + 0.02))
	local bloodStream = addPart(model, "BloodStream", V(0.12, initialStreamH, 0.12), vanityCF * CF(0, spoutLocalY - initialStreamH * 0.5, spoutLocalZ), BLOOD_BRIGHT, Enum.Material.Glass, 1)
	bloodStream.Reflectance = 0.25
	local dripEmitter = makeBloodEmitter(bloodStream, 0, 0.6, 1.7, 0.11, 0.04, 22)

	local basinBlood = addPart(model, "BasinBlood", V(2.46, 0.04, 1.22), vanityCF * CF(0, basinBottomY + 0.02, basinLocalZ), BLOOD_MAIN, Enum.Material.Glass, 1)
	basinBlood.Reflectance = 0.26

	-- Stage 2: Countertop flood pool + flush multi-side weeping drips + edge droplet emitters.
	local counterPool = addPart(model, "CounterBloodPool", V(2.60, 0.04, 1.36), vanityCF * CF(0, basinRimY + 0.035, basinLocalZ), BLOOD_MAIN, Enum.Material.Glass, 1)
	counterPool.Reflectance = 0.28

	local frontDefs = {
		{ name = "OverflowFront1", x = -1.05, wMin = 0.10, wMax = 0.16, maxLen = 0.62, delay = 0.00, phase = 0.0 },
		{ name = "OverflowFront2", x = 0.08, wMin = 0.12, wMax = 0.18, maxLen = 0.65, delay = 0.08, phase = 1.7 },
		{ name = "OverflowFront3", x = 1.12, wMin = 0.10, wMax = 0.15, maxLen = 0.52, delay = 0.16, phase = 3.1 },
	}
	local frontDrips = {}
	for _, def in frontDefs do
		local strip = addPart(model, def.name, V(def.wMin, 0.1, 0.04), vanityCF * CF(def.x, basinRimY - 0.05, -1.21), BLOOD_BRIGHT, Enum.Material.Glass, 1)
		strip.Reflectance = 0.26
		table.insert(frontDrips, { part = strip, def = def })
	end
	local frontEdge = addEmitterAnchor(model, "FrontDripEdge", V(3.8, 0.04, 0.06), vanityCF * CF(0, basinRimY - 0.02, -1.22))
	local frontDripEmitter = makeBloodEmitter(frontEdge, 0, 0.35, 1.1, 0.09, 0.04, 8)

	local sideDefs = {
		{ name = "OverflowLeft1", side = -1, z = -0.55, wMin = 0.18, wMax = 0.34, delay = 0.12, lenScale = 1.00, phase = 0.6 },
		{ name = "OverflowLeft2", side = -1, z = 0.32, wMin = 0.18, wMax = 0.38, delay = 0.24, lenScale = 0.96, phase = 2.2 },
		{ name = "OverflowRight1", side = 1, z = -0.48, wMin = 0.18, wMax = 0.36, delay = 0.14, lenScale = 0.98, phase = 1.1 },
		{ name = "OverflowRight2", side = 1, z = 0.38, wMin = 0.18, wMax = 0.32, delay = 0.26, lenScale = 0.95, phase = 2.9 },
	}
	local sideDrips = {}
	for _, def in sideDefs do
		local stream = addPart(model, def.name, V(0.04, 0.1, def.wMin), vanityCF * CF(def.side * 2.21, basinRimY - 0.05, def.z), BLOOD_BRIGHT, Enum.Material.Glass, 1)
		stream.Reflectance = 0.26
		table.insert(sideDrips, { part = stream, def = def })
	end
	local leftEdge = addEmitterAnchor(model, "LeftDripEdge", V(0.06, 0.04, 2.0), vanityCF * CF(-2.22, basinRimY - 0.02, -0.10))
	local leftDripEmitter = makeBloodEmitter(leftEdge, 0, 0.35, 1.1, 0.09, 0.04, 8)
	local rightEdge = addEmitterAnchor(model, "RightDripEdge", V(0.06, 0.04, 2.0), vanityCF * CF(2.22, basinRimY - 0.02, -0.10))
	local rightDripEmitter = makeBloodEmitter(rightEdge, 0, 0.35, 1.1, 0.09, 0.04, 8)

	-- Stage 3: Bathroom floor blood pool expanding outward from under the vanity.
	local fullW = math.max(8, roomW - 1.1)
	local fullD = math.max(8, roomD - 0.9)
	local vanityFloorLocal = roomOrigin:PointToObjectSpace(vanityCF.Position)
	local startW = 2.8
	local startD = 2.6
	local startX = math.clamp(vanityFloorLocal.X, -fullW * 0.42, fullW * 0.42)
	local startZ = math.clamp(vanityFloorLocal.Z, 1.5, fullD - 1.5)

	local roomPool = addPart(model, "RoomBloodPool", V(startW, 0.06, startD), roomOrigin * CF(startX, 0.04, startZ), BLOOD_MAIN, Enum.Material.Glass, 1)
	roomPool.Reflectance = 0.26

	-- Stage 4: Open-door doorway stream and slow, wide corridor spill fanning left & right.
	local doorwayStream = addPart(model, "DoorwayBloodStream", V(0.2, 0.06, 0.2), roomOrigin * CF(0, 0.042, 0.4), BLOOD_DARK, Enum.Material.Glass, 1)
	doorwayStream.Reflectance = 0.24

	local corridorSpill = addPart(model, "CorridorBloodSpill", V(0.2, 0.06, 0.2), roomOrigin * CF(0, 0.04, -1.0), BLOOD_MAIN, Enum.Material.Glass, 1)
	corridorSpill.Reflectance = 0.26
	local corridorLobeL = addPart(model, "CorridorBloodLobeL", V(0.2, 0.055, 0.2), roomOrigin * CF(-2.2, 0.036, -3.8) * A(0, -0.22, 0), BLOOD_DARK, Enum.Material.Glass, 1)
	corridorLobeL.Reflectance = 0.24
	local corridorLobeR = addPart(model, "CorridorBloodLobeR", V(0.2, 0.055, 0.2), roomOrigin * CF(2.2, 0.036, -4.2) * A(0, 0.24, 0), BLOOD_DARK, Enum.Material.Glass, 1)
	corridorLobeR.Reflectance = 0.24

	local rippleEmitter = Instance.new("ParticleEmitter")
	rippleEmitter.Name = "BloodMist"
	rippleEmitter.Color = ColorSequence.new(Color3.fromHex("8A141A"), Color3.fromHex("420609"))
	rippleEmitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(0.5, 0.78),
		NumberSequenceKeypoint.new(1, 1),
	})
	rippleEmitter.Rate = 0
	rippleEmitter.Speed = NumberRange.new(0.25, 0.65)
	rippleEmitter.Lifetime = NumberRange.new(0.65, 1.35)
	rippleEmitter.Size = NumberSequence.new(0.28, 1.05)
	rippleEmitter.SpreadAngle = Vector2.new(85, 85)
	rippleEmitter.Parent = roomPool

	local glow = parts.Light(roomPool, 12, 0)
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

	local triggered = faucet ~= nil and (faucet:GetAttribute("FloodTriggered") == true or faucet:GetAttribute("FloodActive") == true)
	local progress = 0.0
	local corridorProgress = 0.0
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
		table.insert(conns, faucet:GetAttributeChangedSignal("FloodActive"):Connect(function()
			if faucet:GetAttribute("FloodActive") then
				triggered = true
			end
		end))
	end

	local function hideAll()
		bloodStream.Transparency = 1
		basinBlood.Transparency = 1
		counterPool.Transparency = 1
		for _, item in frontDrips do
			item.part.Transparency = 1
		end
		for _, item in sideDrips do
			item.part.Transparency = 1
		end
		roomPool.Transparency = 1
		doorwayStream.Transparency = 1
		corridorSpill.Transparency = 1
		corridorLobeL.Transparency = 1
		corridorLobeR.Transparency = 1
		dripEmitter.Rate = 0
		frontDripEmitter.Rate = 0
		leftDripEmitter.Rate = 0
		rightDripEmitter.Rate = 0
		rippleEmitter.Rate = 0
		glow.Brightness = 0
		sound.Volume = 0
	end

	local maxBasinH = math.max(0.10, (basinRimY + 0.01) - basinBottomY)
	local sideMaxDrop = math.max(0.4, basinRimY)

	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		if cleaned or not model.Parent then
			cleanup()
			return
		end
		if not triggered and faucet and (faucet:GetAttribute("FloodTriggered") == true or faucet:GetAttribute("FloodActive") == true) then
			triggered = true
		end
		if not triggered then
			progress = 0
			corridorProgress = 0
			hideAll()
			return
		end
		elapsed += dt
		if progress < 1.0 then
			progress = math.min(1.0, progress + dt * 0.40)
		end

		local wobble = math.sin(elapsed * 2.6) * 0.014

		-- Stage 1 (0..0.28): Real sunken porcelain bowl fills from bottom (2.34) up to rim (2.86).
		local phase1 = math.clamp(progress / 0.28, 0, 1)
		local bh = 0.04 + phase1 * (maxBasinH - 0.04)
		local basinCenterY = basinBottomY + bh * 0.5 + (if phase1 > 0.9 then wobble * 0.25 else 0)
		basinBlood.Size = V(2.46, bh, 1.22)
		basinBlood.CFrame = vanityCF * CF(0, basinCenterY, basinLocalZ)
		basinBlood.Transparency = 0.30 - phase1 * 0.14

		local surfaceY = basinBottomY + bh
		local fullStreamH = math.max(0.20, spoutLocalY - surfaceY)
		local dropAlpha = math.clamp(phase1 * 4.0, 0, 1)
		local curStreamH = math.max(0.12, fullStreamH * dropAlpha)
		local curStreamW = 0.10 + phase1 * 0.12 + math.sin(elapsed * 5.2) * 0.012
		bloodStream.Size = V(curStreamW, curStreamH, curStreamW)
		bloodStream.CFrame = vanityCF * CF(0, spoutLocalY - curStreamH * 0.5, spoutLocalZ)
		bloodStream.Transparency = 0.28 - phase1 * 0.14
		dripEmitter.Rate = 8 + phase1 * 24

		-- Stage 2 (0.26..0.55): Blood spills across countertop and down front, left, and right edges.
		local spillAlpha = math.clamp((progress - 0.26) / 0.29, 0, 1)
		if spillAlpha > 0 then
			local cw = 2.60 + (4.46 - 2.60) * spillAlpha
			local cd = 1.36 + (2.46 - 1.36) * spillAlpha
			local cz = basinLocalZ * (1 - spillAlpha)
			counterPool.Size = V(cw, 0.04, cd)
			counterPool.CFrame = vanityCF * CF(0, basinRimY + 0.035 + wobble * 0.15, cz)
			counterPool.Transparency = 0.30 - spillAlpha * 0.14
			dripEmitter.Rate = 18 + spillAlpha * 16
		else
			counterPool.Transparency = 1
		end

		local edgeAlpha = math.clamp((spillAlpha - 0.15) / 0.85, 0, 1)
		for _, item in frontDrips do
			local def = item.def
			local ra = math.clamp((edgeAlpha - def.delay) / (1 - def.delay), 0, 1)
			if ra > 0 then
				local pulse = math.sin(elapsed * 4.4 + def.phase) * 0.015
				local rw = math.clamp(def.wMin + (def.wMax - def.wMin) * ra + pulse, 0.10, 0.18)
				local rillH = math.max(0.08, def.maxLen * ra)
				item.part.Size = V(rw, rillH, 0.04)
				item.part.CFrame = vanityCF * CF(def.x, basinRimY - rillH * 0.5, -1.21)
				item.part.Transparency = 0.30 - ra * 0.14
			else
				item.part.Transparency = 1
			end
		end
		for _, item in sideDrips do
			local def = item.def
			local ra = math.clamp((edgeAlpha - def.delay) / (1 - def.delay), 0, 1)
			if ra > 0 then
				local pulse = math.sin(elapsed * 3.8 + def.phase) * 0.025
				local rw = math.clamp(def.wMin + (def.wMax - def.wMin) * ra + pulse, 0.18, 0.38)
				local rillH = math.max(0.08, sideMaxDrop * ra * def.lenScale)
				item.part.Size = V(0.04, rillH, rw)
				item.part.CFrame = vanityCF * CF(def.side * 2.21, basinRimY - rillH * 0.5, def.z)
				item.part.Transparency = 0.30 - ra * 0.14
			else
				item.part.Transparency = 1
			end
		end
		frontDripEmitter.Rate = edgeAlpha * 18
		leftDripEmitter.Rate = edgeAlpha * 14
		rightDripEmitter.Rate = edgeAlpha * 14

		-- Stage 3 (0.34..0.78): Bathroom floor floods gradually outward from under the vanity.
		local poolAlpha = math.clamp((progress - 0.34) / 0.44, 0, 1)
		local poolH = 0.06 + poolAlpha * 0.07
		if poolAlpha > 0 then
			local poolW = startW + (fullW - startW) * poolAlpha
			local poolD = startD + (fullD - startD) * poolAlpha
			local poolX = startX + (0 - startX) * poolAlpha
			local poolZ = startZ + (roomD * 0.5 - startZ) * poolAlpha
			roomPool.Size = V(poolW, poolH, poolD)
			roomPool.CFrame = roomOrigin * CF(poolX, poolH * 0.5 + 0.02 + wobble * 0.3, poolZ)
			roomPool.Transparency = 0.34 - poolAlpha * 0.14
		else
			roomPool.Transparency = 1
		end

		-- Stage 4 (progress >= 0.58): Held at threshold until door opens; then slow & wide corridor spread.
		if progress >= 0.58 then
			local doorOpen = isDoorOpen()
			if doorOpen then
				corridorProgress = math.min(1.0, corridorProgress + dt * 0.16)
			end
			local cp = corridorProgress
			if cp <= 0 then
				-- Tiny crimson seep inside closed threshold (z = 0.2..0.6).
				doorwayStream.Size = V(1.6, poolH, 0.4)
				doorwayStream.CFrame = roomOrigin * CF(0, poolH * 0.5 + 0.022 + wobble * 0.25, 0.4)
				doorwayStream.Transparency = 0.32
				corridorSpill.Transparency = 1
				corridorLobeL.Transparency = 1
				corridorLobeR.Transparency = 1
			else
				local dAlpha = math.clamp(cp / 0.20, 0.15, 1)
				local dw = 1.6 + dAlpha * 2.0
				local dl = 0.4 + dAlpha * 1.2
				doorwayStream.Size = V(dw, poolH, dl)
				doorwayStream.CFrame = roomOrigin * CF(0, poolH * 0.5 + 0.022 + wobble * 0.25, 0.6 - dl * 0.5)
				doorwayStream.Transparency = 0.28 - dAlpha * 0.10

				local cw = 2.0 + cp * 5.2
				local cl = 0.6 + cp * 7.2 -- reaches z = -1.0 - 7.8 = -8.8 (center z = -4.9)
				corridorSpill.Size = V(cw, poolH, cl)
				corridorSpill.CFrame = roomOrigin * CF(0, poolH * 0.5 + 0.02 + wobble * 0.25, -1.0 - cl * 0.5)
				corridorSpill.Transparency = 0.28 - cp * 0.10

				local lobeAlpha = math.clamp((cp - 0.12) / 0.88, 0, 1)
				if lobeAlpha > 0 then
					local lwL = 1.8 + 2.2 * cp
					local llL = 1.6 + 2.8 * cp
					corridorLobeL.Size = V(lwL, poolH * 0.92, llL)
					corridorLobeL.CFrame = roomOrigin * CF(-2.2 - 1.6 * cp, poolH * 0.46 + 0.018, -3.8 - 1.8 * cp) * A(0, -0.22, 0)
					corridorLobeL.Transparency = 0.30 - lobeAlpha * 0.10

					local lwR = 1.8 + 2.4 * cp
					local llR = 1.6 + 3.0 * cp
					corridorLobeR.Size = V(lwR, poolH * 0.92, llR)
					corridorLobeR.CFrame = roomOrigin * CF(2.2 + 1.6 * cp, poolH * 0.46 + 0.018, -4.2 - 2.0 * cp) * A(0, 0.24, 0)
					corridorLobeR.Transparency = 0.30 - lobeAlpha * 0.10
				else
					corridorLobeL.Transparency = 1
					corridorLobeR.Transparency = 1
				end
			end
		else
			doorwayStream.Transparency = 1
			corridorSpill.Transparency = 1
			corridorLobeL.Transparency = 1
			corridorLobeR.Transparency = 1
		end

		rippleEmitter.Rate = poolAlpha * 16
		glow.Brightness = 0.12 * phase1 + 0.35 * poolAlpha
		sound.Volume = 0.08 + progress * 0.36
	end))

	table.insert(conns, model.Destroying:Connect(cleanup))
	if roomRoot and roomRoot ~= model then
		table.insert(conns, roomRoot.Destroying:Connect(cleanup))
	end

	return model, cleanup
end

return anomaly
