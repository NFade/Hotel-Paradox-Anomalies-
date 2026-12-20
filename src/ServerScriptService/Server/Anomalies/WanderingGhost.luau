local PathfindingService = game:GetService("PathfindingService")
local RunService = game:GetService("RunService")
local parts = require(script.Parent.Parent.Parts)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local PATROL_SPEED = 4.2
local WAYPOINT_REACH = 1.15

local function resolveRoomRoot(ctx)
	if ctx.RoomRoot then
		return ctx.RoomRoot
	end
	if ctx.RoomModel and ctx.RoomModel:IsA("Folder") and ctx.RoomModel.Parent then
		return ctx.RoomModel.Parent
	end
	return ctx.RoomModel
end

local function addGhostPart(model, name, size, cf, hex, transparency, shape)
	local p = parts.Block(model, name, size, cf, hex, Enum.Material.SmoothPlastic)
	p.CanCollide = false
	p.CanQuery = true
	p.CanTouch = false
	p.Transparency = transparency
	if shape then
		p.Shape = shape
	end
	p:SetAttribute("TargetAnomalyPart", true)
	return p
end

local function collectWaypoints(ctx, roomRoot, origin)
	local seen = {}
	local floor1, floor2, stairs = {}, {}, {}

	local function consider(inst)
		if not inst or not inst:IsA("BasePart") or seen[inst] then
			return
		end
		seen[inst] = true
		local kind = tostring(inst:GetAttribute("Kind") or inst.Name)
		local level = inst:GetAttribute("Level") or 1
		if string.find(kind, "Stair", 1, true) then
			table.insert(stairs, inst.Position)
		elseif level >= 2 then
			table.insert(floor2, inst.Position)
		else
			table.insert(floor1, inst.Position)
		end
	end

	local lists = { ctx.Anchors, ctx.AnchorPoints }
	for _, list in lists do
		if typeof(list) == "table" then
			for _, a in list do
				consider(a)
			end
		end
	end

	if roomRoot then
		local folder = roomRoot:FindFirstChild("AnomalyAnchor")
		if folder then
			for _, a in folder:GetChildren() do
				consider(a)
			end
		end
	end

	local route = {}
	for _, p in floor1 do
		table.insert(route, p)
	end
	for _, p in stairs do
		table.insert(route, p)
	end
	for _, p in floor2 do
		table.insert(route, p)
	end
	for i = #stairs, 1, -1 do
		table.insert(route, stairs[i])
	end

	-- Fallback gentle corridor loop around the anchor when running standalone.
	if #route < 2 then
		local base = ctx.Anchor.CFrame
		route = {
			origin,
			(base * CF(0, 0, 8)).Position,
			(base * CF(5, 0, 8)).Position,
			(base * CF(5, 0, -4)).Position,
		}
	end
	return route
end

local anomaly = { Id = "WanderingGhost" }

function anomaly.Spawn(ctx)
	local anchor = ctx.Anchor
	local baseCF = anchor.CFrame
	local roomRoot = resolveRoomRoot(ctx)

	local model = Instance.new("Model")
	model.Name = "WanderingGhost"
	model.WorldPivot = baseCF

	-- Semi-transparent pale silhouette; NO harsh neon, non-hostile patrol figure.
	local shroud = addGhostPart(model, "Shroud", V(2.1, 3.8, 1.3), baseCF * CF(0, 2.35, 0), "C2D6DE", 0.42)
	addGhostPart(model, "Hem", V(2.55, 1.25, 1.65), baseCF * CF(0, 0.85, 0), "9FBAC6", 0.56)
	local head = addGhostPart(model, "Head", V(1.65, 1.8, 1.65), baseCF * CF(0, 5.15, 0), "D6E6EC", 0.36, Enum.PartType.Ball)
	addGhostPart(model, "Veil", V(1.9, 1.6, 1.3), baseCF * CF(0, 4.9, -0.22), "A9C2CC", 0.52)

	for _, side in { -1, 1 } do
		addGhostPart(model, "Arm", V(0.48, 2.55, 0.52), baseCF * CF(1.28 * side, 2.85, 0.25) * A(-0.22, 0, side * 0.14), "B8CED6", 0.48)
		addGhostPart(model, "Eye", V(0.24, 0.34, 0.18), baseCF * CF(0.34 * side, 5.2, 0.72), "1A2730", 0.18)
	end

	local coldLight = parts.Light(head, 13, 0.58)
	coldLight.Color = Color3.fromHex("A8D0E4")

	local wisps = Instance.new("ParticleEmitter")
	wisps.Name = "GhostWisps"
	wisps.Color = ColorSequence.new(Color3.fromHex("D7ECF5"), Color3.fromHex("7E9EAD"))
	wisps.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.9),
		NumberSequenceKeypoint.new(0.3, 0.58),
		NumberSequenceKeypoint.new(1, 1),
	})
	wisps.Rate = 8
	wisps.Speed = NumberRange.new(0.4, 1.1)
	wisps.Lifetime = NumberRange.new(1.0, 2.1)
	wisps.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(1, 1.05),
	})
	wisps.SpreadAngle = Vector2.new(45, 45)
	wisps.Drag = 1.4
	wisps.LockedToPart = false
	wisps.Parent = shroud

	model.Parent = ctx.RoomModel

	local waypoints = collectWaypoints(ctx, roomRoot, baseCF.Position)
	local currentPos = baseCF.Position
	local lookDir = baseCF.LookVector * V(1, 0, 1)
	if lookDir.Magnitude < 0.01 then
		lookDir = V(0, 0, 1)
	else
		lookDir = lookDir.Unit
	end

	local activePath = {}
	local pathIndex = 1
	local routeIndex = 1
	local elapsed = 0
	local cleaned = false
	local conns = {}
	local pathThread

	local function cleanup()
		if cleaned then
			return
		end
		cleaned = true
		if pathThread then
			pcall(task.cancel, pathThread)
			pathThread = nil
		end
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

	local function computeNextLeg(goalPos)
		local path = PathfindingService:CreatePath({
			AgentRadius = 1.35,
			AgentHeight = 5.4,
			AgentCanJump = false,
			CanClimb = false,
		})
		local ok = pcall(function()
			path:ComputeAsync(currentPos + V(0, 0.5, 0), goalPos + V(0, 0.5, 0))
		end)
		if ok and path.Status == Enum.PathStatus.Success then
			local pts = {}
			for _, wp in path:GetWaypoints() do
				table.insert(pts, wp.Position)
			end
			if #pts > 0 then
				return pts
			end
		end
		-- Safe straight-line fallback between valid floor/stair anchors.
		return { goalPos }
	end

	pathThread = task.spawn(function()
		while not cleaned do
			if pathIndex > #activePath then
				routeIndex = (routeIndex % #waypoints) + 1
				local nextGoal = waypoints[routeIndex]
				local leg = computeNextLeg(nextGoal)
				if cleaned then
					return
				end
				activePath = leg
				pathIndex = 1
				task.wait(0.85)
			else
				task.wait(0.25)
			end
		end
	end)

	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		if cleaned or not model.Parent then
			cleanup()
			return
		end
		elapsed += dt
		local target = activePath[pathIndex]
		if target then
			local delta = target - currentPos
			local dist = delta.Magnitude
			if dist <= WAYPOINT_REACH then
				pathIndex += 1
			else
				local step = math.min(dist, PATROL_SPEED * dt)
				currentPos += delta.Unit * step
				local flat = delta * V(1, 0, 1)
				if flat.Magnitude > 0.05 then
					lookDir = lookDir:Lerp(flat.Unit, math.min(1, dt * 4.5)).Unit
				end
			end
		end

		local bob = math.sin(elapsed * 2.1) * 0.18
		local pivotPos = currentPos + V(0, bob, 0)
		local upright = CFrame.lookAt(pivotPos, pivotPos + lookDir)
		model:PivotTo(upright)
	end))

	table.insert(conns, model.Destroying:Connect(cleanup))
	if roomRoot and roomRoot ~= model then
		table.insert(conns, roomRoot.Destroying:Connect(cleanup))
	end

	return model, cleanup
end

return anomaly
