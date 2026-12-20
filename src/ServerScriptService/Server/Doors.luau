local tweenService = game:GetService("TweenService")
local parts = require(script.Parent.Parts)
local V, CF = Vector3.new, CFrame.new
local Doors = {}

local function entryWithPrompt(parent, frame, id, label, distance, lineOfSight)
	local entry = Instance.new("Model")
	entry.Name = id
	entry.Parent = parent
	local pivot = parts.Marker(entry, "Threshold", frame)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = label
	prompt.ActionText = "Открыть"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.RequiresLineOfSight = lineOfSight
	prompt.MaxActivationDistance = distance
	prompt.ClickablePrompt = true
	prompt.Parent = pivot
	return entry, pivot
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

local function leaf(entry, name, frame, size, hingeSide, openAngle, color)
	local model = Instance.new("Model")
	model.Name = name
	model:SetAttribute("HingeSide",hingeSide)
	model:SetAttribute("OpenAngle",openAngle)
	model.Parent = entry
	local panel = parts.Block(model,"Panel",size,frame,color,Enum.Material.WoodPlanks)
	local handle = parts.Block(model,"Handle",V(0.35,0.2,0.58),
		frame*CF(-hingeSide*(size.X/2-0.42),-0.6,0),"E4AF60",Enum.Material.Metal)
	handle.CanCollide = false
	for _, g in { { "GripFront", -0.26 }, { "GripBack", 0.26 } } do
		local att = Instance.new("Attachment")
		att.Name = g[1]
		att.Position = V(0, 0, g[2])
		att.Parent = handle
	end
	model.PrimaryPart = panel
	return panel, handle
end

function Doors.Build(parent, frame, id, label)
	-- fOut has local +Z pointing into the room and local -Z pointing into the corridor.
	-- HingeSide = -1 with OpenAngle = -95 swings the panel inward (+Z_local).
	local closed = frame*CF(0,3.9,0)
	local entry, pivot = entryWithPrompt(parent,closed,id,label,8,false)
	pivot.ProximityPrompt:SetAttribute("PromptAnim","Door")
	local panel, handle = leaf(entry,"Leaf",closed*CF(0,0.01,0),V(4.4,7.78,0.28),-1,-95,"754D46")
	attachTarget(pivot.ProximityPrompt,"TargetPrimary",handle)
	local nav = Instance.new("PathfindingModifier")
	nav.PassThrough = true
	nav.Parent = panel
	-- Bridge the narrow doorway even when the voxel navmesh closes the gap.
	local outside, inside = Instance.new("Attachment"), Instance.new("Attachment")
	outside.Position, inside.Position = V(0,-3.6,-4), V(0,-3.6,4)
	outside.Parent, inside.Parent = pivot, pivot
	local link = Instance.new("PathfindingLink")
	link.Attachment0, link.Attachment1 = outside, inside
	link.IsBidirectional = true
	link.Parent = pivot
	return entry
end

function Doors.BuildWardrobe(parent, frame, id)
	-- The cabinet opens out towards the player. A single prompt swings both leaves.
	local entry = entryWithPrompt(parent,frame*CF(0,0,-0.45),id,"Шкаф",5,true)
	local prompt = entry.Threshold.ProximityPrompt
	prompt:SetAttribute("PromptAnim","Wardrobe")
	local handles = {}
	for _, side in {-1,1} do
		local _, h = leaf(entry,if side == -1 then "Left" else "Right",frame*CF(side*1.275,0,0),
			V(2.55,7.13,0.22),side,-side*95,"794735")
		handles[side] = h
	end
	attachTarget(prompt,"TargetPrimary",handles[-1])
	attachTarget(prompt,"TargetSecondary",handles[1])
end

local function bindEntry(entry, owner, isPassage)
	local pivot = entry.Threshold
	local prompt = pivot.ProximityPrompt
	local leaves = {}
	for _, model in entry:GetChildren() do
		if not model:IsA("Model") then continue end
		local panel = model.PrimaryPart
		local handle = model:FindFirstChild("Handle")
		local hingeSide = model:GetAttribute("HingeSide")
		local offset = hingeSide*panel.Size.X/2
		table.insert(leaves,{
			Model = model,
			Panel = panel,
			Handle = handle,
			HandleLocalOffset = if handle then panel.CFrame:ToObjectSpace(handle.CFrame) else nil,
			HingeSide = hingeSide,
			Offset = offset,
			Hinge = panel.CFrame*CF(offset,0,0),
			OpenAngle = model:GetAttribute("OpenAngle"),
		})
	end

	local progress = Instance.new("NumberValue")
	progress.Parent = entry
	local handleTurn = Instance.new("NumberValue")
	handleTurn.Parent = entry

	local function applyPose()
		local value = progress.Value
		local turn = handleTurn.Value
		for _, leaf in leaves do
			local rotation = CFrame.Angles(0,math.rad(leaf.OpenAngle*value),0)
			leaf.Model:PivotTo(leaf.Hinge*rotation*CF(-leaf.Offset,0,0))
			if isPassage and leaf.Handle and leaf.HandleLocalOffset and leaf.Handle.Parent then
				local turnRot = CFrame.Angles(0,0,math.rad(-25*turn*leaf.HingeSide))
				leaf.Handle.CFrame = leaf.Panel.CFrame * leaf.HandleLocalOffset * turnRot
			end
		end
	end
	progress.Changed:Connect(applyPose)
	handleTurn.Changed:Connect(applyPose)
	local motion, handleMotion
	local function swing(open)
		if motion then motion:Cancel() end
		if handleMotion then handleMotion:Cancel() end
		entry:SetAttribute("Open",open)
		if open then entry:SetAttribute("Revealed",true) end
		prompt.ActionText = if open then "Закрыть" else "Открыть"
		prompt.Enabled = false
		for _, leaf in leaves do leaf.Panel.CanCollide = false end
		local duration = if isPassage then 0.45 else 0.55
		if isPassage then
			-- Twist the lever handle downward ~25 deg, hold through initial push, then spring back.
			handleMotion = tweenService:Create(handleTurn,TweenInfo.new(0.13,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Value = 1})
			handleMotion:Play()
			task.delay(0.28,function()
				if entry.Parent then
					handleMotion = tweenService:Create(handleTurn,TweenInfo.new(0.16,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Value = 0})
					handleMotion:Play()
				end
			end)
		end
		motion = tweenService:Create(progress,TweenInfo.new(duration,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),
			{Value = if open then 1 else 0})
		motion.Completed:Once(function(state)
			if state ~= Enum.PlaybackState.Completed or not entry.Parent then return end
			for _, leaf in leaves do leaf.Panel.CanCollide = true end
			prompt.Enabled = true
		end)
		motion:Play()
	end
	prompt.Triggered:Connect(function(player)
		if owner and player ~= owner then return end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if prompt.Enabled and root and (root.Position-pivot.Position).Magnitude <= prompt.MaxActivationDistance then
			swing(not entry:GetAttribute("Open"))
		end
	end)
	if isPassage then
		local force = Instance.new("BindableEvent")
		force.Name = "ForceOpen"
		force.Event:Connect(function()
			if not entry:GetAttribute("Open") then swing(true) end
		end)
		force.Parent = entry
	end
end

function Doors.Bind(model, owner)
	for _, entry in model.Doors:GetChildren() do bindEntry(entry,owner,true) end
	for _, entry in model.Wardrobes:GetChildren() do bindEntry(entry,owner,false) end
end

function Doors.RevealLights(entry, model)
	if entry:GetAttribute("Revealed") then return end
	local lights = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Light") and descendant.Enabled then
			descendant.Enabled = false
			table.insert(lights,descendant)
		end
	end
	if #lights == 0 then return end
	entry:GetAttributeChangedSignal("Revealed"):Once(function()
		for _, light in lights do
			if light.Parent then light.Enabled = true end
		end
	end)
end

function Doors.OpenNearby(model, position)
	for _, entry in model.Doors:GetChildren() do
		if not entry:GetAttribute("Open") and (entry.Threshold.Position-position).Magnitude < 6 then
			entry.ForceOpen:Fire()
		end
	end
end

return Doors
