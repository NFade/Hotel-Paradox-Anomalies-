local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local STEP_NAME = "HotelFirstPerson"

local SLEEVE_COLOR = Color3.fromHex("2B1E28")
local CUFF_COLOR = Color3.fromHex("EDE7DC")
local BRASS_COLOR = Color3.fromHex("BD9765")
local BODY_COLOR = Color3.fromHex("222638")
local LENS_OFF_COLOR = Color3.fromHex("2A2D36")
local LENS_ON_COLOR = Color3.fromHex("FFE4B2")
local SCAN_LENS_COLOR = Color3.fromHex("527D86")

local function makePart(parent, name, size, color, material, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then p.Shape = shape end
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function buildArmRig(vm, side, isLeft)
	-- Local coordinates: +Z points toward camera, -Z points forward into the world.
	local items = {}
	local function add(name, size, offset, color, material, shape, isSkin)
		local p = makePart(vm, name, size, color, material, shape)
		table.insert(items, { Part = p, Offset = offset, IsSkin = isSkin == true })
		return p
	end

	-- Hotel staff burgundy sleeve, crisp cream cuff, brass cufflink, hand + thumb.
	add(side .. "Sleeve", V(0.32, 0.30, 1.05), CF(0, -0.02, 0.62), SLEEVE_COLOR, Enum.Material.Fabric)
	add(side .. "Cuff", V(0.335, 0.315, 0.14), CF(0, -0.015, 0.06), CUFF_COLOR, Enum.Material.Fabric)
	local cufflinkX = if isLeft then -0.175 else 0.175
	add(side .. "Cufflink", V(0.06, 0.08, 0.08), CF(cufflinkX, -0.03, 0.06), BRASS_COLOR, Enum.Material.Metal, Enum.PartType.Ball)
	add(side .. "Hand", V(0.27, 0.25, 0.34), CF(0, 0, -0.16), Color3.fromRGB(235, 198, 168), Enum.Material.SmoothPlastic, nil, true)
	local thumbX = if isLeft then 0.15 else -0.15
	add(side .. "Thumb", V(0.09, 0.11, 0.20), CF(thumbX, 0.09, -0.18) * A(0, if isLeft then -0.35 else 0.35, 0), Color3.fromRGB(235, 198, 168), Enum.Material.SmoothPlastic, nil, true)

	local refs = { Items = items }
	if isLeft then
		-- Sleek compact flashlight tucked cleanly in the left hand.
		local barrel = add("FlashBarrel", V(0.62, 0.16, 0.16), CF(0.02, 0.04, -0.34) * A(0, math.pi * 0.5, 0), BODY_COLOR, Enum.Material.Metal, Enum.PartType.Cylinder)
		add("FlashBezel", V(0.10, 0.22, 0.22), CF(0.02, 0.04, -0.66) * A(0, math.pi * 0.5, 0), BRASS_COLOR, Enum.Material.Metal, Enum.PartType.Cylinder)
		local lens = add("FlashLens", V(0.04, 0.18, 0.18), CF(0.02, 0.04, -0.71) * A(0, math.pi * 0.5, 0), LENS_ON_COLOR, Enum.Material.Glass, Enum.PartType.Cylinder)
		lens.Transparency = 0.18
		refs.FlashLens = lens
		refs.FlashBarrel = barrel
		refs.MuzzleOffset = CF(0.02, 0.04, -0.78)
	else
		-- Sleek compact anomaly scanner camera in the right hand.
		add("CamBody", V(0.42, 0.28, 0.22), CF(-0.02, 0.06, -0.32), BODY_COLOR, Enum.Material.Metal)
		add("CamGrip", V(0.14, 0.24, 0.16), CF(0.14, -0.02, -0.26), Color3.fromHex("171A26"), Enum.Material.SmoothPlastic)
		add("CamLensRing", V(0.12, 0.19, 0.19), CF(-0.02, 0.06, -0.45) * A(0, math.pi * 0.5, 0), BRASS_COLOR, Enum.Material.Metal, Enum.PartType.Cylinder)
		local lens = add("CamLens", V(0.05, 0.14, 0.14), CF(-0.02, 0.06, -0.50) * A(0, math.pi * 0.5, 0), SCAN_LENS_COLOR, Enum.Material.Glass, Enum.PartType.Cylinder)
		lens.Transparency = 0.22
		add("CamLed", V(0.045, 0.045, 0.03), CF(0.13, 0.15, -0.20), Color3.fromHex("69D4B5"), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	end
	return refs
end

local function readSkinColor(character)
	if not character then return Color3.fromRGB(235, 198, 168) end
	local bc = character:FindFirstChildOfClass("BodyColors")
	if bc then return bc.RightArmColor3 end
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	if hand and hand:IsA("BasePart") then return hand.Color end
	return Color3.fromRGB(235, 198, 168)
end

local function applyCharTransparency(character, value)
	if not character then return end
	for _, desc in character:GetDescendants() do
		if desc:IsA("BasePart") or desc:IsA("Decal") then
			desc.LocalTransparencyModifier = value
		end
	end
end

return function(hud)
	local vm = Instance.new("Model")
	vm.Name = "HotelFirstPersonViewmodel"
	local leftRig = buildArmRig(vm, "Left", true)
	local rightRig = buildArmRig(vm, "Right", false)

	-- Animated CFrame/camera offset values driven by TweenService.
	local leftAnim = Instance.new("CFrameValue")
	local rightAnim = Instance.new("CFrameValue")
	local camPitch = Instance.new("NumberValue")
	local camRoll = Instance.new("NumberValue")
	local camForward = Instance.new("NumberValue")

	local activeTweens = {}
	local animToken = 0
	local activeAnimKind = nil
	local isFirstPerson = false
	local bobPhase = 0
	local smoothSpeed = 0
	local smoothSway = Vector2.zero
	local lastLook = nil
	local recoil = 0
	local lastHealth = nil
	local charConns = {}
	local currentCharacter = nil
	local skinAppliedFor = nil
	local lastFlashState = nil

	local function cancelAnimTweens(snapCamera)
		animToken += 1
		activeAnimKind = nil
		for _, tw in activeTweens do
			pcall(function() tw:Cancel() end)
		end
		table.clear(activeTweens)
		if snapCamera then
			local info = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			table.insert(activeTweens, TweenService:Create(leftAnim, info, { Value = CFrame.identity }))
			table.insert(activeTweens, TweenService:Create(rightAnim, info, { Value = CFrame.identity }))
			table.insert(activeTweens, TweenService:Create(camPitch, info, { Value = 0 }))
			table.insert(activeTweens, TweenService:Create(camRoll, info, { Value = 0 }))
			table.insert(activeTweens, TweenService:Create(camForward, info, { Value = 0 }))
			for _, tw in activeTweens do tw:Play() end
		end
	end

	local function interruptLongAnim()
		if activeAnimKind == "Curtains" or activeAnimKind == "ShowerCurtain" or activeAnimKind == "Wardrobe" then
			cancelAnimTweens(true)
		end
	end

	local function runKeyframes(kind, steps)
		cancelAnimTweens(false)
		activeAnimKind = kind
		local myToken = animToken
		task.spawn(function()
			for _, step in steps do
				if myToken ~= animToken then return end
				local info = TweenInfo.new(step.Dur, step.Style or Enum.EasingStyle.Sine, step.Dir or Enum.EasingDirection.InOut)
				local batch = {}
				if step.L then table.insert(batch, TweenService:Create(leftAnim, info, { Value = step.L })) end
				if step.R then table.insert(batch, TweenService:Create(rightAnim, info, { Value = step.R })) end
				if step.Pitch ~= nil then table.insert(batch, TweenService:Create(camPitch, info, { Value = step.Pitch })) end
				if step.Roll ~= nil then table.insert(batch, TweenService:Create(camRoll, info, { Value = step.Roll })) end
				if step.Fwd ~= nil then table.insert(batch, TweenService:Create(camForward, info, { Value = step.Fwd })) end
				activeTweens = batch
				for _, tw in batch do tw:Play() end
				task.wait(step.Dur)
			end
			if myToken == animToken then
				activeAnimKind = nil
			end
		end)
	end

	local function playInteractionAnim(kind)
		if not isFirstPerson then return end
		if kind == "Door" then
			-- Weighty ~0.45s door push without blocking running/sprint chases.
			runKeyframes("Door", {
				{ Dur = 0.14, R = CF(-0.18, 0.22, -0.52) * A(math.rad(-14), math.rad(10), math.rad(-12)), Pitch = math.rad(-1.2), Roll = math.rad(1.0), Fwd = 0.10, Style = Enum.EasingStyle.Quad, Dir = Enum.EasingDirection.Out },
				{ Dur = 0.16, R = CF(-0.22, 0.24, -0.78) * A(math.rad(-22), math.rad(18), math.rad(-32)), Pitch = math.rad(-2.5), Roll = math.rad(1.8), Fwd = 0.18 },
				{ Dur = 0.15, R = CFrame.identity, Pitch = 0, Roll = 0, Fwd = 0, Style = Enum.EasingStyle.Quad, Dir = Enum.EasingDirection.Out },
			})
		elseif kind == "Wardrobe" then
			-- Weighty ~0.55s two-handed wardrobe swing.
			runKeyframes("Wardrobe", {
				{ Dur = 0.16, L = CF(0.32, 0.28, -0.55) * A(math.rad(-12), math.rad(-12), 0), R = CF(-0.32, 0.28, -0.55) * A(math.rad(-12), math.rad(12), 0), Pitch = math.rad(-1.4), Fwd = 0.12 },
				{ Dur = 0.22, L = CF(-0.24, 0.30, -0.68) * A(math.rad(-14), math.rad(28), math.rad(12)), R = CF(0.24, 0.30, -0.68) * A(math.rad(-14), math.rad(-28), math.rad(-12)), Pitch = math.rad(-2.0), Fwd = 0.18 },
				{ Dur = 0.17, L = CFrame.identity, R = CFrame.identity, Pitch = 0, Fwd = 0 },
			})
		elseif kind == "Curtains" then
			-- Suspenseful ~0.85s two-handed curtain part (interruptible by SNAP/damage/scare!).
			runKeyframes("Curtains", {
				{ Dur = 0.22, L = CF(0.46, 0.42, -0.62) * A(math.rad(-16), math.rad(-18), 0), R = CF(-0.46, 0.42, -0.62) * A(math.rad(-16), math.rad(18), 0), Pitch = math.rad(-1.0), Fwd = 0.12 },
				{ Dur = 0.42, L = CF(-0.30, 0.44, -0.74) * A(math.rad(-12), math.rad(34), math.rad(16)), R = CF(0.30, 0.44, -0.74) * A(math.rad(-12), math.rad(-34), math.rad(-16)), Pitch = math.rad(-1.5), Fwd = 0.25 },
				{ Dur = 0.21, L = CFrame.identity, R = CFrame.identity, Pitch = 0, Fwd = 0 },
			})
		elseif kind == "ShowerCurtain" then
			-- Suspenseful ~0.95s cautious peek & sideways shower-curtain slide (interruptible!).
			runKeyframes("ShowerCurtain", {
				{ Dur = 0.24, R = CF(-0.22, 0.36, -0.58) * A(math.rad(-18), math.rad(14), math.rad(-10)), Pitch = math.rad(-1.5), Roll = math.rad(-3.2), Fwd = 0.22 },
				{ Dur = 0.48, R = CF(0.36, 0.38, -0.72) * A(math.rad(-14), math.rad(-30), math.rad(-18)), Pitch = math.rad(-2.0), Roll = math.rad(-4.5), Fwd = 0.35 },
				{ Dur = 0.23, R = CFrame.identity, Pitch = 0, Roll = 0, Fwd = 0 },
			})
		else
			-- Class A: crisp ~0.28s quick reach/tap with zero movement slowdown.
			runKeyframes("Quick", {
				{ Dur = 0.11, R = CF(-0.14, 0.18, -0.44) * A(math.rad(-12), math.rad(8), math.rad(-6)), Style = Enum.EasingStyle.Quad, Dir = Enum.EasingDirection.Out },
				{ Dur = 0.17, R = CFrame.identity, Style = Enum.EasingStyle.Quad, Dir = Enum.EasingDirection.Out },
			})
		end
	end

	local function refreshSkinColor(character)
		if skinAppliedFor == character then return end
		skinAppliedFor = character
		local skin = readSkinColor(character)
		for _, rig in { leftRig, rightRig } do
			for _, item in rig.Items do
				if item.IsSkin then item.Part.Color = skin end
			end
		end
	end

	local function clearCharConns()
		for _, c in charConns do
			if c and c.Connected then c:Disconnect() end
		end
		table.clear(charConns)
	end

	local function exitFirstPerson()
		if not isFirstPerson and vm.Parent == nil then return end
		isFirstPerson = false
		cancelAnimTweens(false)
		leftAnim.Value = CFrame.identity
		rightAnim.Value = CFrame.identity
		camPitch.Value, camRoll.Value, camForward.Value = 0, 0, 0
		recoil, smoothSpeed, smoothSway, lastLook = 0, 0, Vector2.zero, nil
		vm.Parent = nil
		hud.ViewmodelMuzzle = nil
		player.CameraMode = Enum.CameraMode.Classic
		player.CameraMinZoomDistance = 0.5
		player.CameraMaxZoomDistance = 14
		local char = player.Character
		if char then
			applyCharTransparency(char, 0)
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then hum.CameraOffset = Vector3.zero end
		end
	end

	local function bindCharacter(character)
		if currentCharacter == character then return end
		clearCharConns()
		currentCharacter = character
		skinAppliedFor = nil
		lastHealth = nil
		if not character then return end
		refreshSkinColor(character)
		table.insert(charConns, character.DescendantAdded:Connect(function(desc)
			if isFirstPerson and (desc:IsA("BasePart") or desc:IsA("Decal")) then
				desc.LocalTransparencyModifier = 1
			elseif desc:IsA("BodyColors") then
				skinAppliedFor = nil
				refreshSkinColor(character)
			end
		end))
		local hum = character:WaitForChild("Humanoid", 5)
		if hum and currentCharacter == character then
			lastHealth = hum.Health
			table.insert(charConns, hum.HealthChanged:Connect(function(hp)
				if lastHealth and hp < lastHealth then
					interruptLongAnim()
				end
				lastHealth = hp
			end))
			table.insert(charConns, hum.Died:Connect(function()
				exitFirstPerson()
			end))
		end
	end

	if player.Character then task.spawn(bindCharacter, player.Character) end
	player.CharacterAdded:Connect(function(char)
		task.spawn(bindCharacter, char)
	end)
	player.CharacterRemoving:Connect(function()
		exitFirstPerson()
		clearCharConns()
		currentCharacter = nil
		skinAppliedFor = nil
	end)

	-- Wire SNAP recoil & scare interruption hooks through HUD table.
	hud.OnSnap = function()
		if not isFirstPerson then return end
		interruptLongAnim()
		recoil = 1.0
	end
	hud.OnScare = function()
		interruptLongAnim()
	end

	-- Works identically for keyboard E and mobile/tablet tap on ProximityPrompt!
	ProximityPromptService.PromptTriggered:Connect(function(prompt, triggerPlayer)
		if triggerPlayer ~= player or not isFirstPerson then return end
		local kind = prompt:GetAttribute("PromptAnim") or "Quick"
		playInteractionAnim(kind)
	end)

	GuiService.MenuOpened:Connect(interruptLongAnim)

	RunService:BindToRenderStep(STEP_NAME, Enum.RenderPriority.Camera.Value + 1, function(dt)
		local camera = workspace.CurrentCamera
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local shouldFP = hud.State.Location ~= nil and char ~= nil and hum ~= nil and hum.Health > 0 and camera ~= nil

		if not shouldFP then
			if isFirstPerson or player.CameraMode ~= Enum.CameraMode.Classic then
				exitFirstPerson()
			end
			return
		end

		if not isFirstPerson then
			isFirstPerson = true
			player.CameraMode = Enum.CameraMode.LockFirstPerson
			player.CameraMinZoomDistance = 0.5
			refreshSkinColor(char)
			applyCharTransparency(char, 1)
			lastLook = camera.CFrame.LookVector
		end

		if vm.Parent ~= camera then
			vm.Parent = camera
		end

		-- Keep head/body/3rd-person Scanner Tool hidden every frame (prevents flicker after equip/respawn).
		applyCharTransparency(char, 1)

		-- Apply subtle camera pitch/roll/peek from weighty animations (Door, Wardrobe, Curtains, ShowerCurtain).
		local pitch, roll, fwd = camPitch.Value, camRoll.Value, camForward.Value
		if math.abs(pitch) > 0.0001 or math.abs(roll) > 0.0001 or math.abs(fwd) > 0.0001 then
			camera.CFrame = camera.CFrame * CF(0, 0, -fwd) * A(pitch, 0, roll)
		end

		-- Sync flashlight lens color with F / touch button state (zero harsh neon glare).
		local flashOn = hud.FlashlightOn ~= false
		if flashOn ~= lastFlashState then
			lastFlashState = flashOn
			leftRig.FlashLens.Color = if flashOn then LENS_ON_COLOR else LENS_OFF_COLOR
			leftRig.FlashLens.Transparency = if flashOn then 0.14 else 0.55
		end

		-- Smooth velocity-based walk bobbing + idle breathing.
		local vel = if root then root.AssemblyLinearVelocity else Vector3.zero
		local horizSpeed = Vector2.new(vel.X, vel.Z).Magnitude
		smoothSpeed += (math.min(horizSpeed, 22) - smoothSpeed) * math.min(1, dt * 8)
		local moveAlpha = math.clamp(smoothSpeed / 14, 0, 1.35)
		local t = os.clock()
		bobPhase += dt * (2.2 + moveAlpha * 8.0)

		local breathY = math.sin(t * 1.8) * 0.014
		local bobX = math.cos(bobPhase * 0.5) * 0.038 * moveAlpha
		local bobY = math.abs(math.sin(bobPhase)) * 0.048 * moveAlpha

		-- Subtle camera view bobbing (kept gentle so it never causes motion sickness).
		hum.CameraOffset = V(bobX * 0.35, -bobY * 1.35 + breathY * 0.5, 0)

		-- Inertial sway from camera turning.
		local look = camera.CFrame.LookVector
		if lastLook then
			local rightVec = camera.CFrame.RightVector
			local upVec = camera.CFrame.UpVector
			local deltaLook = look - lastLook
			local targetSway = Vector2.new(
				math.clamp(-deltaLook:Dot(rightVec) * 0.45, -0.08, 0.08),
				math.clamp(-deltaLook:Dot(upVec) * 0.45, -0.06, 0.06)
			)
			smoothSway = smoothSway:Lerp(targetSway, math.min(1, dt * 10))
		end
		lastLook = look

		-- Scanner recoil decay.
		if recoil > 0.001 then
			recoil = math.max(0, recoil - dt * 4.5)
		else
			recoil = 0
		end
		local recoilCF = CF(0, 0.055 * recoil, 0.16 * recoil) * A(math.rad(10 * recoil), 0, 0)

		-- Compact peripheral resting positions (tighter on touch screens to clear thumbstick & SNAP button).
		local touch = UserInputService.TouchEnabled
		local leftBase = if touch
			then CF(-0.82, -0.84, -1.16) * A(math.rad(-3), math.rad(12), math.rad(4))
			else CF(-0.92, -0.78, -1.22) * A(math.rad(-3), math.rad(12), math.rad(4))
		local rightBase = if touch
			then CF(0.80, -0.88, -1.18) * A(math.rad(-2), math.rad(-14), math.rad(-4))
			else CF(0.92, -0.82, -1.26) * A(math.rad(-2), math.rad(-14), math.rad(-4))

		local swayL = CF(smoothSway.X + bobX, smoothSway.Y + breathY - bobY * 0.55, 0)
		local swayR = CF(smoothSway.X + bobX * 0.9, smoothSway.Y + breathY * 0.9 - bobY * 0.55, 0)

		local leftRoot = camera.CFrame * leftBase * swayL * leftAnim.Value
		local rightRoot = camera.CFrame * rightBase * swayR * rightAnim.Value * recoilCF

		for _, item in leftRig.Items do
			item.Part.CFrame = leftRoot * item.Offset
		end
		for _, item in rightRig.Items do
			item.Part.CFrame = rightRoot * item.Offset
		end

		hud.ViewmodelMuzzle = (leftRoot * leftRig.MuzzleOffset).Position
	end)
end
