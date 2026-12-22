local tweenService = game:GetService("TweenService")
local debris = game:GetService("Debris")

local InteractiveProps = {}

local SOUND_ASSETS = {
	Bell = "rbxasset://sounds/electronicpingshort.wav",
	Switch = "rbxasset://sounds/button.wav",
	Slide = "rbxasset://sounds/action_footsteps_plastic.mp3",
	Flush = "rbxasset://sounds/action_swim.mp3",
	Water = "rbxasset://sounds/action_swim.mp3",
	Hum = "rbxasset://sounds/uuhhh.mp3",
}

local function playSound(parent, assetKey, volume, pitch, looped)
	local soundId = SOUND_ASSETS[assetKey]
	if not soundId or not parent or not parent.Parent then return nil end
	local created
	pcall(function()
		local s = Instance.new("Sound")
		s.Name = "PropSFX_" .. assetKey
		s.SoundId = soundId
		s.Volume = volume or 0.35
		s.PlaybackSpeed = pitch or 1
		s.RollOffMaxDistance = 32
		s.RollOffMinDistance = 4
		s.Looped = looped == true
		s.Parent = parent
		s:Play()
		if not looped then
			debris:AddItem(s, 3.5)
		end
		created = s
	end)
	return created
end

local function attachTarget(prompt, name, inst)
	if not prompt or not inst then return end
	local existing = prompt:FindFirstChild(name)
	if existing and existing:IsA("ObjectValue") then
		existing.Value = inst
		return existing
	end
	local ref = Instance.new("ObjectValue")
	ref.Name = name
	ref.Value = inst
	ref.Parent = prompt
	return ref
end

local function makePrompt(parent, objectText, actionText, maxDist, promptAnim)
	local existing = parent:FindFirstChildOfClass("ProximityPrompt")
	if existing then
		existing.ClickablePrompt = true
		existing.RequiresLineOfSight = false
		if promptAnim then existing:SetAttribute("PromptAnim", promptAnim) end
		return existing
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "InteractivePrompt"
	prompt.ObjectText = objectText
	prompt.ActionText = actionText
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = maxDist or 7
	prompt.RequiresLineOfSight = false
	prompt.ClickablePrompt = true
	prompt:SetAttribute("PromptAnim", promptAnim or "Quick")
	prompt.Parent = parent
	return prompt
end

local function resolveOwnerUserId(owner)
	if typeof(owner) == "number" then return owner end
	if typeof(owner) == "Instance" and owner:IsA("Player") then return owner.UserId end
	return nil
end

local function allowed(player, ownerUserId, anchorPart, maxDist)
	if ownerUserId and player.UserId ~= ownerUserId then return false end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or not anchorPart or not anchorPart.Parent then return false end
	return (root.Position - anchorPart.Position).Magnitude <= (maxDist + 4.5)
end

local function promptPart(inst)
	if inst:IsA("BasePart") then return inst end
	if inst:IsA("Model") then
		return inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function bindReceptionBell(inst, ownerUserId)
	local bell = promptPart(inst)
	if not bell then return end
	local plunger = if inst:IsA("Model") then inst:FindFirstChild("BellPlunger") else nil
	local target = plunger or bell
	local restCF = target.CFrame
	local busy = false
	local prompt = makePrompt(bell, "Звонок", "Позвонить", 7, "ReceptionBell")
	attachTarget(prompt, "TargetPrimary", target)
	prompt.Triggered:Connect(function(player)
		if busy or not allowed(player, ownerUserId, bell, prompt.MaxActivationDistance) then return end
		busy = true
		playSound(bell, "Bell", 0.35, 1.85, false)
		local down = tweenService:Create(target, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = restCF * CFrame.new(0, -0.09, 0),
		})
		down:Play()
		down.Completed:Once(function()
			if not target.Parent then busy = false; return end
			local up = tweenService:Create(target, TweenInfo.new(0.14, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), {
				CFrame = restCF,
			})
			up:Play()
			up.Completed:Once(function()
				busy = false
			end)
		end)
	end)
end

local function collectRoomLights(model, switchInst, switchPart)
	local roomKey = switchInst:GetAttribute("RoomKey") or switchPart:GetAttribute("RoomKey")
	local segTag = switchInst:GetAttribute("SegmentTag") or switchPart:GetAttribute("SegmentTag")
	local lights = {}
	for _, desc in model:GetDescendants() do
		if not desc:IsA("PointLight") then continue end
		local parent = desc.Parent
		if not parent then continue end
		if parent.Name == "ExitIndicator" or parent.Name == "ExitLintel" or parent.Name == "SinkFaucet" then continue end
		-- Skip independent standing floor lamps / table lamps so wall switches only toggle room overhead/vanity lights.
		local anc = parent
		local insideLamp = false
		while anc and anc ~= model do
			if anc:GetAttribute("InteractiveKind") == "TableLamp" then
				insideLamp = true
				break
			end
			anc = anc.Parent
		end
		if insideLamp then continue end
		local pKey = parent:GetAttribute("RoomKey")
		local pTag = parent:GetAttribute("SegmentTag")
		local match = false
		if roomKey and pKey and tostring(pKey) == tostring(roomKey) then
			match = true
		elseif segTag and pTag and tostring(pTag) == tostring(segTag) then
			match = true
		elseif parent:IsA("BasePart") and (parent.Position - switchPart.Position).Magnitude <= 22 then
			match = true
		end
		if match then
			table.insert(lights, desc)
		end
	end
	return lights
end

local function bindLightSwitch(model, inst, ownerUserId)
	local part = promptPart(inst)
	if not part then return end
	local toggle = if inst:IsA("Model") then inst:FindFirstChild("SwitchToggle") else nil
	local restCF = toggle and toggle.CFrame
	local lights = collectRoomLights(model, inst, part)
	local on = true
	inst:SetAttribute("SwitchOn", on)
	local prompt = makePrompt(part, "Выключатель", "Выключить", 6.5, "LightSwitch")
	attachTarget(prompt, "TargetPrimary", toggle or part)
	prompt.Triggered:Connect(function(player)
		if not allowed(player, ownerUserId, part, prompt.MaxActivationDistance) then return end
		on = not on
		inst:SetAttribute("SwitchOn", on)
		prompt.ActionText = if on then "Выключить" else "Включить"
		playSound(part, "Switch", 0.3, if on then 1.25 else 0.9, false)
		for _, lt in lights do
			if lt.Parent then lt.Enabled = on end
		end
		if toggle and restCF then
			local tilt = if on then math.rad(-14) else math.rad(14)
			tweenService:Create(toggle, TweenInfo.new(0.08, Enum.EasingStyle.Quad), {
				CFrame = restCF * CFrame.Angles(tilt, 0, 0),
			}):Play()
		end
	end)
end

local function bindTableLamp(inst, ownerUserId)
	local root = promptPart(inst)
	if not root then return end
	local shades = {}
	local lights = {}
	local searchRoot = if inst:IsA("Model") then inst else inst.Parent
	if searchRoot then
		for _, desc in searchRoot:GetDescendants() do
			if desc:IsA("Light") then
				table.insert(lights, desc)
			elseif desc:IsA("BasePart") and (desc.Name == "Shade" or desc.Name == "Bulb") then
				table.insert(shades, {
					Part = desc,
					IsBulb = (desc.Name == "Bulb"),
					OnColor = desc.Color,
					OnMaterial = desc.Material,
				})
			end
		end
	end
	if #lights == 0 and inst:IsA("BasePart") then
		for _, child in inst:GetChildren() do
			if child:IsA("Light") then
				table.insert(lights, child)
			end
		end
	end
	local on = true
	inst:SetAttribute("LampOn", on)
	local label = inst:GetAttribute("LampLabel") or "Лампа"
	local prompt = makePrompt(root, label, "Выключить", 7.0, "TableLamp")
	local grip = if searchRoot then searchRoot:FindFirstChild("LampSwitchGrip", true) else nil
	local shadePart = if searchRoot then searchRoot:FindFirstChild("Shade", true) else nil
	attachTarget(prompt, "TargetPrimary", grip or shadePart or root)
	prompt.Triggered:Connect(function(player)
		if not allowed(player, ownerUserId, root, prompt.MaxActivationDistance) then return end
		on = not on
		inst:SetAttribute("LampOn", on)
		prompt.ActionText = if on then "Выключить" else "Включить"
		playSound(root, "Switch", 0.28, if on then 1.35 else 0.95, false)
		for _, l in lights do
			if l.Parent then l.Enabled = on end
		end
		for _, info in shades do
			if info.Part.Parent then
				if on then
					info.Part.Color = info.OnColor
					info.Part.Material = info.OnMaterial
				elseif info.IsBulb then
					info.Part.Color = Color3.fromRGB(34, 30, 28)
					info.Part.Material = Enum.Material.Glass
				else
					info.Part.Color = info.OnColor:Lerp(Color3.fromRGB(28, 24, 24), 0.72)
					info.Part.Material = Enum.Material.Fabric
				end
			end
		end
	end)
end

local function bindSlideGroup(inst, ownerUserId, objectText, openText, closeText, defaultOffset, maxDist, duration, promptAnim)
	local anchor = promptPart(inst)
	if not anchor then return end
	local offsetAttr = inst:GetAttribute("SlideOffset")
	local slideVec = if typeof(offsetAttr) == "Vector3" then offsetAttr else defaultOffset
	local partsList = {}
	if inst:IsA("Model") then
		for _, desc in inst:GetDescendants() do
			if desc:IsA("BasePart") and not desc:GetAttribute("StaticFrame") then
				table.insert(partsList, { Part = desc, ClosedCF = desc.CFrame })
			end
		end
	elseif inst:IsA("BasePart") then
		table.insert(partsList, { Part = inst, ClosedCF = inst.CFrame })
	end
	local baseCF = anchor.CFrame
	local open = false
	inst:SetAttribute("Open", false)
	local tweenDur = duration or 0.28
	local prompt = makePrompt(anchor, objectText, openText, maxDist or 6.5, promptAnim or "Quick")
	if promptAnim == "ShowerCurtain" then
		local grip = anchor:FindFirstChild("CurtainGrip")
		if not grip then
			grip = Instance.new("Attachment")
			grip.Name = "CurtainGrip"
			grip.Position = Vector3.new(anchor.Size.X * 0.35, 0.4, -0.12)
			grip.Parent = anchor
		end
		attachTarget(prompt, "TargetPrimary", grip)
	else
		attachTarget(prompt, "TargetPrimary", anchor)
	end
	prompt.Triggered:Connect(function(player)
		if not allowed(player, ownerUserId, anchor, prompt.MaxActivationDistance) then return end
		open = not open
		inst:SetAttribute("Open", open)
		prompt.ActionText = if open then closeText else openText
		playSound(anchor, "Slide", 0.2, if open then 1.1 else 0.9, false)
		local worldDelta = baseCF:VectorToWorldSpace(slideVec)
		for _, item in partsList do
			if item.Part.Parent then
				local targetCF = if open then item.ClosedCF + worldDelta else item.ClosedCF
				tweenService:Create(item.Part, TweenInfo.new(tweenDur, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
					CFrame = targetCF,
				}):Play()
			end
		end
	end)
end

local function bindCurtains(inst, ownerUserId)
	local anchor = promptPart(inst)
	if not anchor then return end
	local panels = {}
	if inst:IsA("Model") then
		for _, desc in inst:GetDescendants() do
			if desc:IsA("BasePart") and (desc.Name == "CurtainLeft" or desc.Name == "CurtainRight") then
				local dir = if desc.Name == "CurtainLeft" then -1 else 1
				table.insert(panels, {
					Part = desc,
					ClosedCF = desc.CFrame,
					Dir = dir,
				})
			end
		end
	end
	local open = false
	inst:SetAttribute("Open", false)
	local baseCF = anchor.CFrame
	local spread = inst:GetAttribute("SlideDistance") or 1.6
	local prompt = makePrompt(anchor, "Шторы", "Раздвинуть", 7.5, "Curtains")
	local leftGrip, rightGrip
	for _, item in panels do
		local grip = item.Part:FindFirstChild("CurtainGrip")
		if not grip then
			grip = Instance.new("Attachment")
			grip.Name = "CurtainGrip"
			grip.Position = Vector3.new(-item.Dir * item.Part.Size.X * 0.42, 0.2, -0.14)
			grip.Parent = item.Part
		end
		if item.Dir < 0 then
			leftGrip = grip
		else
			rightGrip = grip
		end
	end
	attachTarget(prompt, "TargetPrimary", leftGrip or anchor)
	attachTarget(prompt, "TargetSecondary", rightGrip)
	prompt.Triggered:Connect(function(player)
		if not allowed(player, ownerUserId, anchor, prompt.MaxActivationDistance) then return end
		open = not open
		inst:SetAttribute("Open", open)
		prompt.ActionText = if open then "Задвинуть" else "Раздвинуть"
		playSound(anchor, "Slide", 0.2, if open then 1.05 else 0.92, false)
		for _, item in panels do
			if item.Part.Parent then
				local shift = baseCF:VectorToWorldSpace(Vector3.new(item.Dir * spread, 0, 0))
				local targetCF = if open then item.ClosedCF + shift else item.ClosedCF
				tweenService:Create(item.Part, TweenInfo.new(0.85, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
					CFrame = targetCF,
				}):Play()
			end
		end
	end)
end

local function bindUnderSink(inst, ownerUserId)
	local anchor = promptPart(inst)
	if not anchor then return end
	local leaves = {}
	if inst:IsA("Model") then
		for _, desc in inst:GetDescendants() do
			if desc:IsA("BasePart") and (desc.Name == "DoorLeft" or desc.Name == "DoorRight") then
				local side = if desc.Name == "DoorLeft" then -1 else 1
				local hingeOffset = Vector3.new(side * (desc.Size.X * 0.5), 0, 0)
				local hingeCF = desc.CFrame * CFrame.new(hingeOffset)
				table.insert(leaves, {
					Part = desc,
					HingeCF = hingeCF,
					Offset = hingeOffset,
					OpenAngle = -side * math.rad(95),
				})
			end
		end
	end
	if #leaves == 0 then
		bindSlideGroup(inst, ownerUserId, "Шкафчик", "Открыть", "Закрыть", Vector3.new(0, 0, -1.1), 6, 0.32, "UnderSink")
		return
	end
	local open = false
	inst:SetAttribute("Open", false)
	local progress = Instance.new("NumberValue")
	progress.Value = 0
	progress.Parent = inst
	progress.Changed:Connect(function(v)
		for _, leaf in leaves do
			if leaf.Part.Parent then
				leaf.Part.CFrame = leaf.HingeCF * CFrame.Angles(0, leaf.OpenAngle * v, 0) * CFrame.new(-leaf.Offset)
			end
		end
	end)
	local prompt = makePrompt(anchor, "Шкафчик", "Открыть", 6, "UnderSink")
	attachTarget(prompt, "TargetPrimary", leaves[1].Part)
	if leaves[2] then attachTarget(prompt, "TargetSecondary", leaves[2].Part) end
	prompt.Triggered:Connect(function(player)
		if not allowed(player, ownerUserId, anchor, prompt.MaxActivationDistance) then return end
		open = not open
		inst:SetAttribute("Open", open)
		prompt.ActionText = if open then "Закрыть" else "Открыть"
		playSound(anchor, "Switch", 0.25, if open then 0.85 else 0.72, false)
		tweenService:Create(progress, TweenInfo.new(0.32, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
			Value = if open then 1 else 0,
		}):Play()
	end)
end

local function bindToiletFlush(inst, ownerUserId)
	local part = promptPart(inst)
	if not part then return end
	local busy = false
	local prompt = makePrompt(part, "Унитаз", "Смыть", 6.5, "Quick")
	local flush = part.Parent and part.Parent:FindFirstChild("FlushHandle")
	attachTarget(prompt, "TargetPrimary", flush or part)
	prompt.Triggered:Connect(function(player)
		if busy or not allowed(player, ownerUserId, part, prompt.MaxActivationDistance) then return end
		busy = true
		playSound(part, "Flush", 0.35, 1.35, false)
		local origColor = part.Color
		local ripple = tweenService:Create(part, TweenInfo.new(0.25, Enum.EasingStyle.Quad), {
			Color = origColor:Lerp(Color3.fromRGB(165, 205, 220), 0.25),
		})
		ripple:Play()
		ripple.Completed:Once(function()
			task.delay(0.6, function()
				if part.Parent then
					tweenService:Create(part, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { Color = origColor }):Play()
				end
				busy = false
			end)
		end)
	end)
end

local function bindExhaustVent(inst, ownerUserId)
	local anchor = promptPart(inst)
	if not anchor then return end
	local blades = {}
	if inst:IsA("Model") then
		for _, desc in inst:GetDescendants() do
			if desc:IsA("BasePart") and desc.Name == "VentBlade" then
				table.insert(blades, { Part = desc, BaseCF = desc.CFrame })
			end
		end
	end
	local on = false
	local humSound = nil
	local alive = true
	local spinAngle = 0
	inst.AncestryChanged:Connect(function()
		if not inst:IsDescendantOf(game) then
			alive = false
			if humSound then pcall(function() humSound:Destroy() end) end
		end
	end)
	inst:SetAttribute("VentOn", false)
	local prompt = makePrompt(anchor, "Вытяжка", "Включить", 7, "Quick")
	attachTarget(prompt, "TargetPrimary", anchor)
	prompt.Triggered:Connect(function(player)
		if not allowed(player, ownerUserId, anchor, prompt.MaxActivationDistance) then return end
		on = not on
		inst:SetAttribute("VentOn", on)
		prompt.ActionText = if on then "Выключить" else "Включить"
		playSound(anchor, "Switch", 0.25, if on then 1.15 else 0.85, false)
		if on then
			humSound = playSound(anchor, "Hum", 0.08, 0.55, true)
			task.spawn(function()
				while on and alive and anchor.Parent do
					spinAngle += math.rad(18)
					for _, b in blades do
						if b.Part.Parent then
							b.Part.CFrame = b.BaseCF * CFrame.Angles(0, 0, spinAngle)
						end
					end
					task.wait(0.05)
				end
			end)
		elseif humSound then
			pcall(function() humSound:Stop(); humSound:Destroy() end)
			humSound = nil
		end
	end)
end

local function findSiblingStream(faucet)
	local parent = faucet.Parent
	if not parent then return nil end
	local roomKey = faucet:GetAttribute("RoomKey")
	for _, sibling in parent:GetChildren() do
		if sibling:IsA("BasePart") and sibling.Name == "WaterStream" then
			if not roomKey or sibling:GetAttribute("RoomKey") == roomKey then
				return sibling
			end
		end
	end
	return nil
end

local function findSiblingBasinWater(faucet)
	local parent = faucet.Parent
	if not parent then return nil end
	local roomKey = faucet:GetAttribute("RoomKey")
	for _, sibling in parent:GetChildren() do
		if sibling:IsA("BasePart") and sibling.Name == "BasinWater" then
			if not roomKey or sibling:GetAttribute("RoomKey") == roomKey then
				return sibling
			end
		end
	end
	return nil
end

local function bindSinkFaucet(inst, ownerUserId)
	local faucet = promptPart(inst)
	if not faucet then return end
	if faucet:GetAttribute("FloodAnomaly") == nil then
		faucet:SetAttribute("FloodAnomaly", false)
	end
	if faucet:GetAttribute("FloodTriggered") == nil then
		faucet:SetAttribute("FloodTriggered", false)
	end
	if faucet:GetAttribute("FloodActive") == nil then
		faucet:SetAttribute("FloodActive", false)
	end
	local stream = findSiblingStream(faucet)
	local basinWater = findSiblingBasinWater(faucet)
	local baseBasinCF = basinWater and basinWater.CFrame
	local baseBasinSize = basinWater and basinWater.Size
	local basinTween = nil
	if basinWater then
		basinWater.Transparency = 1
	end
	local waterSound = nil
	local running = false
	inst.AncestryChanged:Connect(function()
		if not inst:IsDescendantOf(game) then
			if basinTween then
				pcall(function() basinTween:Cancel() end)
				basinTween = nil
			end
			if waterSound then
				pcall(function() waterSound:Destroy() end)
				waterSound = nil
			end
		end
	end)
	local prompt = makePrompt(faucet, "Кран", "Открыть воду", 6.5, "SinkFaucet")
	attachTarget(prompt, "TargetPrimary", faucet)
	prompt.Triggered:Connect(function(player)
		if not allowed(player, ownerUserId, faucet, prompt.MaxActivationDistance) then return end
		if faucet:GetAttribute("FloodAnomaly") == true then
			faucet:SetAttribute("FloodTriggered", true)
			faucet:SetAttribute("FloodActive", true)
			running = true
			prompt.ActionText = "Перекрыть"
			-- Keep normal clear water stream and basin water hidden so SinkFlood takes over with crimson blood.
			if stream and stream.Parent then
				stream.Transparency = 1
			end
			if basinTween then
				pcall(function() basinTween:Cancel() end)
				basinTween = nil
			end
			if basinWater and basinWater.Parent then
				basinWater.Transparency = 1
			end
			if not waterSound then
				waterSound = playSound(faucet, "Water", 0.5, 0.85, true)
			end
			return
		end
		running = not running
		faucet:SetAttribute("Running", running)
		prompt.ActionText = if running then "Закрыть воду" else "Открыть воду"
		if stream and stream.Parent then
			stream.Transparency = if running then 0.35 else 1
		end
		if basinWater and basinWater.Parent and baseBasinCF and baseBasinSize then
			if basinTween then
				pcall(function() basinTween:Cancel() end)
				basinTween = nil
			end
			if running then
				basinTween = tweenService:Create(basinWater, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Transparency = 0.38,
					Size = Vector3.new(2.65, 0.18, 1.32),
					CFrame = baseBasinCF * CFrame.new(0, 0.07, 0),
				})
			else
				basinTween = tweenService:Create(basinWater, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Transparency = 1,
					Size = baseBasinSize,
					CFrame = baseBasinCF,
				})
			end
			basinTween:Play()
		end
		if running then
			waterSound = playSound(faucet, "Water", 0.22, 1.25, true)
		elseif waterSound then
			pcall(function() waterSound:Stop(); waterSound:Destroy() end)
			waterSound = nil
		end
	end)
end

local function bindVendingButton(inst, ownerUserId)
	local panel = promptPart(inst)
	if not panel then return end
	local cooldown = false
	local prompt = makePrompt(panel, "Автомат", "Нажать кнопку", 6.5, "VendingButton")
	attachTarget(prompt, "TargetPrimary", panel)
	prompt.Triggered:Connect(function(player)
		if cooldown or not allowed(player, ownerUserId, panel, prompt.MaxActivationDistance) then return end
		cooldown = true
		playSound(panel, "Switch", 0.32, 1.15, false)
		task.delay(0.25, function()
			if panel.Parent then
				playSound(panel, "Slide", 0.28, 0.72, false)
			end
		end)
		task.delay(0.9, function()
			cooldown = false
		end)
	end)
end

function InteractiveProps.Bind(model: Model, ownerUserId: number?)
	if not model or not model.Parent and not model:IsA("Model") then return end
	local uid = resolveOwnerUserId(ownerUserId)
	for _, desc in model:GetDescendants() do
		local kind = desc:GetAttribute("InteractiveKind")
		if typeof(kind) ~= "string" then continue end
		if desc:GetAttribute("InteractiveBound") then continue end
		desc:SetAttribute("InteractiveBound", true)
		if kind == "ReceptionBell" then
			bindReceptionBell(desc, uid)
		elseif kind == "LightSwitch" then
			bindLightSwitch(model, desc, uid)
		elseif kind == "TableLamp" then
			bindTableLamp(desc, uid)
		elseif kind == "Drawer" then
			bindSlideGroup(desc, uid, "Ящик", "Открыть", "Закрыть", Vector3.new(0, 0, -1.15), 6, 0.30, "Drawer")
		elseif kind == "Curtains" then
			bindCurtains(desc, uid)
		elseif kind == "UnderSink" then
			bindUnderSink(desc, uid)
		elseif kind == "ShowerCurtain" then
			bindSlideGroup(desc, uid, "Шторка", "Сдвинуть", "Закрыть", Vector3.new(2.2, 0, 0), 6.5, 0.85, "ShowerCurtain")
		elseif kind == "ToiletFlush" then
			bindToiletFlush(desc, uid)
		elseif kind == "ExhaustVent" then
			bindExhaustVent(desc, uid)
		elseif kind == "SinkFaucet" then
			bindSinkFaucet(desc, uid)
		elseif kind == "VendingButton" then
			bindVendingButton(desc, uid)
		end
	end
end

return InteractiveProps
