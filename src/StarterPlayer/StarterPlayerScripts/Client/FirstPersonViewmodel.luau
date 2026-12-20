local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Configs"):WaitForChild("UpgradesConfig"))

local player = Players.LocalPlayer
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local STEP_NAME = "HotelFirstPerson"

local L1 = 1.65 -- Upper arm length
local L2 = 1.72 -- Forearm length
local MAX_REACH = L1 + L2 - 0.02
local ABORT_DISTANCE = 7.8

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
	local skinDefault = Color3.fromRGB(235, 198, 168)
	-- Full-bodied, realistic Roblox-scale hotel staff arm rig (no thin stick limbs).
	local upper = makePart(vm, side .. "UpperArm", V(0.68, 0.64, L1), SLEEVE_COLOR, Enum.Material.Fabric)
	local elbowJoint = makePart(vm, side .. "ElbowJoint", V(0.60, 0.60, 0.60), SLEEVE_COLOR, Enum.Material.Fabric, Enum.PartType.Ball)
	local forearm = makePart(vm, side .. "Forearm", V(0.58, 0.54, L2), SLEEVE_COLOR, Enum.Material.Fabric)
	local cuff = makePart(vm, side .. "Cuff", V(0.62, 0.58, 0.24), CUFF_COLOR, Enum.Material.Fabric)
	local cufflink = makePart(vm, side .. "Cufflink", V(0.11, 0.13, 0.13), BRASS_COLOR, Enum.Material.Metal, Enum.PartType.Ball)

	-- Seamless wrist bridge + substantial human palm + 2-segment articulated fingers + thumb.
	local wrist = makePart(vm, side .. "Wrist", V(0.42, 0.32, 0.24), skinDefault, Enum.Material.SmoothPlastic)
	local palm = makePart(vm, side .. "Palm", V(0.50, 0.22, 0.46), skinDefault, Enum.Material.SmoothPlastic)
	local knuckles = makePart(vm, side .. "Knuckles", V(0.47, 0.18, 0.24), skinDefault, Enum.Material.SmoothPlastic)
	local fingerTips = makePart(vm, side .. "FingerTips", V(0.45, 0.15, 0.22), skinDefault, Enum.Material.SmoothPlastic)
	local thumb = makePart(vm, side .. "Thumb", V(0.16, 0.16, 0.34), skinDefault, Enum.Material.SmoothPlastic)

	local skinParts = { wrist, palm, knuckles, fingerTips, thumb }
	local propItems = {}
	local rig = {
		Side = side,
		IsLeft = isLeft,
		Upper = upper,
		ElbowJoint = elbowJoint,
		Forearm = forearm,
		Cuff = cuff,
		Cufflink = cufflink,
		Wrist = wrist,
		Palm = palm,
		Knuckles = knuckles,
		FingerTips = fingerTips,
		Thumb = thumb,
		SkinParts = skinParts,
		PropItems = propItems,
	}

	local function addProp(name, size, offset, color, material, shape)
		local p = makePart(vm, name, size, color, material, shape)
		table.insert(propItems, { Part = p, Offset = offset })
		return p
	end

	if isLeft then
		addProp("FlashBarrel", V(0.92, 0.26, 0.26), CF(0.03, 0.10, -0.32) * A(0, math.pi * 0.5, 0), BODY_COLOR, Enum.Material.Metal, Enum.PartType.Cylinder)
		addProp("FlashBezel", V(0.15, 0.35, 0.35), CF(0.03, 0.10, -0.76) * A(0, math.pi * 0.5, 0), BRASS_COLOR, Enum.Material.Metal, Enum.PartType.Cylinder)
		local lens = addProp("FlashLens", V(0.05, 0.29, 0.29), CF(0.03, 0.10, -0.82) * A(0, math.pi * 0.5, 0), LENS_ON_COLOR, Enum.Material.Glass, Enum.PartType.Cylinder)
		lens.Transparency = 0.18
		rig.FlashLens = lens
		rig.MuzzleOffset = CF(0.03, 0.10, -0.92)
	else
		addProp("CamBody", V(0.66, 0.42, 0.32), CF(-0.04, 0.14, -0.30), BODY_COLOR, Enum.Material.Metal)
		addProp("CamGrip", V(0.20, 0.34, 0.24), CF(0.22, 0.0, -0.22), Color3.fromHex("171A26"), Enum.Material.SmoothPlastic)
		addProp("CamLensRing", V(0.16, 0.28, 0.28), CF(-0.04, 0.14, -0.49) * A(0, math.pi * 0.5, 0), BRASS_COLOR, Enum.Material.Metal, Enum.PartType.Cylinder)
		local lens = addProp("CamLens", V(0.06, 0.21, 0.21), CF(-0.04, 0.14, -0.56) * A(0, math.pi * 0.5, 0), SCAN_LENS_COLOR, Enum.Material.Glass, Enum.PartType.Cylinder)
		lens.Transparency = 0.22
		addProp("CamLed", V(0.065, 0.065, 0.04), CF(0.20, 0.26, -0.14), Color3.fromHex("69D4B5"), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	end
	return rig
end

local function segmentCF(a, b)
	local delta = b - a
	local dist = delta.Magnitude
	if dist < 0.001 then
		return CF(a), 0.05
	end
	return CFrame.lookAt((a + b) * 0.5, b), dist
end

local function solveTwoBoneIK(shoulder, target, pole)
	local toTarget = target - shoulder
	local rawDist = toTarget.Magnitude
	if rawDist < 0.001 then
		return shoulder, shoulder + V(0, -L1, 0), target
	end
	local dir = toTarget / rawDist
	-- Smoothly lean the virtual shoulder slightly forward so the palm physically reaches distant door handles.
	local effectiveShoulder = shoulder
	local leanLimit = MAX_REACH - 0.35
	if rawDist > leanLimit then
		local lean = math.min(2.2, rawDist - leanLimit)
		effectiveShoulder = shoulder + dir * lean
		toTarget = target - effectiveShoulder
		rawDist = toTarget.Magnitude
	end
	local d = math.clamp(rawDist, 0.25, MAX_REACH)
	local a = (L1 * L1 - L2 * L2 + d * d) / (2 * d)
	local h = math.sqrt(math.max(0, L1 * L1 - a * a))

	local ortho = pole - dir * pole:Dot(dir)
	if ortho.Magnitude < 0.001 then
		ortho = Vector3.new(0, -1, 0) - dir * (-dir.Y)
		if ortho.Magnitude < 0.001 then
			ortho = Vector3.new(1, 0, 0)
		end
	end
	local bendDir = ortho.Unit
	local elbow = effectiveShoulder + dir * a + bendDir * h
	local wrist = effectiveShoulder + dir * d
	return effectiveShoulder, elbow, wrist
end

local function poseArm(rig, shoulder, wristCF, pole, handCurl, propTuck)
	local effShoulder, elbow, wristPos = solveTwoBoneIK(shoulder, wristCF.Position, pole)

	local upperCF, upperLen = segmentCF(effShoulder, elbow)
	rig.Upper.Size = V(0.68, 0.64, upperLen)
	rig.Upper.CFrame = upperCF

	rig.ElbowJoint.CFrame = CF(elbow)

	local foreCF, foreLen = segmentCF(elbow, wristPos)
	rig.Forearm.Size = V(0.58, 0.54, foreLen)
	rig.Forearm.CFrame = foreCF

	local foreDir = (wristPos - elbow)
	local foreUnit = if foreDir.Magnitude > 0.001 then foreDir.Unit else V(0, 0, -1)
	local cuffPos = wristPos - foreUnit * 0.16
	local cuffCF = CFrame.lookAt(cuffPos, wristPos)
	rig.Cuff.CFrame = cuffCF
	local sideSign = if rig.IsLeft then -1 else 1
	rig.Cufflink.CFrame = cuffCF * CF(sideSign * 0.31, -0.04, 0)

	-- Place full-bodied hand cleanly at the IK wrist target with articulated 2-segment finger curl.
	local rotOnly = wristCF - wristCF.Position
	local handCF = CF(wristPos) * rotOnly
	rig.Wrist.CFrame = handCF * CF(0, 0, 0.02)
	rig.Palm.CFrame = handCF * CF(0, 0, -0.22)

	local knuckCF = handCF * CF(0, -0.04 * handCurl, -0.46) * A(math.rad(-10 - 28 * handCurl), 0, 0)
	rig.Knuckles.CFrame = knuckCF
	rig.FingerTips.CFrame = knuckCF * CF(0, -0.05 * handCurl, -0.19) * A(math.rad(-16 - 44 * handCurl), 0, 0)

	local thumbX = if rig.IsLeft then 0.27 else -0.27
	rig.Thumb.CFrame = handCF * CF(thumbX, 0.06, -0.24) * A(math.rad(-14 * handCurl), if rig.IsLeft then math.rad(-32) else math.rad(32), 0)

	-- Gently tuck held tool downward when the hand reaches out to grab a world target.
	local tuckCF = CF(0, -0.34 * propTuck, 0.16 * propTuck) * A(math.rad(-26 * propTuck), 0, 0)
	local propBase = handCF * tuckCF
	for _, item in rig.PropItems do
		item.Part.CFrame = propBase * item.Offset
	end
	return propBase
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

local function getObjectRef(prompt, name)
	local ref = prompt and prompt:FindFirstChild(name)
	if ref and ref:IsA("ObjectValue") and ref.Value then
		return ref.Value
	end
	return nil
end

local function resolveTargetPos(inst, camPos)
	if not inst or not inst.Parent then return nil end
	if inst:IsA("Attachment") then
		return inst.WorldPosition
	elseif inst:IsA("BasePart") then
		local gFront = inst:FindFirstChild("GripFront")
		local gBack = inst:FindFirstChild("GripBack")
		if gFront and gBack and gFront:IsA("Attachment") and gBack:IsA("Attachment") then
			local df = (gFront.WorldPosition - camPos).Magnitude
			local db = (gBack.WorldPosition - camPos).Magnitude
			return if df <= db then gFront.WorldPosition else gBack.WorldPosition
		end
		return inst.Position
	elseif inst:IsA("Model") then
		local p = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
		return p and p.Position
	end
	return nil
end

local function sortTwoHanded(camCF, t1, t2)
	local p1 = resolveTargetPos(t1, camCF.Position)
	local p2 = resolveTargetPos(t2, camCF.Position)
	if not p1 or not p2 then
		return t1, t2
	end
	local x1 = camCF:PointToObjectSpace(p1).X
	local x2 = camCF:PointToObjectSpace(p2).X
	if x1 <= x2 then
		return t1, t2
	else
		return t2, t1
	end
end

return function(hud)
	local vm = Instance.new("Model")
	vm.Name = "HotelFirstPersonViewmodel"
	local leftRig = buildArmRig(vm, "Left", true)
	local rightRig = buildArmRig(vm, "Right", false)

	-- Camera offset ONLY via Humanoid.CameraOffset (ZERO writes to camera.CFrame!).
	local peekOffsetVal = Instance.new("Vector3Value")
	peekOffsetVal.Value = Vector3.zero

	local activeCamTweens = {}
	local peekToken = 0
	local activeTask = nil -- { Kind, LeftTarget, RightTarget, StartTime, Duration, Interruptible, ... }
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

	-- Blend state for smooth IK transitions.
	local leftBlend, rightBlend = 0, 0
	local leftCurl, rightCurl = 0.25, 0.25
	local leftWorldPos, rightWorldPos = nil, nil
	local leftWristLocalRot = CFrame.identity
	local rightWristLocalRot = CFrame.identity

	-- Safe movement lock state (only locked during Door / Wardrobe / Curtains / ShowerCurtain).
	local moveLocked = false
	local savedWalkSpeed = nil
	local savedJumpPower = nil
	local savedJumpHeight = nil

	local function getHumanoidAndRoot()
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		return hum, root
	end

	local function lockMovement(hum, root)
		if not hum then return end
		if not moveLocked then
			savedWalkSpeed = if hum.WalkSpeed > 0 then hum.WalkSpeed else config.WalkSpeed
			savedJumpPower = hum.JumpPower
			savedJumpHeight = hum.JumpHeight
			moveLocked = true
		end
		hum.WalkSpeed = 0
		hum.JumpPower = 0
		hum.JumpHeight = 0
		if root then
			local vel = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = V(0, vel.Y, 0)
		end
	end

	local function unlockMovement(hum)
		if not moveLocked then return end
		local targetHum = hum or (player.Character and player.Character:FindFirstChildOfClass("Humanoid"))
		if targetHum then
			targetHum.WalkSpeed = savedWalkSpeed or config.WalkSpeed
			if savedJumpPower ~= nil then targetHum.JumpPower = savedJumpPower end
			if savedJumpHeight ~= nil then targetHum.JumpHeight = savedJumpHeight end
		end
		moveLocked = false
		savedWalkSpeed = nil
		savedJumpPower = nil
		savedJumpHeight = nil
	end

	local function cancelPeekTweens()
		peekToken += 1
		for _, tw in activeCamTweens do
			pcall(function() tw:Cancel() end)
		end
		table.clear(activeCamTweens)
	end

	local function easePeekToZero(dur)
		cancelPeekTweens()
		local tw = TweenService:Create(peekOffsetVal, TweenInfo.new(dur or 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Value = Vector3.zero,
		})
		table.insert(activeCamTweens, tw)
		tw:Play()
	end

	local function stopInteraction(smooth)
		activeTask = nil
		unlockMovement()
		if smooth then
			easePeekToZero(0.16)
		else
			cancelPeekTweens()
			peekOffsetVal.Value = Vector3.zero
		end
	end

	local function interruptLongAnim()
		if activeTask and (activeTask.Interruptible or activeTask.LockMove) then
			stopInteraction(true)
		end
	end

	local function tweenPeek(vec, durIn, holdDur, durOut)
		cancelPeekTweens()
		local myToken = peekToken
		local tIn = TweenService:Create(peekOffsetVal, TweenInfo.new(durIn, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Value = vec })
		table.insert(activeCamTweens, tIn)
		tIn:Play()
		task.delay(durIn + (holdDur or 0), function()
			if myToken ~= peekToken or activeTask == nil then return end
			local tOut = TweenService:Create(peekOffsetVal, TweenInfo.new(durOut or 0.18, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Value = Vector3.zero })
			table.insert(activeCamTweens, tOut)
			tOut:Play()
		end)
	end

	local function startInteraction(prompt)
		if not isFirstPerson then return end
		local camera = workspace.CurrentCamera
		if not camera then return end
		local kind = prompt:GetAttribute("PromptAnim") or "Quick"
		local t1 = getObjectRef(prompt, "TargetPrimary") or prompt.Parent
		local t2 = getObjectRef(prompt, "TargetSecondary")
		local now = os.clock()

		if kind == "Wardrobe" then
			local lT, rT = if t2 then sortTwoHanded(camera.CFrame, t1, t2) else t1, nil
			activeTask = { Kind = kind, LeftTarget = lT, RightTarget = rT or t1, StartTime = now, Duration = 0.65, Interruptible = true, LockMove = true }
			tweenPeek(V(0, -0.04, -0.14), 0.18, 0.28, 0.19)
		elseif kind == "Curtains" then
			local lT, rT = if t2 then sortTwoHanded(camera.CFrame, t1, t2) else t1, nil
			activeTask = { Kind = kind, LeftTarget = lT, RightTarget = rT or t1, StartTime = now, Duration = 0.87, Interruptible = true, LockMove = true }
			tweenPeek(V(0, 0.04, -0.18), 0.20, 0.45, 0.20)
		elseif kind == "ShowerCurtain" then
			activeTask = { Kind = kind, RightTarget = t1, StartTime = now, Duration = 0.90, Interruptible = true, LockMove = true }
			-- Cautious peek forward and slightly sideways via Humanoid.CameraOffset (NO camera.CFrame touch!).
			tweenPeek(V(0.22, -0.05, -0.26), 0.22, 0.46, 0.20)
		elseif kind == "Door" then
			activeTask = { Kind = kind, RightTarget = t1, StartTime = now, Duration = 0.64, Interruptible = true, LockMove = true }
		elseif kind == "UnderSink" then
			local lT, rT = if t2 then sortTwoHanded(camera.CFrame, t1, t2) else nil, t1
			activeTask = { Kind = kind, LeftTarget = lT, RightTarget = rT, StartTime = now, Duration = 0.44, Interruptible = false }
		elseif kind == "Drawer" then
			activeTask = { Kind = kind, RightTarget = t1, StartTime = now, Duration = 0.36, Interruptible = false }
		elseif kind == "SinkFaucet" then
			activeTask = { Kind = kind, RightTarget = t1, StartTime = now, Duration = 0.30, Interruptible = false }
		elseif kind == "ReceptionBell" then
			activeTask = { Kind = kind, RightTarget = t1, StartTime = now, Duration = 0.28, Interruptible = false }
		elseif kind == "LightSwitch" then
			activeTask = { Kind = kind, RightTarget = t1, StartTime = now, Duration = 0.26, Interruptible = false }
		elseif kind == "TableLamp" then
			activeTask = { Kind = kind, RightTarget = t1, StartTime = now, Duration = 0.26, Interruptible = false }
		else
			-- VendingButton, ToiletFlush, ExhaustVent, ExitElevator, GoldenKey, Quick
			activeTask = { Kind = kind, RightTarget = t1, StartTime = now, Duration = 0.26, Interruptible = false }
		end
		if activeTask and activeTask.LockMove then
			local hum, root = getHumanoidAndRoot()
			lockMovement(hum, root)
		end
	end

	local function evalArmBiomechanics(taskData, elapsed, isLeft, rawPos, camCF)
		local kind = taskData.Kind
		local dur = taskData.Duration
		local pos = rawPos
		local rot = CFrame.identity
		local curl = 0.7
		local w = 0

		local function envelope(tIn, holdEnd)
			if elapsed < tIn then
				return math.clamp(elapsed / tIn, 0, 1)
			elseif elapsed <= holdEnd then
				return 1
			else
				return 1 - math.clamp((elapsed - holdEnd) / math.max(0.01, dur - holdEnd), 0, 1)
			end
		end

		if kind == "Door" then
			-- Reach straight to live Handle (0..0.13), twist down 25 deg (0.13..0.26), push/pull along arc (0.26..0.48), release (0.48..0.64).
			w = envelope(0.13, 0.48)
			local twist = 0
			if elapsed >= 0.12 and elapsed <= 0.36 then
				twist = math.sin(math.clamp((elapsed - 0.12) / 0.24, 0, 1) * math.pi)
			end
			rot = A(math.rad(-10), 0, math.rad(-26 * twist))
			curl = 0.85
		elseif kind == "Wardrobe" then
			-- Both hands grip real left/right handles and track outward opening arcs.
			w = envelope(0.15, 0.49)
			local s = if isLeft then 1 else -1
			rot = A(math.rad(-6), math.rad(14 * s), math.rad(78 * s))
			curl = 0.85
		elseif kind == "Curtains" then
			-- Vertical pinch grip, thumbs inward, parting fabric wide apart.
			w = envelope(0.18, 0.70)
			local s = if isLeft then 1 else -1
			rot = A(0, math.rad(12 * s), math.rad(88 * s))
			curl = 0.92
		elseif kind == "ShowerCurtain" then
			-- Vertical grip sliding smoothly along the rod while head peeks sideways.
			w = envelope(0.18, 0.72)
			rot = A(0, math.rad(-12), math.rad(-88))
			curl = 0.9
		elseif kind == "LightSwitch" then
			-- Quick crisp vertical finger flick right at the toggle.
			w = envelope(0.09, 0.16)
			local flick = math.sin(math.clamp((elapsed - 0.08) / 0.12, 0, 1) * math.pi)
			pos = rawPos + camCF.UpVector * (-0.12 + 0.24 * flick)
			rot = A(math.rad(14 * flick - 7), 0, 0)
			curl = 0.35
		elseif kind == "ReceptionBell" then
			-- Clear top-down palm slap onto the plunger.
			w = envelope(0.09, 0.18)
			local arc = if elapsed < 0.10 then (1 - elapsed / 0.10) * 0.34 elseif elapsed < 0.15 then 0 else ((elapsed - 0.15) / 0.13) * 0.22
			pos = rawPos + V(0, arc, 0)
			rot = A(math.rad(-26), 0, 0)
			curl = 0.1
		elseif kind == "SinkFaucet" then
			-- Grip and rotate wrist ~38 degrees.
			w = envelope(0.10, 0.20)
			local twist = math.sin(math.clamp((elapsed - 0.09) / 0.16, 0, 1) * math.pi)
			rot = A(math.rad(-12), 0, math.rad(-38 * twist))
			curl = 0.85
		elseif kind == "Drawer" then
			-- Track the drawer front directly along its pull axis.
			w = envelope(0.09, 0.26)
			rot = A(math.rad(-14), 0, 0)
			curl = 0.88
		elseif kind == "UnderSink" then
			-- Track swinging under-sink cabinet door(s).
			w = envelope(0.10, 0.32)
			local s = if isLeft then 1 else -1
			rot = A(math.rad(-8), math.rad(10 * s), math.rad(72 * s))
			curl = 0.82
		elseif kind == "TableLamp" then
			-- Precise pinch click right under the shade lip.
			w = envelope(0.09, 0.17)
			rot = A(math.rad(12), 0, math.rad(-20))
			curl = 0.65
		else
			-- VendingButton, Quick, ToiletFlush, ExhaustVent, ExitElevator, GoldenKey.
			w = envelope(0.09, 0.16)
			rot = A(math.rad(-8), 0, 0)
			curl = 0.45
		end
		return pos, rot, curl, w
	end

	local function refreshSkinColor(character)
		if skinAppliedFor == character then return end
		skinAppliedFor = character
		local skin = readSkinColor(character)
		for _, rig in { leftRig, rightRig } do
			for _, part in rig.SkinParts do
				part.Color = skin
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
		unlockMovement()
		if not isFirstPerson and vm.Parent == nil then return end
		isFirstPerson = false
		stopInteraction(false)
		leftBlend, rightBlend = 0, 0
		leftWorldPos, rightWorldPos = nil, nil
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

	hud.OnSnap = function()
		if not isFirstPerson then return end
		interruptLongAnim()
		recoil = 1.0
	end
	hud.OnScare = function()
		interruptLongAnim()
	end

	ProximityPromptService.PromptTriggered:Connect(function(prompt, triggerPlayer)
		if triggerPlayer ~= player or not isFirstPerson then return end
		startInteraction(prompt)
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

		if hud.State.AwaitingChoice and activeTask then
			stopInteraction(true)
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

		-- Keep head/body/3rd-person Scanner Tool hidden every frame (prevents flicker).
		applyCharTransparency(char, 1)

		local camCF = camera.CFrame
		local camPos = camCF.Position

		-- Sync flashlight lens color with F / touch button state (no harsh neon glare).
		local flashOn = hud.FlashlightOn ~= false
		if flashOn ~= lastFlashState then
			lastFlashState = flashOn
			leftRig.FlashLens.Color = if flashOn then LENS_ON_COLOR else LENS_OFF_COLOR
			leftRig.FlashLens.Transparency = if flashOn then 0.14 else 0.55
		end

		-- Velocity-scaled breathing & bobbing (applied ONLY via Humanoid.CameraOffset — never camera.CFrame!).
		local vel = if root then root.AssemblyLinearVelocity else Vector3.zero
		local horizSpeed = Vector2.new(vel.X, vel.Z).Magnitude
		smoothSpeed += (math.min(horizSpeed, 22) - smoothSpeed) * math.min(1, dt * 8)
		local moveAlpha = math.clamp(smoothSpeed / 14, 0, 1.35)
		local t = os.clock()
		bobPhase += dt * (2.2 + moveAlpha * 8.0)

		local breathY = math.sin(t * 1.8) * 0.014
		local bobX = math.cos(bobPhase * 0.5) * 0.036 * moveAlpha
		local bobY = math.abs(math.sin(bobPhase)) * 0.046 * moveAlpha

		-- Guaranteed non-accumulating camera offset (bob + optional peek Tween offset).
		hum.CameraOffset = V(bobX * 0.35, -bobY * 1.25 + breathY * 0.5, 0) + peekOffsetVal.Value

		-- Inertial sway from camera turning.
		local look = camCF.LookVector
		if lastLook then
			local deltaLook = look - lastLook
			local targetSway = Vector2.new(
				math.clamp(-deltaLook:Dot(camCF.RightVector) * 0.42, -0.07, 0.07),
				math.clamp(-deltaLook:Dot(camCF.UpVector) * 0.42, -0.05, 0.05)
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
		local recoilCF = CF(0, 0.05 * recoil, 0.14 * recoil) * A(math.rad(9 * recoil), 0, 0)

		-- Evaluate active world-space IK interaction targets (auto-abort if player runs > 7.8 studs away).
		local targetLW, targetRW = 0, 0
		local targetLCurl, targetRCurl = 0.25, 0.25
		if activeTask then
			local elapsed = os.clock() - activeTask.StartTime
			if elapsed >= activeTask.Duration then
				stopInteraction(true)
			else
				if activeTask.LockMove then
					lockMovement(hum, root)
				end
				local lp = activeTask.LeftTarget and resolveTargetPos(activeTask.LeftTarget, camPos)
				local rp = activeTask.RightTarget and resolveTargetPos(activeTask.RightTarget, camPos)
				local tooFar = (lp and (lp - camPos).Magnitude > ABORT_DISTANCE) or (rp and (rp - camPos).Magnitude > ABORT_DISTANCE)
				if tooFar or (not lp and not rp) then
					stopInteraction(true)
				else
					if lp then
						local p, r, c, w = evalArmBiomechanics(activeTask, elapsed, true, lp, camCF)
						leftWorldPos, leftWristLocalRot, targetLCurl, targetLW = p, r, c, w
					end
					if rp then
						local p, r, c, w = evalArmBiomechanics(activeTask, elapsed, false, rp, camCF)
						rightWorldPos, rightWristLocalRot, targetRCurl, targetRW = p, r, c, w
					end
				end
			end
		end

		local blendRate = math.min(1, dt * 14)
		leftBlend += (targetLW - leftBlend) * blendRate
		rightBlend += (targetRW - rightBlend) * blendRate
		leftCurl += (targetLCurl - leftCurl) * blendRate
		rightCurl += (targetRCurl - rightCurl) * blendRate

		-- Compact peripheral resting wrist frames for fuller hands (clear of center viewfinder, thumbstick & SNAP button).
		local touch = UserInputService.TouchEnabled
		local leftRestBase = if touch
			then CF(-1.02, -0.96, -1.18) * A(math.rad(-2), math.rad(10), math.rad(4))
			else CF(-1.12, -0.90, -1.26) * A(math.rad(-2), math.rad(10), math.rad(4))
		local rightRestBase = if touch
			then CF(1.00, -1.00, -1.20) * A(math.rad(-2), math.rad(-12), math.rad(-4))
			else CF(1.12, -0.94, -1.30) * A(math.rad(-2), math.rad(-12), math.rad(-4))

		local swayL = CF(smoothSway.X + bobX, smoothSway.Y + breathY - bobY * 0.5, 0)
		local swayR = CF(smoothSway.X + bobX * 0.9, smoothSway.Y + breathY * 0.9 - bobY * 0.5, 0)

		local leftRestCF = camCF * leftRestBase * swayL
		local rightRestCF = camCF * rightRestBase * swayR * recoilCF

		-- Blend wrist targets in WORLD space so hands physically ride along with moving handles & curtains!
		local leftWristCF = leftRestCF
		if leftBlend > 0.002 and leftWorldPos then
			local targetCF = CF(leftWorldPos) * (camCF - camCF.Position) * leftWristLocalRot
			leftWristCF = leftRestCF:Lerp(targetCF, leftBlend)
		end

		local rightWristCF = rightRestCF
		if rightBlend > 0.002 and rightWorldPos then
			local targetCF = CF(rightWorldPos) * (camCF - camCF.Position) * rightWristLocalRot
			rightWristCF = rightRestCF:Lerp(targetCF, rightBlend)
		end

		-- Virtual shoulders anchored smoothly behind/below camera, with elbows naturally pointing downward & outward.
		local leftShoulder = (camCF * CF(-1.05, -0.88, 0.42)).Position
		local rightShoulder = (camCF * CF(1.05, -0.88, 0.42)).Position
		local leftPole = (-camCF.UpVector * 1.0 - camCF.RightVector * 0.7).Unit
		local rightPole = (-camCF.UpVector * 1.0 + camCF.RightVector * 0.7).Unit

		local leftPropBase = poseArm(leftRig, leftShoulder, leftWristCF, leftPole, leftCurl, leftBlend)
		poseArm(rightRig, rightShoulder, rightWristCF, rightPole, rightCurl, rightBlend)

		hud.ViewmodelMuzzle = (leftPropBase * leftRig.MuzzleOffset).Position
	end)
end
