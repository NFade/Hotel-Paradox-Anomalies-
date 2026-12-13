local Parts = {}
local V = Vector3.new

function Parts.Block(parent, name, size, cf, hex, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = Color3.fromHex(hex)
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

function Parts.Marker(parent, name, cf)
	local p = Parts.Block(parent, name, V(0.2,0.2,0.2), cf, "FFFFFF")
	p.CanCollide, p.CanTouch, p.CanQuery, p.Transparency = false, false, false, 1
	return p
end

function Parts.Label(p, text, hex)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sign"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 48
	gui.LightInfluence = 0
	gui.Parent = p
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Size = UDim2.fromScale(0.94, 0.88)
	title.Position = UDim2.fromScale(0.03, 0.06)
	title.Font = Enum.Font.GothamBold
	title.TextScaled = true
	title.TextWrapped = true
	title.TextColor3 = Color3.fromHex(hex)
	title.Text = text
	title.Parent = gui
	return title
end

function Parts.Light(part, range, brightness)
	local light = Instance.new("PointLight")
	light.Color = part.Color
	light.Range = range
	light.Brightness = brightness
	light.Shadows = false
	light.Parent = part
	return light
end

return Parts
