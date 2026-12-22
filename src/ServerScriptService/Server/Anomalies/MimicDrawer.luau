local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local parts = require(script.Parent.Parent.Parts)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local SEARCH_RADIUS = 8
local TRIGGER_DIST = 9.0
local MATCH_KINDS = {
	Drawer = true,
	UnderSink = true,
	Wardrobe = true,
	ShowerCurtain = true,
	Nightstand = true,
	Desk = true,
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

local function nearestPlayerDist(pos, list)
	local best = math.huge
	local pool = if typeof(list) == "table" and #list > 0 then list else Players:GetPlayers()
	for _, plr in pool do
		local hrp = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if hrp then
			local d = (hrp.Position - pos).Magnitude
			if d < best then
				best = d
			end
		end
	end
	return best
end

local anomaly = { Id = "MimicDrawer" }

function anomaly.Spawn(ctx)
	local anchor = ctx.Anchor
	local roomRoot = resolveRoomRoot(ctx)
	local prop = findNearestProp(roomRoot, anchor.CFrame.Position)
	local kind = tostring(anchor:GetAttribute("Kind") or (prop and prop.Name) or "Drawer")
	local baseCF = if prop then prop.CFrame else anchor.CFrame

	local model = Instance.new("Model")
	model.Name = "MimicDrawer"
	model.WorldPivot = baseCF

	local heightOffset = if kind == "Wardrobe" or kind == "ShowerCurtain" then 2.4 else 0.72
	local origin = baseCF * CF(0, heightOffset, 0)

	-- Dark fleshy cavity + hinged jittering front panel/lid.
	local cavity = addPart(model, "Cavity", V(1.65, 0.72, 1.0), origin, "170F16", Enum.Material.SmoothPlastic)
	local lidBaseCF = origin * CF(0, 0.04, 0.56)
	local lid = addPart(model, "MimicPanel", V(1.75, 0.76, 0.16), lidBaseCF, "4B302C", Enum.Material.Wood)
	addPart(model, "MimicHandle", V(0.55, 0.1, 0.14), lidBaseCF * CF(0, 0, 0.12), "9E8961", Enum.Material.Metal)

	-- Subtle shadowy eyes and bone-pale teeth peeking from inside (no harsh neon).
	local eyeOffsets = {}
	for _, side in { -1, 1 } do
		local rel = CF(0.32 * side, 0.1, 0.36)
		local eye = addPart(model, "PeekEye", V(0.24, 0.16, 0.14), origin * rel, "9EB5A8", Enum.Material.Glass, 0.15, Enum.PartType.Ball)
		table.insert(eyeOffsets, { Part = eye, Rel = rel })
	end
	local dimGlow = parts.Light(cavity, 6.5, 0.34)
	dimGlow.Color = Color3.fromHex("8A9F93")

	for i = -2, 2 do
		addPart(model, "Tooth", V(0.14, 0.24, 0.12), origin * CF(i * 0.24, -0.22, 0.42) * A(0.12, 0, i * 0.04), "D9CEBF", Enum.Material.SmoothPlastic)
		addPart(model, "UpperTooth", V(0.12, 0.2, 0.12), origin * CF(i * 0.24 + 0.08, 0.24, 0.42) * A(-0.12, 0, -i * 0.04), "CBC0B0", Enum.Material.SmoothPlastic)
	end

	local snapSound = Instance.new("Sound")
	snapSound.Name = "MimicSnap"
	snapSound.Volume = 0.32
	snapSound.PlaybackSpeed = 0.65
	snapSound.RollOffMaxDistance = 24
	snapSound.Parent = lid
	pcall(function()
		snapSound.SoundId = "rbxasset://sounds/action_jump_land.mp3"
	end)

	model.Parent = ctx.RoomModel

	local elapsed = 0
	local openAmt = 0.15 -- resting ajar amount
	local surpriseTimer = 0
	local cooldown = 0
	local cleaned = false
	local conns = {}

	local function triggerSurprise()
		if cooldown > 0 then
			return
		end
		surpriseTimer = 1.65
		cooldown = 6.0
		if snapSound.SoundId ~= "" then
			pcall(function()
				snapSound:Play()
			end)
		end
	end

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
			snapSound:Stop()
		end)
		if model.Parent then
			model:Destroy()
		end
	end

	table.insert(conns, anchor:GetAttributeChangedSignal("MimicTriggered"):Connect(function()
		if anchor:GetAttribute("MimicTriggered") then
			triggerSurprise()
		end
	end))

	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		if cleaned or not model.Parent then
			cleanup()
			return
		end
		elapsed += dt
		if cooldown > 0 then
			cooldown = math.max(0, cooldown - dt)
		end
		if surpriseTimer > 0 then
			surpriseTimer = math.max(0, surpriseTimer - dt)
		elseif nearestPlayerDist(origin.Position, ctx.Players) <= TRIGGER_DIST then
			triggerSurprise()
		end

		local targetOpen = if surpriseTimer > 0 then 0.92 else (0.16 + math.sin(elapsed * 2.2) * 0.06)
		local speed = if surpriseTimer > 0 then 10 else 3.2
		openAmt += (targetOpen - openAmt) * math.min(1, dt * speed)

		local jitter = (if surpriseTimer > 0 then 0.045 else 0.012) * math.sin(elapsed * 37)
		lid.CFrame = lidBaseCF * CF(jitter, -openAmt * 0.14, openAmt * 0.58) * A(openAmt * 0.42, 0, jitter * 0.8)
		dimGlow.Brightness = 0.28 + openAmt * 0.34
		for _, e in eyeOffsets do
			e.Part.CFrame = origin * e.Rel * CF(0, 0, openAmt * 0.18)
		end
	end))

	table.insert(conns, model.Destroying:Connect(cleanup))
	if roomRoot and roomRoot ~= model then
		table.insert(conns, roomRoot.Destroying:Connect(cleanup))
	end

	return model, cleanup
end

return anomaly
