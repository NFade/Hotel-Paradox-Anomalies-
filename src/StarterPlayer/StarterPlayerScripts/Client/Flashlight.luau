local input = game:GetService("UserInputService")
local run = game:GetService("RunService")
local player = game:GetService("Players").LocalPlayer

return function(hud)
	local button = Instance.new("TextButton")
	button.Name = "Flashlight"
	button.AnchorPoint = Vector2.new(0,0.5)
	button.Position = UDim2.new(0,16,0.43,0)
	button.Size = UDim2.fromOffset(98,46)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 14
	button.Visible = false
	button.Parent = hud.Gui
	Instance.new("UICorner",button).CornerRadius = UDim.new(0,14)

	-- A local attachment has no physical part for the scan rays to hit.
	local source = Instance.new("Attachment")
	source.Name = "HotelFlashlight"
	source.Parent = workspace.Terrain
	local beam = Instance.new("SpotLight")
	beam.Enabled = false
	beam.Face = Enum.NormalId.Front
	beam.Angle = 58
	beam.Range = 39
	beam.Brightness = 2.2
	beam.Color = Color3.fromRGB(255,244,218)
	beam.Shadows = true
	beam.Parent = source

	local enabled, inside = true, false
	local function setEnabled(on)
		enabled = on
		hud.FlashlightOn = on
		button.Text = if on then "Свет вкл." else "Свет выкл."
		button.BackgroundColor3 = Color3.fromHex(if on then "E0C396" else "283040")
		button.TextColor3 = Color3.fromHex(if on then "171B22" else "EEE7DF")
	end
	local function toggle()
		if hud.State.Location and not hud.Panel.Visible then setEnabled(not enabled) end
	end
	button.Activated:Connect(toggle)
	input.InputBegan:Connect(function(event,processed)
		if not processed and event.KeyCode == Enum.KeyCode.F then toggle() end
	end)

	run.RenderStepped:Connect(function()
		local inRoom = hud.State.Location ~= nil
		if inRoom and not inside then setEnabled(true) end
		inside = inRoom
		local pending = hud.State.Retry and hud.State.Retry > workspace:GetServerTimeNow()
		button.Visible = inRoom and input.TouchEnabled and not hud.Panel.Visible and not pending
		local head = player.Character and player.Character:FindFirstChild("Head")
		local camera = workspace.CurrentCamera
		beam.Enabled = enabled and inRoom and head ~= nil and camera ~= nil
		if beam.Enabled then
			local muzzle = hud.ViewmodelMuzzle
			local origin = if typeof(muzzle) == "Vector3" then muzzle else head.Position
			local aim = camera.CFrame.Position + camera.CFrame.LookVector*36
			if (aim - origin).Magnitude > 0.1 then
				source.WorldCFrame = CFrame.lookAt(origin, aim)
			end
		end
	end)
end
