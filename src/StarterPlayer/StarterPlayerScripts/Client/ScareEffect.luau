local tween = game:GetService("TweenService")

return function(gui, remotes, hud)
	local veil = Instance.new("Frame")
	veil.Size = UDim2.fromScale(1,1)
	veil.BackgroundColor3 = Color3.fromHex("380017")
	veil.BackgroundTransparency = 0.48
	veil.Visible = false
	veil.Active = false
	veil.Parent = gui
	local face = Instance.new("Frame")
	face.AnchorPoint = Vector2.new(0.5,0.5)
	face.Position = UDim2.fromScale(0.5,0.5)
	face.BackgroundColor3 = Color3.fromHex("100E1B")
	face.Parent = veil
	Instance.new("UIAspectRatioConstraint",face).AspectRatio = 0.8
	Instance.new("UICorner",face).CornerRadius = UDim.new(0.45,0)
	local function detail(x, y, width, height, rotation, hex)
		local stripe = Instance.new("Frame")
		stripe.AnchorPoint = Vector2.new(0.5,0.5)
		stripe.Size = UDim2.fromScale(width,height)
		stripe.Position = UDim2.fromScale(x,y)
		stripe.BackgroundColor3 = Color3.fromHex(hex)
		stripe.BorderSizePixel = 0
		stripe.Rotation = rotation
		stripe.Parent = face
	end
	for _, side in {-1,1} do
		detail(0.5+0.21*side,0.41,0.24,0.11,-side*18,"FF2148")
		detail(0.5+0.21*side,0.41,0.045,0.095,0,"FFF1D8")
	end
	for i=-3,3 do detail(0.5+i*0.063,0.69-i*i*0.009,0.048,0.11,4*i,"FFE5C8") end
	local sting = Instance.new("Sound")
	sting.SoundId = "rbxasset://sounds/impact_explosion_03.mp3"
	sting.PlaybackSpeed, sting.Volume, sting.Parent = 0.75,0.65,gui
	remotes.Scare.OnClientEvent:Connect(function(serial)
		if hud.State.Serial ~= serial then return end
		if hud.OnScare then hud.OnScare() end
		hud.Panel.Visible = false
		face.Size = UDim2.fromScale(0.2,0.2)
		veil.Visible = true
		sting:Play()
		tween:Create(face,TweenInfo.new(0.18,Enum.EasingStyle.Quart),{Size=UDim2.fromScale(1,1)}):Play()
		task.delay(0.4,function()
			veil.Visible = false
			sting:Stop()
		end)
	end)
end
