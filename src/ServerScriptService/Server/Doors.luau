local tweenService = game:GetService("TweenService")
local parts = require(script.Parent.Parts)
local V, CF = Vector3.new, CFrame.new
local Doors = {}

function Doors.Build(parent, frame, id, label)
	local entry = Instance.new("Model")
	entry.Name = id
	entry.Parent = parent
	local panel = parts.Block(entry, "Panel", V(4.4,7.8,0.28), frame*CF(0,3.9,0), "754D46", Enum.Material.WoodPlanks)
	local nav = Instance.new("PathfindingModifier")
	nav.PassThrough = true
	nav.Parent = panel
	parts.Block(entry, "Handle", V(0.55,0.17,0.65), panel.CFrame*CF(1.65,-0.6,0), "E4AF60", Enum.Material.Metal).CanCollide = false
	local pivot = parts.Marker(entry, "Threshold", panel.CFrame)
	-- Bridge the narrow doorway even when the voxel navmesh closes the gap.
	local outside, inside = Instance.new("Attachment"), Instance.new("Attachment")
	outside.Position, inside.Position = V(0,-3.6,-4), V(0,-3.6,4)
	outside.Parent, inside.Parent = pivot, pivot
	local link = Instance.new("PathfindingLink")
	link.Attachment0, link.Attachment1 = outside, inside
	link.IsBidirectional = true
	link.Parent = pivot
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = label
	prompt.ActionText = "Открыть"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 8
	prompt.ClickablePrompt = true
	prompt.Parent = pivot
end

function Doors.Bind(model, owner)
	for _, entry in model.Doors:GetChildren() do
		local pivot = entry.Threshold
		local prompt = pivot.ProximityPrompt
		local hinge = pivot.CFrame*CF(-2.2,0,0)
		local yaw = Instance.new("NumberValue")
		yaw.Parent = entry
		-- Interpolate the angle, keeping the hinge stationary for the whole arc.
		yaw.Changed:Connect(function(value)
			entry.Panel.CFrame = hinge*CFrame.Angles(0,-math.rad(value),0)*CF(2.2,0,0)
			entry.Handle.CFrame = entry.Panel.CFrame*CF(1.65,-0.6,0)
		end)
		local motion
		local function swing(open)
			if motion then motion:Cancel() end
			entry:SetAttribute("Open", open)
			prompt.ActionText = if open then "Закрыть" else "Открыть"
			prompt.Enabled = false
			entry.Panel.CanCollide = false
			motion = tweenService:Create(yaw, TweenInfo.new(0.4,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),
				{Value = if open then 95 else 0})
			motion.Completed:Once(function(state)
				if state ~= Enum.PlaybackState.Completed or not entry.Parent then return end
				entry.Panel.CanCollide = true
				prompt.Enabled = true
			end)
			motion:Play()
		end
		prompt.Triggered:Connect(function(player)
			if owner and player ~= owner then return end
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if prompt.Enabled and root and (root.Position-pivot.Position).Magnitude <= 8 then
				swing(not entry:GetAttribute("Open"))
			end
		end)
		local force = Instance.new("BindableEvent")
		force.Name = "ForceOpen"
		force.Event:Connect(function() swing(true) end)
		force.Parent = entry
	end
end

function Doors.OpenNearby(model, position)
	for _, entry in model.Doors:GetChildren() do
		if not entry:GetAttribute("Open") and (entry.Threshold.Position-position).Magnitude < 6 then
			entry.ForceOpen:Fire()
		end
	end
end

return Doors
