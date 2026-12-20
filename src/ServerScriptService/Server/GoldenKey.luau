local run = game:GetService("RunService")
local config = require(game:GetService("ReplicatedStorage").Shared.Configs.UpgradesConfig)
local parts = require(script.Parent.Parts)
local V, CF, angle = Vector3.new, CFrame.new, CFrame.Angles
local GoldenKey = {}

GoldenKey.SoundId = "rbxasset://sounds/electronicpingshort.wav"

function GoldenKey.Chance(luck, theme)
	local base = config.KeyBaseChance or 0.22
	local luckBonus = math.min(0.35, math.max(0, (luck or 1) - 1) * 0.04)
	local themeBonus = (theme and theme.KeyBonus) or 0
	return math.min(0.75, base + luckBonus + themeBonus)
end

local function buildModel(parent, baseCFrame)
	local model = Instance.new("Model")
	model.Name = "GoldenKey13"
	local function piece(name, size, offset, hex, shape)
		local p = parts.Block(model, name, size, baseCFrame * offset, hex, Enum.Material.Metal)
		p.Reflectance = 0.28
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		if shape then p.Shape = shape end
		return p
	end
	local shaft = piece("Shaft", V(0.16, 0.16, 1.45), CF(0, 0, -0.15), "D4A843")
	piece("Collar", V(0.28, 0.28, 0.14), CF(0, 0, 0.42), "B88428", Enum.PartType.Cylinder)
	local bow = piece("Bow", V(0.72, 0.72, 0.16), CF(0, 0, 0.78) * angle(0, math.pi / 2, 0), "E3B857", Enum.PartType.Cylinder)
	piece("RingCore", V(0.36, 0.36, 0.2), CF(0, 0, 0.78) * angle(0, math.pi / 2, 0), "5A3D12", Enum.PartType.Cylinder)
	piece("Tooth1", V(0.12, 0.36, 0.14), CF(0, -0.22, -0.62), "D4A843")
	piece("Tooth2", V(0.12, 0.26, 0.14), CF(0, -0.17, -0.4), "D4A843")
	local tag = piece("Tag13", V(0.55, 0.34, 0.08), CF(0, 0.28, 0.78), "FFE184")
	parts.Label(tag, "13", "3A2408")

	-- Soft warm metallic glow (no neon).
	local glow = parts.Light(bow, 9, 0.65)
	glow.Color = Color3.fromHex("FFD68A")
	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Name = "KeySparkles"
	sparkles.Color = ColorSequence.new(Color3.fromHex("FFE7A3"), Color3.fromHex("D4A843"))
	sparkles.LightEmission = 0.45
	sparkles.Rate = 4
	sparkles.Speed = NumberRange.new(0.2, 0.55)
	sparkles.Lifetime = NumberRange.new(0.8, 1.4)
	sparkles.Size = NumberSequence.new(0.12, 0.02)
	sparkles.SpreadAngle = Vector2.new(180, 180)
	sparkles.Parent = bow

	local hum = Instance.new("Sound")
	hum.Name = "KeyHum"
	hum.SoundId = GoldenKey.SoundId
	hum.Volume = 0.12
	hum.PlaybackSpeed = 0.48
	hum.Looped = true
	hum.RollOffMinDistance = 3
	hum.RollOffMaxDistance = 15
	hum.Parent = shaft
	if hum.SoundId ~= "" then hum:Play() end

	model.PrimaryPart = shaft
	model.Parent = parent
	return model, shaft
end

local CLOSED_COMPARTMENTS = {
	Drawer = true,
	UnderSink = true,
	Wardrobe = true,
	ShowerCurtain = true,
	Vending = true,
}

local EXCLUDED_KINDS = {
	BathroomSink = true,
	CeilingCorner = true,
	WasherDrum = true,
}

local PREFERRED_KINDS = {
	Drawer = true,
	UnderSink = true,
	Wardrobe = true,
	UnderDesk = true,
	BehindDoor = true,
	ShowerCurtain = true,
	Vending = true,
	FloorCorner = true,
	Bathroom = true,
	ClassicTub = true,
	GlassShower = true,
	VintageTile = true,
	Dining = true,
	Laundry = true,
	Storage = true,
	Backrooms = true,
	Poolrooms = true,
	Radiation = true,
	Rift = true,
	Void = true,
	KingSuite = true,
	VIPLounge = true,
}

local function pickAnchor(room, rng)
	local used = {}
	for _, item in room.Encounters do
		if item.Anchor then used[item.Anchor] = true end
	end
	local preferred, fallback = {}, {}
	for _, marker in room.Model.AnomalyAnchor:GetChildren() do
		if used[marker] then continue end
		local kind = marker:GetAttribute("Kind")
		if EXCLUDED_KINDS[kind] then continue end
		table.insert(fallback, marker)
		if marker:GetAttribute("Hidden") or PREFERRED_KINDS[kind] then
			table.insert(preferred, marker)
		end
	end
	local pool = if #preferred > 0 then preferred else fallback
	if #pool == 0 then return nil end
	return pool[rng:NextInteger(1, #pool)]
end

function GoldenKey.Spawn(room, player, rng, luck, forceSpawn, onCollected)
	if room.Onboarding and not forceSpawn then return nil end
	if not forceSpawn and rng:NextNumber() >= GoldenKey.Chance(luck, room.Theme) then
		return nil
	end
	local anchor = pickAnchor(room, rng)
	if not anchor then return nil end
	local kind = anchor:GetAttribute("Kind")
	local yOffset = if kind == "Drawer" or kind == "UnderSink" then 0.45 else 1.35
	local baseCF = anchor.CFrame * CF(0, yOffset, 0)
	local model, shaft = buildModel(room.Model, baseCF)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "Золотой Ключ 13"
	prompt.ActionText = "Забрать (×1.5)"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.ClickablePrompt = true
	prompt.MaxActivationDistance = 7
	prompt.RequiresLineOfSight = not CLOSED_COMPARTMENTS[kind]
	prompt:SetAttribute("PromptAnim", "Quick")
	local targetRef = Instance.new("ObjectValue")
	targetRef.Name = "TargetPrimary"
	targetRef.Value = shaft
	targetRef.Parent = prompt
	prompt.Parent = shaft

	local closed = false
	local t = 0
	local conn = run.Heartbeat:Connect(function(dt)
		if closed or not model.Parent then return end
		t += dt
		local bob = math.sin(t * 2.2) * 0.22
		model:PivotTo(baseCF * CF(0, bob, 0) * angle(0, t * 1.15, 0))
	end)

	local function cleanup()
		if closed then return end
		closed = true
		conn:Disconnect()
		if model.Parent then model:Destroy() end
	end

	prompt.Triggered:Connect(function(who)
		if closed or room.HasKey or (player and who ~= player) then return end
		local root = who and who.Character and who.Character:FindFirstChild("HumanoidRootPart")
		if not root or (root.Position - shaft.Position).Magnitude > 11 then return end
		room.HasKey = true
		cleanup()
		if onCollected then onCollected() end
	end)

	room.GoldenKey = {
		Anchor = anchor,
		Model = model,
		Cleanup = cleanup,
		Collect = function()
			if closed or room.HasKey then return false end
			room.HasKey = true
			cleanup()
			if onCollected then onCollected() end
			return true
		end,
	}
	return room.GoldenKey
end

return GoldenKey
