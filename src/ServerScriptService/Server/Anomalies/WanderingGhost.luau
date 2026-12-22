local stairRoute = require(script.Parent.Parent.StairRoute)
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local parts = require(script.Parent.Parent.Parts)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local PATROL_SPEED = 4.2
local STALK_SPEED = 9.2
local STALK_DISTANCE = 8.2
local DETECT_RANGE = 95
local LOOK_RANGE = 56
local LOOK_DOT_MIN = 0.62 -- ~51 deg half-cone around camera center
local REVEAL_FREEZE_SEC = 0.45
local UNSEEN_RESET_SEC = 2.0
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

local function addGhostPart(model, baseTrans, name, size, cf, hex, transparency, shape)
	local p = parts.Block(model, name, size, cf, hex, Enum.Material.SmoothPlastic)
	p.CanCollide = false
	p.CanQuery = true
	p.CanTouch = false
	p.Transparency = transparency
	if shape then
		p.Shape = shape
	end
	p:SetAttribute("TargetAnomalyPart", true)
	baseTrans[p] = transparency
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

local function findNearestPlayer(pos)
	local bestPlayer, bestChar, bestRoot, bestDist = nil, nil, nil, DETECT_RANGE
	for _, player in Players:GetPlayers() do
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if char and hum and hum.Health > 0 and root then
			local d = (root.Position - pos).Magnitude
			if d < bestDist then
				bestPlayer, bestChar, bestRoot, bestDist = player, char, root, d
			end
		end
	end
	return bestPlayer, bestChar, bestRoot, bestDist
end

local function getGaze(player, char, root)
	local camPos = player:GetAttribute("CameraPos")
	local camLook = player:GetAttribute("CameraLook")
	if typeof(camPos) == "Vector3" and typeof(camLook) == "Vector3" and camLook.Magnitude > 0.001 then
		return camPos, camLook.Unit
	end
	local head = char:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		return head.Position, head.CFrame.LookVector.Unit
	end
	return root.Position + V(0, 1.5, 0), root.CFrame.LookVector.Unit
end

local function isLineOfSightClear(camPos, ghostCenter, char, model)
	local delta = ghostCenter - camPos
	if delta.Magnitude < 0.05 then
		return true
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char, model }
	local hit = workspace:Raycast(camPos, delta, params)
	return hit == nil or not hit.Instance.CanCollide
end

local function pickRetreatDir(currentPos, rootPos, waypoints)
	local away = (currentPos - rootPos) * V(1, 0, 1)
	local awayDir = if away.Magnitude > 0.05 then away.Unit else V(0, 0, 1)
	local bestWpDir = awayDir
	local bestScore = -math.huge
	for _, wp in waypoints do
		local toWp = (wp - currentPos) * V(1, 0, 1)
		local distFromPlayer = ((wp - rootPos) * V(1, 0, 1)).Magnitude
		if toWp.Magnitude > 4 and math.abs(wp.Y - currentPos.Y) < 12 then
			local align = toWp.Unit:Dot(awayDir)
			if align > 0.25 then
				local score = distFromPlayer + align * 12
				if score > bestScore then
					bestScore = score
					bestWpDir = toWp.Unit
				end
			end
		end
	end
	local blended = awayDir * 0.55 + bestWpDir * 0.45
	return if blended.Magnitude > 0.01 then blended.Unit else awayDir
end

local anomaly = { Id = "WanderingGhost" }

function anomaly.Spawn(ctx)
	local anchor = ctx.Anchor
	local baseCF = anchor.CFrame
	local roomRoot = resolveRoomRoot(ctx)

	local model = Instance.new("Model")
	model.Name = "WanderingGhost"
	model.WorldPivot = baseCF

	local baseTrans = {}

	-- Semi-transparent pale silhouette; NO harsh neon, non-hostile stalk-and-flee ghost.
	local shroud = addGhostPart(model, baseTrans, "Shroud", V(2.1, 3.8, 1.3), baseCF * CF(0, 2.35, 0), "C2D6DE", 0.42)
	addGhostPart(model, baseTrans, "Hem", V(2.55, 1.25, 1.65), baseCF * CF(0, 0.85, 0), "9FBAC6", 0.56)
	local head = addGhostPart(model, baseTrans, "Head", V(1.65, 1.8, 1.65), baseCF * CF(0, 5.15, 0), "D6E6EC", 0.36, Enum.PartType.Ball)
	addGhostPart(model, baseTrans, "Veil", V(1.9, 1.6, 1.3), baseCF * CF(0, 4.9, -0.22), "A9C2CC", 0.52)

	for _, side in { -1, 1 } do
		addGhostPart(model, baseTrans, "Arm", V(0.48, 2.55, 0.52), baseCF * CF(1.28 * side, 2.85, 0.25) * A(-0.22, 0, side * 0.14), "B8CED6", 0.48)
		addGhostPart(model, baseTrans, "Eye", V(0.24, 0.34, 0.18), baseCF * CF(0.34 * side, 5.2, 0.72), "1A2730", 0.18)
	end

	local coldLight = parts.Light(head, 13, 0.58)
	coldLight.Color = Color3.fromHex("A8D0E4")
	local baseLightBrightness = coldLight.Brightness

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

	-- Stalk / Spotted / Retreat reactive state.
	local state = "Patrol"
	local spottedTime = 0
	local retreatTime = 0
	local unseenTime = 0
	local fadeOffset = 0
	local lastRetreatDir = lookDir

	local function applyFade(offset)
		for part, baseT in baseTrans do
			if part.Parent then
				part.Transparency = math.clamp(baseT + offset, 0.05, 0.92)
			end
		end
		coldLight.Brightness = math.max(0.08, baseLightBrightness * (1 - offset * 1.9))
	end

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
		local ok, points = pcall(stairRoute, roomRoot, path, currentPos + V(0, 0.5, 0), goalPos + V(0, 0.5, 0))
		path:Destroy()
		if ok and points then
			local pts = {}
			for _, wp in points do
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
			if state ~= "Patrol" then
				task.wait(0.35)
				continue
			end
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

		local player, char, root, distToPlayer = findNearestPlayer(currentPos)
		local targetFade = 0
		local shiverX = 0

		if player and char and root then
			local camPos, camLook = getGaze(player, char, root)
			local ghostCenter = currentPos + V(0, 3.2, 0)
			local toGhost = ghostCenter - camPos
			local lookedAt = false
			if toGhost.Magnitude <= LOOK_RANGE and toGhost.Magnitude > 0.05 then
				if camLook:Dot(toGhost.Unit) >= LOOK_DOT_MIN then
					lookedAt = isLineOfSightClear(camPos, ghostCenter, char, model)
				end
			end
			local found = model:GetAttribute("Found") == true

			if found then
				state = "Retreat"
			elseif state == "Retreat" then
				retreatTime += dt
				if not lookedAt then
					unseenTime += dt
				else
					unseenTime = 0
				end
				if unseenTime >= UNSEEN_RESET_SEC or distToPlayer > 44 then
					state = "Stalk"
					spottedTime = 0
					retreatTime = 0
					unseenTime = 0
				end
			elseif lookedAt then
				if state ~= "Spotted" then
					state = "Spotted"
					spottedTime = 0
				end
				spottedTime += dt
				if spottedTime >= REVEAL_FREEZE_SEC then
					state = "Retreat"
					retreatTime = 0
					unseenTime = 0
					lastRetreatDir = pickRetreatDir(currentPos, root.Position, waypoints)
				end
			else
				state = "Stalk"
				spottedTime = 0
				unseenTime = 0
			end

			local toPlayerFlat = (root.Position - currentPos) * V(1, 0, 1)
			local playerFaceDir = if toPlayerFlat.Magnitude > 0.05 then toPlayerFlat.Unit else lookDir

			if state == "Stalk" then
				local flatCamLook = camLook * V(1, 0, 1)
				local facing = if flatCamLook.Magnitude > 0.05 then flatCamLook.Unit else (root.CFrame.LookVector * V(1, 0, 1)).Unit
				local targetPos = root.Position - facing * STALK_DISTANCE
				local desiredY = root.Position.Y - 2.6
				local goal = V(targetPos.X, desiredY, targetPos.Z)
				local delta = goal - currentPos
				local dist = delta.Magnitude
				local speed = if dist < 3.0 then STALK_SPEED * (dist / 3.0) else STALK_SPEED
				if dist > 0.08 then
					currentPos += delta.Unit * math.min(dist, speed * dt)
				end
				lookDir = lookDir:Lerp(playerFaceDir, math.min(1, dt * 6.5)).Unit
				targetFade = 0
			elseif state == "Spotted" then
				-- Brief eerie freeze & shiver facing the player (fair window to SNAP!).
				shiverX = math.sin(elapsed * 48) * 0.08
				lookDir = lookDir:Lerp(playerFaceDir, math.min(1, dt * 10)).Unit
				targetFade = 0
			elseif state == "Retreat" then
				local retreatSpeed = math.min(13.5, 6.5 + retreatTime * 2.8)
				local refreshedDir = pickRetreatDir(currentPos, root.Position, waypoints)
				lastRetreatDir = lastRetreatDir:Lerp(refreshedDir, math.min(1, dt * 2.2)).Unit
				currentPos += lastRetreatDir * (retreatSpeed * dt)
				lookDir = lookDir:Lerp(playerFaceDir, math.min(1, dt * 4.0)).Unit
				targetFade = 0.36
			end
		else
			state = "Patrol"
			spottedTime = 0
			retreatTime = 0
			unseenTime = 0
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
			targetFade = 0
		end

		if math.abs(fadeOffset - targetFade) > 0.002 then
			fadeOffset += (targetFade - fadeOffset) * math.min(1, dt * (if targetFade > fadeOffset then 1.4 else 2.2))
			applyFade(fadeOffset)
		end

		local bob = math.sin(elapsed * 2.1) * 0.18
		local pivotPos = currentPos + V(0, bob, 0)
		local upright = CFrame.lookAt(pivotPos, pivotPos + lookDir) * CF(shiverX, 0, 0)
		model:PivotTo(upright)
	end))

	table.insert(conns, model.Destroying:Connect(cleanup))
	if roomRoot and roomRoot ~= model then
		table.insert(conns, roomRoot.Destroying:Connect(cleanup))
	end

	return model, cleanup
end

return anomaly
