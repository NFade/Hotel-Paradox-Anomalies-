local RunService = game:GetService("RunService")
local parts = require(script.Parent.Parent.Parts)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local SEARCH_RADIUS = 8
local MATCH_KINDS = {
	Vending = true,
	ShowerCurtain = true,
	UnderSink = true,
	WallTV = true,
	BehindDoor = true,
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
	local best, bestDist = nil, SEARCH_RADIUS
	for _, desc in roomRoot:GetDescendants() do
		local kind = desc:GetAttribute("InteractiveKind") or desc.Name
		if not MATCH_KINDS[kind] then
			continue
		end
		local candidate = if desc:IsA("BasePart") then desc elseif desc:IsA("Model") then (desc.PrimaryPart or desc:FindFirstChildWhichIsA("BasePart", true)) else nil
		if candidate then
			local dist = (candidate.Position - origin).Magnitude
			if dist <= bestDist then
				best, bestDist = candidate, dist
			end
		end
	end
	return best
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

local anomaly = { Id = "VendingHand" }

function anomaly.Spawn(ctx)
	local anchor = ctx.Anchor
	local roomRoot = resolveRoomRoot(ctx)
	local prop = findNearestProp(roomRoot, anchor.CFrame.Position)
	local kind = tostring(anchor:GetAttribute("Kind") or (prop and prop.Name) or "Vending")
	local baseCF = if prop then prop.CFrame else anchor.CFrame

	local model = Instance.new("Model")
	model.Name = "VendingHand"
	model.WorldPivot = baseCF

	local height = if kind == "UnderSink" then 0.9 elseif kind == "ShowerCurtain" then 3.2 else 2.1
	local socketCF = if prop then baseCF * CF(0, 0, math.max(prop.Size.Z * 0.5, 0.25)) else baseCF * CF(0, height, 0)

	-- Dark shadow cuff where the arm emerges.
	addPart(model, "ShadowCuff", V(0.76, 0.58, 0.24), socketCF, "131018", Enum.Material.SmoothPlastic, 0.12)

	local skinColor = "C8C2BE"
	local nailColor = "6C6268"

	local forearm = addPart(model, "Forearm", V(0.42, 0.36, 1.55), socketCF, skinColor, Enum.Material.SmoothPlastic)
	local wrist = addPart(model, "Wrist", V(0.36, 0.28, 0.34), socketCF, skinColor, Enum.Material.SmoothPlastic)
	local palm = addPart(model, "Palm", V(0.56, 0.18, 0.62), socketCF, skinColor, Enum.Material.SmoothPlastic)

	local coldLight = parts.Light(palm, 7.5, 0.38)
	coldLight.Color = Color3.fromHex("B2C4CE")

	local fingers = {}
	local fingerSpecs = {
		{ X = -0.22, Y = 0.01, Z = 0.45, Len = 0.42, Yaw = -0.22 },
		{ X = -0.08, Y = 0.03, Z = 0.50, Len = 0.54, Yaw = -0.06 },
		{ X = 0.07, Y = 0.03, Z = 0.50, Len = 0.52, Yaw = 0.07 },
		{ X = 0.22, Y = 0.01, Z = 0.44, Len = 0.44, Yaw = 0.18 },
		{ X = -0.32, Y = -0.05, Z = 0.22, Len = 0.34, Yaw = -0.78 },
	}
	for i, spec in fingerSpecs do
		local f = addPart(model, "Finger" .. i, V(0.11, 0.1, spec.Len), socketCF, skinColor, Enum.Material.SmoothPlastic)
		local n = addPart(model, "Nail" .. i, V(0.09, 0.06, 0.12), socketCF, nailColor, Enum.Material.SmoothPlastic)
		table.insert(fingers, { Part = f, Nail = n, Spec = spec, Phase = i * 1.13 })
	end

	model.Parent = ctx.RoomModel

	local elapsed = 0
	local cleaned = false
	local conns = {}

	local function pose(t)
		local reach = 0.35 + (math.sin(t * 0.9) * 0.5 + 0.5) * 0.85
		local swayX = math.sin(t * 1.45) * 0.08
		local swayY = math.cos(t * 1.1) * 0.05
		local twitch = if (t % 3.7) > 3.42 then math.sin(t * 48) * 0.14 else 0

		local armCF = socketCF * CF(swayX, swayY, reach * 0.55) * A(twitch * 0.25, swayX * 0.5, twitch * 0.2)
		forearm.CFrame = armCF
		local wristCF = armCF * CF(0, 0, 0.85) * A(math.sin(t * 2.1) * 0.1 + twitch * 0.4, 0, twitch * 0.3)
		wrist.CFrame = wristCF
		local palmCF = wristCF * CF(0, -0.02, 0.4) * A(0.18 + math.sin(t * 1.7) * 0.08, 0, 0)
		palm.CFrame = palmCF

		for _, item in fingers do
			local spec = item.Spec
			local curl = 0.28 + math.sin(t * 2.6 + item.Phase) * 0.24 + twitch * 0.45
			local fCF = palmCF * CF(spec.X, spec.Y, spec.Z) * A(curl, spec.Yaw, 0) * CF(0, 0, spec.Len * 0.35)
			item.Part.CFrame = fCF
			item.Nail.CFrame = fCF * CF(0, 0.02, spec.Len * 0.48)
		end
	end

	pose(0)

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
		pose(elapsed)
	end))

	table.insert(conns, model.Destroying:Connect(cleanup))
	if roomRoot and roomRoot ~= model then
		table.insert(conns, roomRoot.Destroying:Connect(cleanup))
	end

	return model, cleanup
end

return anomaly
