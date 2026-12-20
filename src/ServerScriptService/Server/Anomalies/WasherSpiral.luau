local RunService = game:GetService("RunService")
local parts = require(script.Parent.Parent.Parts)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local SEARCH_RADIUS = 8
local MATCH_KINDS = {
	Drum = true,
	VendingWindow = true,
	TV = true,
	WasherDrum = true,
	WallTV = true,
	Vending = true,
	Washer = true,
	Laundry = true,
}

local PREFERRED_FACE_NAMES = {
	Drum = true,
	VendingWindow = true,
	TV = true,
}

local function resolveRoomRoot(ctx)
	if ctx.RoomRoot then
		return ctx.RoomRoot
	end
	if ctx.RoomModel and ctx.RoomModel:IsA("Folder") and ctx.RoomModel.Parent then
		return ctx.RoomModel.Parent
	end
	return ctx.RoomModel
end

local function findNearestProp(roomRoot, origin)
	if not roomRoot then
		return nil
	end
	local best, bestScore = nil, math.huge
	for _, desc in roomRoot:GetDescendants() do
		local kind = desc:GetAttribute("InteractiveKind") or desc.Name
		if not MATCH_KINDS[kind] then
			continue
		end
		local candidate = if desc:IsA("BasePart") then desc elseif desc:IsA("Model") then (desc.PrimaryPart or desc:FindFirstChildWhichIsA("BasePart", true)) else nil
		if candidate then
			local dist = (candidate.Position - origin).Magnitude
			if dist <= SEARCH_RADIUS then
				-- Prefer exact glass/screen/drum face parts over bulky outer boxes.
				local score = if PREFERRED_FACE_NAMES[desc.Name] then dist * 0.5 else dist
				if score < bestScore then
					best, bestScore = candidate, score
				end
			end
		end
	end
	return best
end

-- Build a CFrame centered on the prop's flat face with +Z pointing outward toward the viewer.
local function propFaceFrame(prop, anchor)
	local cf = prop.CFrame
	local size = prop.Size
	local normal
	local halfThick
	if prop.Name == "Drum" or (prop.Name == "Washer") then
		normal = cf.RightVector
		halfThick = size.X * 0.5
	elseif size.X <= size.Z then
		normal = cf.RightVector
		halfThick = size.X * 0.5
	else
		normal = cf.LookVector * -1
		halfThick = size.Z * 0.5
	end
	-- Flip normal to point toward the anchor if anchor is clearly on the opposite side.
	local toAnchor = anchor.CFrame.Position - cf.Position
	if toAnchor.Magnitude > 0.05 and toAnchor:Dot(normal) < 0 and prop.Name ~= "Drum" and prop.Name ~= "Washer" then
		normal = -normal
	end
	local pos = cf.Position + normal * (halfThick + 0.08)
	return CFrame.lookAt(pos, pos - normal)
end

local function addPart(model, name, size, cf, hex, material, transparency, shape)
	local p = parts.Block(model, name, size, cf, hex, material)
	p.CanCollide = false
	p.CanQuery = true
	p.CanTouch = false
	if transparency then
		p.Transparency = transparency
	end
	if shape then
		p.Shape = shape
	end
	p:SetAttribute("TargetAnomalyPart", true)
	return p
end

local anomaly = { Id = "WasherSpiral" }

function anomaly.Spawn(ctx)
	local anchor = ctx.Anchor
	local roomRoot = resolveRoomRoot(ctx)
	local prop = findNearestProp(roomRoot, anchor.CFrame.Position)
	local kind = tostring(anchor:GetAttribute("Kind") or (prop and prop.Name) or "WasherDrum")
	local baseCF = if prop then prop.CFrame else anchor.CFrame

	local model = Instance.new("Model")
	model.Name = "WasherSpiral"
	model.WorldPivot = baseCF

	local radius = if kind == "WallTV" or kind == "Vending" then 1.2 else 1.05
	local centerCF = if prop then propFaceFrame(prop, anchor) else anchor.CFrame * CF(0, 2.2, 0.25)

	-- Outer dark ring + backing glass disc.
	local rim = addPart(model, "VortexRim", V(0.18, radius * 2.15, radius * 2.15), centerCF * A(0, math.pi * 0.5, 0), "2C2119", Enum.Material.Metal, 0.05, Enum.PartType.Cylinder)
	local backing = addPart(model, "VortexBacking", V(0.12, radius * 1.92, radius * 1.92), centerCF * CF(0, 0, 0.04) * A(0, math.pi * 0.5, 0), "1A1310", Enum.Material.Glass, 0.14, Enum.PartType.Cylinder)

	local core = addPart(model, "VortexCore", V(radius * 0.36, radius * 0.36, 0.16), centerCF * CF(0, 0, 0.12), "100C0B", Enum.Material.SmoothPlastic, 0.08, Enum.PartType.Ball)
	local amberLight = parts.Light(core, 9.5, 0.52)
	amberLight.Color = Color3.fromHex("C9893B")

	-- Hypnotic dark/amber spiral arms rotating smoothly around the facing axis.
	local arms = {}
	local armCount = 5
	for i = 1, armCount do
		local baseAngle = (i - 1) * (math.pi * 2 / armCount)
		for seg = 1, 3 do
			local r = radius * (0.24 + seg * 0.2)
			local theta = baseAngle + seg * 0.52
			local len = radius * (0.42 + seg * 0.12)
			local colorHex = if seg == 2 then "C9893B" elseif seg == 3 then "7A4E22" else "3A281A"
			local arm = addPart(model, "SpiralArm", V(len, 0.14, 0.09), centerCF, colorHex, Enum.Material.Glass, 0.16)
			table.insert(arms, {
				Part = arm,
				Radius = r,
				Angle = theta,
				Tilt = theta + math.pi * 0.35,
				Z = 0.08 + seg * 0.025,
			})
		end
	end

	local bubbles = Instance.new("ParticleEmitter")
	bubbles.Name = "SpiralBubbles"
	bubbles.Color = ColorSequence.new(Color3.fromHex("D9A86C"), Color3.fromHex("7E5E3B"))
	bubbles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.8),
		NumberSequenceKeypoint.new(0.4, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	bubbles.Rate = 7
	bubbles.Speed = NumberRange.new(0.35, 0.9)
	bubbles.Lifetime = NumberRange.new(0.8, 1.6)
	bubbles.Size = NumberSequence.new(0.14, 0.05)
	bubbles.SpreadAngle = Vector2.new(35, 35)
	bubbles.EmissionDirection = Enum.NormalId.Front
	bubbles.Parent = backing

	local hum = Instance.new("Sound")
	hum.Name = "VortexHum"
	hum.Looped = true
	hum.Volume = 0.18
	hum.PlaybackSpeed = 0.42
	hum.RollOffMaxDistance = 24
	hum.Parent = rim
	pcall(function()
		hum.SoundId = "rbxasset://sounds/action_swim.mp3"
	end)
	if hum.SoundId ~= "" then
		pcall(function()
			hum:Play()
		end)
	end

	model.Parent = ctx.RoomModel

	local elapsed = 0
	local cleaned = false
	local conns = {}

	local function updateArms(t, vibe)
		local spin = t * 1.85
		for _, a in arms do
			local ang = a.Angle + spin
			local ox = math.cos(ang) * a.Radius
			local oy = math.sin(ang) * a.Radius
			a.Part.CFrame = centerCF * CF(ox + vibe, oy, a.Z) * A(0, 0, a.Tilt + spin)
		end
		rim.CFrame = centerCF * CF(vibe, 0, 0) * A(0, math.pi * 0.5, 0)
		backing.CFrame = centerCF * CF(vibe, 0, 0.04) * A(0, math.pi * 0.5, 0)
		core.CFrame = centerCF * CF(vibe, 0, 0.12)
		amberLight.Brightness = 0.42 + math.sin(t * 3.1) * 0.14
	end

	updateArms(0, 0)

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
		pcall(function()
			hum:Stop()
		end)
		if model.Parent then
			model:Destroy()
		end
	end

	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		if cleaned or not model.Parent then
			cleanup()
			return
		end
		elapsed += dt
		local vibe = math.sin(elapsed * 42) * 0.014
		updateArms(elapsed, vibe)
	end))

	table.insert(conns, model.Destroying:Connect(cleanup))
	if roomRoot and roomRoot ~= model then
		table.insert(conns, roomRoot.Destroying:Connect(cleanup))
	end

	return model, cleanup
end

return anomaly
