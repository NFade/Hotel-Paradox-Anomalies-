local parts = require(script.Parent.Parts)
local doors = require(script.Parent.Doors)
local archDetail = require(script.Parent.ArchDetail)
local V, CF, angle = Vector3.new, CFrame.new, CFrame.Angles
local wood, metal, neon, fabric, glass, tile =
	Enum.Material.Wood, Enum.Material.Metal, Enum.Material.Neon,
	Enum.Material.Fabric, Enum.Material.Glass, Enum.Material.CeramicTiles
local walnut, brass, cream = "492830", "DEAD64", "FFE7BA"

local Interior = {
	Width = { Bedroom = 20, Bathroom = 12 },
	BedroomVariants = { "WritersRoom", "StandardTwin", "CheckOutRoom", "KingSuite", "VIPLounge" },
	BathroomVariants = { "ClassicTub", "GlassShower", "VintageTile" },
	Specs = {
		WritersRoom = { Width = 16, Depth = 18, Label = "Writer's Room", Large = false },
		StandardTwin = { Width = 20, Depth = 22, Label = "Standard Twin", Large = false },
		CheckOutRoom = { Width = 20, Depth = 22, Label = "Check-Out Room", Large = false },
		KingSuite = { Width = 28, Depth = 30, Label = "King Suite", Large = true },
		VIPLounge = { Width = 30, Depth = 34, Label = "VIP Lounge", Large = true },
		ClassicTub = { Width = 11, Depth = 13, Label = "Bathroom", Large = false },
		GlassShower = { Width = 14, Depth = 14, Label = "Shower Room", Large = false },
		VintageTile = { Width = 12, Depth = 13, Label = "Vintage Bath", Large = false },
	},
}

function Interior.GetSpec(kind, variant)
	if variant and Interior.Specs[variant] then
		return Interior.Specs[variant]
	end
	if kind == "Bedroom" then
		return Interior.Specs.StandardTwin
	end
	if kind == "Bathroom" then
		return Interior.Specs.ClassicTub
	end
	return nil
end

local function furniture(model, frame, segmentTag)
	return function(name, size, offset, color, material)
		local p = parts.Block(model, name, size, frame * offset, color, material)
		if segmentTag then p:SetAttribute("SegmentTag", segmentTag) end
		return p
	end
end

local function tagInteractive(inst, kind, roomKey, segmentTag)
	inst:SetAttribute("InteractiveKind", kind)
	if roomKey ~= nil then inst:SetAttribute("RoomKey", roomKey) end
	if segmentTag then inst:SetAttribute("SegmentTag", segmentTag) end
	return inst
end

local function addLampLights(bulb, lightColor, pointRange, pointBrightness, spotRange, spotBrightness, spotAngle)
	local point = Instance.new("PointLight")
	point.Color = lightColor
	point.Range = pointRange
	point.Brightness = pointBrightness
	point.Shadows = true
	point.Parent = bulb

	local spot = Instance.new("SpotLight")
	spot.Color = lightColor
	spot.Face = Enum.NormalId.Bottom
	spot.Angle = spotAngle
	spot.Range = spotRange
	spot.Brightness = spotBrightness
	spot.Shadows = true
	spot.Parent = bulb
	return point, spot
end

local function tableLamp(model, frame, x, y, z, roomKey, segmentTag, shadeHex, interactive)
	local container = model
	if interactive then
		container = Instance.new("Model")
		container.Name = "TableLamp"
		container.Parent = model
		tagInteractive(container, "TableLamp", roomKey, segmentTag)
		container:SetAttribute("LampLabel", "Лампа")
	end
	local hex = shadeHex or "D3B68E"
	local shadeColor = Color3.fromHex(hex)
	local lightColor = shadeColor:Lerp(Color3.fromHex("FFD79A"), 0.55)
	local make = furniture(container, frame, segmentTag)
	local base = make("LampBase", V(0.75, 0.14, 0.75), CF(x, y + 0.07, z), brass, metal)
	local stem = make("Stem", V(0.16, 1.35, 0.16), CF(x, y + 0.75, z), brass, metal)
	stem.CastShadow = false
	local shade = make("Shade", V(1.25, 1.65, 1.65), CF(x, y + 1.58, z) * angle(0, 0, math.pi / 2), hex, fabric)
	shade.Shape = Enum.PartType.Cylinder
	shade.CastShadow = false
	shade.Transparency = 0
	if roomKey then shade:SetAttribute("RoomKey", roomKey) end
	-- Cylinder is rotated +pi/2 around Z, so local -X points downward beneath the shade lip.
	local switchGrip = Instance.new("Attachment")
	switchGrip.Name = "LampSwitchGrip"
	switchGrip.Position = V(-0.75, 0, 0)
	switchGrip.Parent = shade
	local bulb = make("Bulb", V(0.34, 0.34, 0.34), CF(x, y + 1.44, z), "FFE6B8", neon)
	bulb.Shape = Enum.PartType.Ball
	bulb.CastShadow = false
	bulb.CanCollide = false
	if roomKey then bulb:SetAttribute("RoomKey", roomKey) end
	addLampLights(bulb, lightColor, 18, 1.55, 12, 1.15, 120)
	if interactive then
		container.PrimaryPart = base
	end
	return shade
end

local function floorLamp(model, frame, x, z, roomKey, segmentTag, shadeHex)
	local container = Instance.new("Model")
	container.Name = "FloorLamp"
	container.Parent = model
	tagInteractive(container, "TableLamp", roomKey, segmentTag)
	container:SetAttribute("LampLabel", "Торшер")

	local hex = shadeHex or "E2C493"
	local shadeColor = Color3.fromHex(hex)
	local lightColor = shadeColor:Lerp(Color3.fromHex("FFD79A"), 0.6)
	local make = furniture(container, frame, segmentTag)

	local base = make("LampBase", V(1.45, 0.2, 1.45), CF(x, 0.1, z), brass, metal)
	local baseCap = make("LampCollar", V(0.24, 0.7, 0.7), CF(x, 0.22, z) * angle(0, 0, math.pi / 2), brass, metal)
	baseCap.Shape = Enum.PartType.Cylinder
	local pole = make("FloorLampPole", V(0.2, 5.6, 0.2), CF(x, 3.0, z), brass, metal)
	pole.CastShadow = false
	local neck = make("LampFinial", V(0.32, 0.32, 0.32), CF(x, 5.82, z), brass, metal)
	neck.Shape = Enum.PartType.Ball
	neck.CastShadow = false

	local shade = make("Shade", V(1.65, 2.25, 2.25), CF(x, 6.35, z) * angle(0, 0, math.pi / 2), hex, fabric)
	shade.Shape = Enum.PartType.Cylinder
	shade.CastShadow = false
	shade.Transparency = 0
	if roomKey then shade:SetAttribute("RoomKey", roomKey) end
	local switchGrip = Instance.new("Attachment")
	switchGrip.Name = "LampSwitchGrip"
	switchGrip.Position = V(-0.92, 0, 0)
	switchGrip.Parent = shade

	local bulb = make("Bulb", V(0.48, 0.48, 0.48), CF(x, 6.22, z), "FFE6B8", neon)
	bulb.Shape = Enum.PartType.Ball
	bulb.CastShadow = false
	bulb.CanCollide = false
	if roomKey then bulb:SetAttribute("RoomKey", roomKey) end

	addLampLights(bulb, lightColor, 24, 2.1, 18, 1.6, 115)
	container.PrimaryPart = base
	return shade
end

local function lightSwitch(model, frame, offset, roomKey, segmentTag)
	local m = Instance.new("Model")
	m.Name = "LightSwitch"
	m.Parent = model
	tagInteractive(m, "LightSwitch", roomKey, segmentTag)
	local make = furniture(m, frame, segmentTag)
	local plate = make("SwitchPlate", V(0.58, 0.88, 0.1), offset, "E6DFD2", Enum.Material.SmoothPlastic)
	if roomKey then plate:SetAttribute("RoomKey", roomKey) end
	local toggle = make("SwitchToggle", V(0.2, 0.34, 0.12), offset * CF(0, 0, 0.08), "B4AA98", metal)
	toggle.CanCollide = false
	m.PrimaryPart = plate
	return m
end

local function nightstandWithDrawer(model, frame, x, z, roomKey, segmentTag, shadeHex)
	local make = furniture(model, frame, segmentTag)
	-- Outer carcass leaves an open recessed cavity for the sliding drawer & Golden Key.
	make("NightstandLeft", V(0.24, 2.5, 2.6), CF(x - 1.18, 1.25, z), walnut, wood)
	make("NightstandRight", V(0.24, 2.5, 2.6), CF(x + 1.18, 1.25, z), walnut, wood)
	make("NightstandBack", V(2.6, 2.5, 0.24), CF(x, 1.25, z + 1.18), walnut, wood)
	make("NightstandTop", V(2.6, 0.26, 2.6), CF(x, 2.37, z), walnut, wood)
	make("NightstandBottom", V(2.6, 1.0, 2.6), CF(x, 0.5, z), walnut, wood)

	local drawerModel = Instance.new("Model")
	drawerModel.Name = "DrawerUnit"
	drawerModel:SetAttribute("SlideOffset", V(0, 0, -1.15))
	drawerModel.Parent = model
	tagInteractive(drawerModel, "Drawer", roomKey, segmentTag)
	local dm = furniture(drawerModel, frame, segmentTag)
	local front = dm("DrawerFront", V(2.08, 0.92, 0.18), CF(x, 1.72, z - 1.16), "623942", wood)
	local handle = dm("DrawerHandle", V(0.75, 0.14, 0.18), CF(x, 1.72, z - 1.32), brass, metal)
	handle.CanCollide = false
	dm("DrawerTray", V(1.98, 0.14, 2.0), CF(x, 1.28, z - 0.1), "7B5849", wood)
	dm("DrawerSideL", V(0.14, 0.62, 2.0), CF(x - 0.92, 1.56, z - 0.1), "7B5849", wood)
	dm("DrawerSideR", V(0.14, 0.62, 2.0), CF(x + 0.92, 1.56, z - 0.1), "7B5849", wood)
	drawerModel.PrimaryPart = front

	tableLamp(model, frame, x, 2.5, z + 0.15, roomKey, segmentTag, shadeHex, true)
	return CF(x, 1.48, z - 0.15)
end

local function wardrobeUnit(model, frame, x, z, width, id, segmentTag)
	local make = furniture(model, frame, segmentTag)
	local hw = width * 0.5
	for _, sx in { -hw + 0.12, hw - 0.12 } do
		make("WardrobeSide", V(0.24, 7.6, 3.2), CF(x + sx, 3.8, z), walnut, wood)
	end
	for _, y in { 0.12, 7.48 } do
		make("WardrobeShelf", V(width, 0.24, 3.2), CF(x, y, z), walnut, wood)
	end
	make("WardrobeBack", V(width, 7.6, 0.22), CF(x, 3.8, z + 1.49), walnut, wood)
	doors.BuildWardrobe(model.Wardrobes, frame * CF(x, 3.805, z - 1.55), id)
end

local function deskUnit(make, x, z, depth, length, hasTypewriter)
	make("Desk", V(depth, 0.34, length), CF(x, 2.65, z), walnut, wood)
	for _, dz in { -length * 0.5 + 0.38, length * 0.5 - 0.38 } do
		make("Leg", V(depth - 0.3, 2.5, 0.3), CF(x, 1.25, z + dz), walnut, wood)
	end
	if hasTypewriter then
		make("Typewriter", V(1.3, 0.48, 1.45), CF(x - 0.2, 3.06, z), "2C2C32", metal)
		make("PaperSheet", V(0.75, 0.5, 0.08), CF(x + 0.1, 3.35, z) * angle(0, math.pi / 2, 0.18), "F2EAD8", Enum.Material.SmoothPlastic)
		make("BookStack", V(1.0, 0.55, 0.8), CF(x + 0.25, 3.09, z + 1.8), "5F2F37", fabric)
	end
end

local function bedUnit(make, x, z, width, length, accentColor, withHeadboard)
	if withHeadboard ~= false then
		make("Headboard", V(width + 0.2, 4.6, 0.55), CF(x, 2.3, z + length * 0.5 + 0.28), walnut, wood)
	end
	make("Bed", V(width, 1.15, length), CF(x, 0.575, z), walnut, wood)
	make("Linen", V(width - 0.2, 0.78, length - 0.12), CF(x, 1.54, z), cream, fabric)
	make("Duvet", V(width - 0.1, 0.3, length * 0.66), CF(x, 2.0, z - length * 0.16), accentColor, fabric)
	local pCount = if width >= 6 then 2 else 1
	if pCount == 2 then
		for _, ox in { -width * 0.24, width * 0.24 } do
			make("Pillow", V(math.min(2.6, width * 0.38), 0.52, 1.65), CF(x + ox, 2.2, z + length * 0.35), "FFF8E9", fabric)
		end
	else
		make("Pillow", V(math.min(2.8, width * 0.68), 0.52, 1.65), CF(x, 2.2, z + length * 0.35), "FFF8E9", fabric)
	end
end

local function wallTV(make, x, y, z, rotY)
	local tvCF = CF(x, y, z) * angle(0, rotY or 0, 0)
	local tv = make("TV", V(0.38, 3.4, 5.4), tvCF, "100E1E", metal)
	make("Screen", V(0.08, 2.98, 4.96), tvCF * CF(-0.2, 0, 0), "213044", glass)
	return tvCF, tv
end

local function chairUnit(make, cf, color)
	make("ChairSeat", V(1.85, 0.26, 1.85), cf * CF(0, 1.48, 0), color, fabric)
	make("ChairBack", V(1.85, 1.65, 0.26), cf * CF(0, 2.4, 0.8), color, fabric)
	for _, sx in { -0.78, 0.78 } do
		for _, sz in { -0.78, 0.78 } do
			make("ChairLeg", V(0.2, 1.35, 0.2), cf * CF(sx, 0.675, sz), walnut, wood)
		end
	end
end

local function suitcase(make, cf, bodyColor, open)
	make("Suitcase", V(2.4, 0.78, 1.65), cf, bodyColor, fabric)
	make("SuitcaseStrap", V(0.14, 0.82, 1.7), cf * CF(-0.65, 0, 0), brass, metal)
	make("SuitcaseStrap", V(0.14, 0.82, 1.7), cf * CF(0.65, 0, 0), brass, metal)
	if open then
		make("SuitcaseLid", V(2.4, 0.28, 1.65), cf * CF(0, 0.95, 0.62) * angle(-1.1, 0, 0), bodyColor, fabric)
		make("FoldedShirt", V(1.2, 0.26, 0.95), cf * CF(-0.35, 0.42, -0.05), "DCD4C5", fabric)
		make("FoldedShirt", V(0.95, 0.22, 0.8), cf * CF(0.5, 0.4, 0.1), "4E6B7A", fabric)
	end
end

local function painting(model, frame, accent, segmentTag)
	local make = furniture(model, frame, segmentTag)
	make("GiltFrame", V(6, 4.4, 0.24), CF(), brass, metal)
	make("Dusk", V(5.5, 3.9, 0.14), CF(0, 0, -0.18), "282846")
	make("Moon", V(0.12, 1.45, 1.45), CF(1.35, 0.75, -0.31) * angle(0, math.pi / 2, 0), cream).Shape = Enum.PartType.Cylinder
	for i = -2, 2 do
		local height = if i % 2 == 0 then 1.8 else 1.1
		make("Skyline", V(1, height, 0.15), CF(i, -1.9 + height / 2, -0.33), accent)
		make("Window", V(0.22, 0.36, 0.06), CF(i, -1.9 + height - 0.44, -0.43), cream, glass)
	end
end

local function roomShell(make, width, depth, wallColor, carpetColor, floorHex)
	make("Parquet", V(width, 0.5, depth), CF(0, -0.25, depth * 0.5), floorHex or "674139", Enum.Material.WoodPlanks)
	make("Ceiling", V(width, 0.5, depth), CF(0, 10.25, depth * 0.5), "25243A")
	make("Wallpaper", V(width + 1, 10, 1), CF(0, 5, depth), wallColor)
	for _, side in { -1, 1 } do
		make("Wallpaper", V(1, 10, depth - 0.5), CF(side * width * 0.5, 5, depth * 0.5 + 0.25), wallColor)
	end
	local rugW = math.min(width - 6, 12)
	local rugD = math.min(depth - 5, 18)
	make("RugBorder", V(rugW + 0.5, 0.04, rugD + 0.5), CF(0, 0.02, depth * 0.48), brass)
	make("Rug", V(rugW, 0.06, rugD), CF(0, 0.03, depth * 0.48), carpetColor, fabric)
end

local function ceilingPendant(make, x, z, roomKey, sizeX, range, brightness)
	local p = make("Pendant", V(sizeX or 3.0, 0.42, sizeX or 3.0), CF(x, 9.55, z), "D3B68E", neon)
	p:SetAttribute("ThemeProp", "CeilingDecor")
	if roomKey then p:SetAttribute("RoomKey", roomKey) end
	parts.Light(p, range or 18, brightness or 0.72)
	return p
end

local function buildFauxWindowWithCurtains(model, frame, x, y, z, roomKey, segmentTag)
	local make = furniture(model, frame, segmentTag)
	make("WindowFrame", V(8.8, 5.8, 0.32), CF(x, y, z), walnut, wood)
	local pane = make("WindowPane", V(8.0, 5.0, 0.14), CF(x, y, z - 0.1), "637BA1", neon)
	pane.Transparency = 0.35
	parts.Light(pane, 16, 0.55)
	make("WindowMullionV", V(0.2, 5.0, 0.18), CF(x, y, z - 0.16), walnut, wood)
	make("WindowMullionH", V(8.0, 0.2, 0.18), CF(x, y, z - 0.16), walnut, wood)
	local rod = make("CurtainRod", V(11.4, 0.2, 0.2), CF(x, y + 3.25, z - 0.45), brass, metal)
	rod.CanCollide = false

	local cm = Instance.new("Model")
	cm.Name = "WindowCurtains"
	cm:SetAttribute("SlideDistance", 2.2)
	cm.Parent = model
	tagInteractive(cm, "Curtains", roomKey, segmentTag)
	local m = furniture(cm, frame, segmentTag)
	local left = m("CurtainLeft", V(4.1, 6.6, 0.28), CF(x - 2.1, y - 0.15, z - 0.55), "5F2230", fabric)
	local right = m("CurtainRight", V(4.1, 6.6, 0.28), CF(x + 2.1, y - 0.15, z - 0.55), "5F2230", fabric)
	left.CanCollide, right.CanCollide = false, false
	cm.PrimaryPart = left
end

-- The local +Z axis points into the bedroom. The middle lane stays open.
function Interior.Bedroom(model, frame, id, location, anchors, segmentTag, variant)
	local chosen = if variant and Interior.Specs[variant] then variant else "StandardTwin"
	local spec = Interior.Specs[chosen]
	local w, d = spec.Width, spec.Depth
	local make = furniture(model, frame, segmentTag)
	local roomKey = id
	local zone = "номер " .. id .. " (" .. spec.Label .. ")"

	roomShell(make, w, d, location.Wall, location.Carpet)
	archDetail.WallMillwork(model, frame * CFrame.lookAt(V(-w * 0.5 + 0.5, 0, d * 0.5), V(-w * 0.5 - 0.5, 0, d * 0.5)), d - 1.0, segmentTag, { FaceZ = 0, InwardSign = 1, SkipPilasters = true })
	archDetail.WallMillwork(model, frame * CFrame.lookAt(V(w * 0.5 - 0.5, 0, d * 0.5), V(w * 0.5 + 0.5, 0, d * 0.5)), d - 1.0, segmentTag, { FaceZ = 0, InwardSign = 1, SkipPilasters = true })
	archDetail.WallMillwork(model, frame * CFrame.lookAt(V(0, 0, d - 0.5), V(0, 0, d + 0.5)), w - 1.0, segmentTag, { FaceZ = 0, InwardSign = 1, SkipPilasters = (w < 24) })
	if chosen == "KingSuite" or chosen == "VIPLounge" then
		archDetail.CeilingBeams(model, frame * CF(0, 0, d * 0.5), w - 1.0, d - 1.0, segmentTag)
	end
	lightSwitch(model, frame, CF(3.2, 4.5, 0.62), roomKey, segmentTag)

	local drawerOffset, tvOffset, deskAnchorOffset, wardrobeAnchorOffset, centerAnchorOffset
	local behindDoorOffset = CF(-3.2, 0.08, 2.0) * angle(0, math.pi, 0)
	local floorCornerOffset = CF(-w * 0.5 + 2.1, 0.08, 1.8)
	local ceilingCornerOffset = CF(-w * 0.5 + 2.1, 9.92, d - 1.8) * angle(0, 0, math.pi)
	local mainClass = if spec.Large then "Large" else "Medium"
	local mainAllowGiant = (spec.Large == true)

	if chosen == "WritersRoom" then
		bedUnit(make, -4.9, 12.6, 4.4, 8.0, location.Carpet)
		drawerOffset = nightstandWithDrawer(model, frame, -1.2, 15.8, roomKey, segmentTag, "6E9E72")
		wardrobeUnit(model, frame, 4.6, 15.7, 5.2, id, segmentTag)
		wardrobeAnchorOffset = CF(4.6, 0.25, 15.65)
		deskUnit(make, 5.5, 8.0, 3.3, 6.0, true)
		tableLamp(model, frame, 4.8, 2.82, 5.6, roomKey, segmentTag, "6E9E72", true)
		chairUnit(make, CF(3.0, 0, 8.0) * angle(0, -math.pi / 2, 0), "6B3D35")
		deskAnchorOffset = CF(4.9, 0.08, 8.0) * angle(0, math.pi / 2, 0)
		-- Bookshelf on left wall near front.
		make("Bookshelf", V(1.3, 7.2, 4.6), CF(-6.8, 3.6, 5.2), walnut, wood)
		for row = 1, 4 do
			for b = 1, 3 do
				local c = if (row + b) % 2 == 0 then "7C3D3D" else "3F5E58"
				make("Books", V(0.75, 0.95, 0.9), CF(-6.55, 0.9 + row * 1.4, 3.7 + b * 0.95), c, fabric)
			end
		end
		tvOffset = wallTV(make, 7.22, 6.1, 8.0, 0)
		Interior.Painting(model, frame * CF(-4.6, 7.1, d - 0.67), location.Carpet, segmentTag)
		ceilingPendant(make, 0, 8.2, roomKey, 2.6, 15, 0.44)
		centerAnchorOffset = CF(0, 0.1, 9.2) * angle(0, math.pi, 0)

	elseif chosen == "CheckOutRoom" then
		bedUnit(make, -5.8, 15.6, 6.0, 8.6, location.Carpet)
		suitcase(make, CF(-5.6, 2.52, 14.0) * angle(0, 0.24, 0), "6A3D2F", true)
		drawerOffset = nightstandWithDrawer(model, frame, -1.1, 19.6, roomKey, segmentTag, "D3B68E")
		wardrobeUnit(model, frame, 6.6, 19.6, 5.2, id, segmentTag)
		wardrobeAnchorOffset = CF(6.6, 0.25, 19.55)
		deskUnit(make, 7.5, 9.4, 3.4, 6.4, false)
		for _, dz in { -0.9, 0.3 } do
			make("CoffeeCup", V(0.32, 0.42, 0.32), CF(7.1, 3.02, 9.4 + dz), "EFEAE0", Enum.Material.CeramicTiles)
		end
		make("NoteSheet", V(0.95, 0.04, 1.2), CF(7.3, 2.84, 10.9) * angle(0, 0.35, 0), "F4EDD9", Enum.Material.SmoothPlastic)
		tableLamp(model, frame, 7.2, 2.82, 7.0, roomKey, segmentTag, "D3B68E", true)
		chairUnit(make, CF(-6.5, 0, 6.2) * angle(0, 0.48, 0), "6D3B46")
		deskAnchorOffset = CF(6.9, 0.08, 9.4) * angle(0, math.pi / 2, 0)
		tvOffset = wallTV(make, 9.22, 6.1, 9.4, 0)
		floorLamp(model, frame, -7.8, 9.4, roomKey, segmentTag, "E2C493")
		Interior.Painting(model, frame * CF(-5.6, 7.2, d - 0.67), location.Carpet, segmentTag)
		ceilingPendant(make, 0, 9.5, roomKey, 3.0, 17, 0.46)
		centerAnchorOffset = CF(0, 0.1, 9.5) * angle(0, math.pi, 0)

	elseif chosen == "KingSuite" then
		bedUnit(make, -6.4, 23.0, 8.0, 9.6, location.Carpet)
		-- Left nightstand (decorative) + right nightstand with interactive drawer.
		make("Nightstand", V(2.2, 2.5, 2.6), CF(-11.9, 1.25, 27.1), walnut, wood)
		tableLamp(model, frame, -11.9, 2.5, 27.1, roomKey, segmentTag, "D3B68E", true)
		drawerOffset = nightstandWithDrawer(model, frame, -0.7, 27.1, roomKey, segmentTag, "D3B68E")
		wardrobeUnit(model, frame, 9.2, 27.4, 6.2, id, segmentTag)
		wardrobeAnchorOffset = CF(9.2, 0.25, 27.35)
		-- Sofa + tea table on left wall front.
		make("Sofa", V(3.0, 1.5, 7.6), CF(-11.6, 0.75, 11.2), location.Carpet, fabric)
		make("SofaBack", V(0.75, 2.35, 7.6), CF(-12.75, 2.0, 11.2), location.Carpet, fabric)
		make("TeaTable", V(2.1, 0.26, 4.2), CF(-8.3, 1.5, 11.2), walnut, wood)
		make("TablePedestal", V(0.9, 1.38, 0.9), CF(-8.3, 0.69, 11.2), brass, metal)
		-- Large mirror on back wall center-right.
		make("MirrorFrame", V(5.2, 5.8, 0.26), CF(3.0, 5.4, d - 0.65), brass, metal)
		make("Mirror", V(4.6, 5.2, 0.12), CF(3.0, 5.4, d - 0.8), "AFC6CB", metal).Reflectance = 0.35
		-- Executive desk right wall.
		deskUnit(make, 11.2, 12.6, 3.6, 7.2, false)
		tableLamp(model, frame, 10.6, 2.82, 9.8, roomKey, segmentTag, "D3B68E", true)
		chairUnit(make, CF(8.6, 0, 12.6) * angle(0, -math.pi / 2, 0), "6E3A44")
		deskAnchorOffset = CF(10.6, 0.08, 12.6) * angle(0, math.pi / 2, 0)
		tvOffset = wallTV(make, 13.22, 6.1, 12.6, 0)
		floorLamp(model, frame, -11.8, 5.2, roomKey, segmentTag, "E2C493")
		Interior.Painting(model, frame * CF(-6.4, 7.5, d - 0.67), location.Carpet, segmentTag)
		ceilingPendant(make, 0, 11.0, roomKey, 3.6, 22, 0.52)
		ceilingPendant(make, 0, 21.0, roomKey, 3.0, 18, 0.46)
		centerAnchorOffset = CF(0, 0.1, 14.0) * angle(0, math.pi, 0)

	elseif chosen == "VIPLounge" then
		bedUnit(make, -9.0, 27.0, 7.6, 9.2, location.Carpet)
		drawerOffset = nightstandWithDrawer(model, frame, -3.4, 31.1, roomKey, segmentTag, "E2C493")
		wardrobeUnit(model, frame, 10.8, 31.3, 5.6, id, segmentTag)
		wardrobeAnchorOffset = CF(10.8, 0.25, 31.25)
		buildFauxWindowWithCurtains(model, frame, 2.2, 5.6, d - 0.68, roomKey, segmentTag)
		-- Plush armchairs & coffee table left front.
		for _, az in { 10.8, 16.6 } do
			local rot = if az < 13 then 0.2 else -0.2
			make("Armchair", V(2.8, 1.5, 2.8), CF(-10.2, 0.75, az) * angle(0, rot, 0), "6E2B38", fabric)
			make("ArmchairBack", V(0.7, 2.4, 2.8), CF(-11.35, 1.95, az) * angle(0, rot, 0), "6E2B38", fabric)
		end
		make("CoffeeTable", V(2.3, 0.26, 4.4), CF(-7.0, 1.48, 13.7), walnut, wood)
		make("Pedestal", V(0.85, 1.35, 0.85), CF(-7.0, 0.675, 13.7), brass, metal)
		-- Ornate standing floor lamp (real light source).
		floorLamp(model, frame, -12.6, 7.8, roomKey, segmentTag, "E2C493")
		-- Mini-bar counter right front.
		make("MiniBar", V(2.8, 3.1, 6.2), CF(12.6, 1.55, 8.8), walnut, wood)
		make("MiniBarTop", V(3.0, 0.28, 6.4), CF(12.6, 3.24, 8.8), cream, Enum.Material.Marble)
		for i = 1, 3 do
			make("Bottle", V(0.38, 1.15, 0.38), CF(12.7, 3.95, 6.6 + i * 1.1), if i == 2 then "4F7D4E" else "6D442B", glass)
		end
		-- Vintage gramophone on side console.
		make("Console", V(2.2, 2.6, 3.2), CF(12.9, 1.3, 14.8), walnut, wood)
		make("GramophoneBox", V(1.3, 0.65, 1.3), CF(12.9, 2.92, 14.8), "5B3429", wood)
		local horn = make("GramophoneHorn", V(0.95, 1.15, 1.15), CF(12.6, 3.85, 14.8) * angle(0, 0, -0.35), brass, metal)
		horn.Shape = Enum.PartType.Cylinder
		-- Executive desk right mid.
		deskUnit(make, 12.1, 21.6, 3.6, 6.6, false)
		tableLamp(model, frame, 11.4, 2.82, 19.2, roomKey, segmentTag, "E2C493", true)
		chairUnit(make, CF(9.4, 0, 21.6) * angle(0, -math.pi / 2, 0), "6E2B38")
		deskAnchorOffset = CF(11.4, 0.08, 21.6) * angle(0, math.pi / 2, 0)
		tvOffset = wallTV(make, 14.22, 6.1, 21.6, 0)
		Interior.Painting(model, frame * CF(-9.0, 7.5, d - 0.67), location.Carpet, segmentTag)
		ceilingPendant(make, 0, 12.0, roomKey, 3.8, 24, 0.52)
		ceilingPendant(make, 0, 24.0, roomKey, 3.2, 20, 0.46)
		centerAnchorOffset = CF(0, 0.1, 15.5) * angle(0, math.pi, 0)

	else -- StandardTwin
		bedUnit(make, -6.6, 15.6, 4.6, 8.4, location.Carpet)
		bedUnit(make, 0.8, 15.6, 4.6, 8.4, location.Carpet)
		drawerOffset = nightstandWithDrawer(model, frame, -2.9, 19.5, roomKey, segmentTag, "D3B68E")
		suitcase(make, CF(-6.6, 0.42, 10.2) * angle(0, 0.12, 0), "4A3B36", false)
		wardrobeUnit(model, frame, 6.6, 19.5, 5.2, id, segmentTag)
		wardrobeAnchorOffset = CF(6.6, 0.25, 19.45)
		deskUnit(make, 7.4, 9.2, 3.4, 6.4, false)
		tableLamp(model, frame, 7.0, 2.82, 6.8, roomKey, segmentTag, "D3B68E", true)
		chairUnit(make, CF(4.9, 0, 9.2) * angle(0, -math.pi / 2, 0), "6B3D35")
		deskAnchorOffset = CF(6.8, 0.08, 9.2) * angle(0, math.pi / 2, 0)
		tvOffset = wallTV(make, 9.22, 6.1, 9.2, 0)
		floorLamp(model, frame, -7.8, 6.0, roomKey, segmentTag, "E2C493")
		Interior.Painting(model, frame * CF(-2.9, 7.2, d - 0.67), location.Carpet, segmentTag)
		ceilingPendant(make, 0, 8.2, roomKey, 3.0, 17, 0.46)
		centerAnchorOffset = CF(0, 0.1, 8.2) * angle(0, math.pi, 0)
	end

	-- Register required bedroom anchors with exact AnchorClass / AllowGiant contract.
	local mainAnchor = Interior.Anchor(anchors, id, frame * centerAnchorOffset, zone, "Bedroom", id, mainClass, mainAllowGiant)
	mainAnchor:SetAttribute("RoomVariant", chosen)
	Interior.HiddenAnchor(anchors, id .. "_Wardrobe", frame * wardrobeAnchorOffset, zone .. ", Wardrobe", "Wardrobe", id)
	Interior.HiddenAnchor(anchors, id .. "_UnderDesk", frame * deskAnchorOffset, zone .. ", UnderDesk", "UnderDesk", id)
	Interior.HiddenAnchor(anchors, id .. "_BehindDoor", frame * behindDoorOffset, zone .. ", BehindDoor", "BehindDoor", id)
	Interior.HiddenAnchor(anchors, id .. "_FloorCorner", frame * floorCornerOffset, zone .. ", FloorCorner", "FloorCorner", id)
	Interior.WallAnchor(anchors, id .. "_CeilingCorner", frame * ceilingCornerOffset, zone .. ", CeilingCorner", "CeilingCorner", id)
	Interior.TinyAnchor(anchors, id .. "_Drawer", frame * drawerOffset, zone .. ", Drawer", "Drawer", id)
	Interior.WallAnchor(anchors, id .. "_WallTV", frame * (tvOffset * CF(-0.35, 0, 0)), zone .. ", WallTV", "WallTV", id)
end

function Interior.Anchor(anchors, name, frame, zone, kind, roomKey, anchorClass, allowGiant)
	local anchor = parts.Marker(anchors, name, frame)
	anchor:SetAttribute("Zone", zone)
	anchor:SetAttribute("Kind", kind)
	anchor:SetAttribute("RoomKey", roomKey or name)
	anchor:SetAttribute("AnchorClass", anchorClass or "Medium")
	anchor:SetAttribute("AllowGiant", allowGiant == true)
	return anchor
end

function Interior.HiddenAnchor(anchors, name, frame, zone, kind, roomKey)
	local marker = Interior.Anchor(anchors, name, frame, zone, kind, roomKey, "Hidden", false)
	marker:SetAttribute("Hidden", true)
	return marker
end

function Interior.TinyAnchor(anchors, name, frame, zone, kind, roomKey)
	local marker = Interior.Anchor(anchors, name, frame, zone, kind, roomKey, "Tiny", false)
	marker:SetAttribute("Hidden", true)
	return marker
end

function Interior.WallAnchor(anchors, name, frame, zone, kind, roomKey)
	return Interior.Anchor(anchors, name, frame, zone, kind, roomKey, "Wall", false)
end

local function buildReceptionBell(model, frame, pos, segmentTag)
	local m = Instance.new("Model")
	m.Name = "ReceptionBell"
	m.Parent = model
	tagInteractive(m, "ReceptionBell", "Reception", segmentTag)
	local make = furniture(m, frame, segmentTag)
	local base = make("BellBase", V(0.7, 0.14, 0.7), CF(pos), "2F282B", metal)
	local dome = make("BellDome", V(0.32, 0.56, 0.56), CF(pos + V(0, 0.2, 0)) * angle(0, 0, math.pi / 2), brass, metal)
	dome.Shape = Enum.PartType.Cylinder
	local plunger = make("BellPlunger", V(0.16, 0.14, 0.16), CF(pos + V(0, 0.42, 0)), brass, metal)
	plunger.CanCollide = false
	m.PrimaryPart = base
	return m
end

function Interior.Reception(model, location, anchors)
	local make = furniture(model, CF())
	make("ConciergeDesk", V(3.2, 3, 8), CF(9.8, 1.5, -13), walnut, wood)
	make("Counter", V(3.6, 0.35, 8.4), CF(9.8, 3.175, -13), cream, Enum.Material.Marble)
	buildReceptionBell(model, CF(), V(9.2, 3.42, -10.4), nil)
	local keys = make("KeyPanel", V(0.35, 4, 9), CF(14.25, 4.3, -13), walnut, wood)
	for i = 1, 6 do
		for row = 1, 3 do
			make("Key", V(0.2, 0.55, 0.2), keys.CFrame * CF(-0.25, row - 2, i * 1.35 - 4.7), brass, metal)
		end
	end
	tableLamp(model, CF(), 9.5, 3.35, -16, "Reception", nil, "D3B68E", true)
	local clock = make("Clock", V(0.3, 2.6, 2.6), CF(14.25, 8, -13), brass, metal)
	clock.Shape = Enum.PartType.Cylinder
	make("MinuteHand", V(0.12, 1, 0.1), CF(14.06, 8.45, -13), walnut, metal)
	make("HourHand", V(0.12, 0.1, 0.75), CF(14.05, 8, -12.7), walnut, metal)
	for _, z in { -5, -22 } do
		make("Planter", V(2, 1.6, 2), CF(12, 0.8, z), "9C6745", tile)
		make("Leaves", V(2.6, 3, 2.6), CF(12, 3, z), "3A7351", Enum.Material.Grass).Shape = Enum.PartType.Ball
	end
	Interior.Anchor(anchors, "Near", CF(-4.6, 0.1, -19), "ресепшн", "Reception", "Near", "Large", true)
end

function Interior.Lounge(model, location, frame)
	local make = furniture(model, frame)
	for _, z in { -8, -20 } do
		make("Sofa", V(3.5, 1.5, 7), CF(12, 0.75, z), location.Carpet, fabric)
		make("SofaBack", V(0.8, 2.3, 7), CF(13.5, 2.15, z), location.Carpet, fabric)
		for _, offset in { -3.2, 3.2 } do
			make("Armrest", V(3.5, 1, 0.6), CF(12, 1.65, z + offset), walnut, wood)
		end
		painting(model, frame * CF(14.25, 6.1, z) * angle(0, math.pi / 2, 0), location.Carpet)
	end
	make("CoffeeTable", V(3, 0.28, 4), CF(9, 1.65, -14), walnut, wood)
	make("Pedestal", V(1, 1.6, 1), CF(9, 0.8, -14), brass, metal)
end

local function buildVanityWithSink(model, frame, vanityCF, roomKey, segmentTag, roomWidth, roomDepth)
	local make = furniture(model, frame, segmentTag)
	-- Cabinet body spanning y = 0..2.67 (local -Z of vanityCF faces INTO the room).
	make("VanitySideL", V(0.22, 2.67, 2.2), vanityCF * CF(-1.99, 1.335, 0), "474B46", wood)
	make("VanitySideR", V(0.22, 2.67, 2.2), vanityCF * CF(1.99, 1.335, 0), "474B46", wood)
	make("VanityBack", V(4.2, 2.67, 0.22), vanityCF * CF(0, 1.335, 0.99), "474B46", wood)
	make("VanityBottom", V(4.2, 0.22, 2.2), vanityCF * CF(0, 0.11, 0), "474B46", wood)
	make("VanityApron", V(4.2, 0.49, 0.18), vanityCF * CF(0, 2.425, -1.03), "474B46", wood)

	-- Countertop with REAL rectangular cutout (y = 2.67..2.85, opening x in [-1.30, +1.30], z in [-0.88, +0.48]).
	make("CounterLeft", V(0.90, 0.18, 2.40), vanityCF * CF(-1.75, 2.76, 0), "DDDCD5", tile)
	make("CounterRight", V(0.90, 0.18, 2.40), vanityCF * CF(1.75, 2.76, 0), "DDDCD5", tile)
	make("CounterBack", V(2.60, 0.18, 0.72), vanityCF * CF(0, 2.76, 0.84), "DDDCD5", tile)
	make("CounterFront", V(2.60, 0.18, 0.32), vanityCF * CF(0, 2.76, -1.04), "DDDCD5", tile)

	-- Zero-overlap inset smooth white porcelain bowl strictly inside the cutout (interior bottom at y = 2.32).
	make("BowlBottom", V(2.60, 0.10, 1.36), vanityCF * CF(0, 2.27, -0.20), "ECECE8", Enum.Material.SmoothPlastic)
	make("BowlWallL", V(0.06, 0.53, 1.36), vanityCF * CF(-1.27, 2.585, -0.20), "ECECE8", Enum.Material.SmoothPlastic)
	make("BowlWallR", V(0.06, 0.53, 1.36), vanityCF * CF(1.27, 2.585, -0.20), "ECECE8", Enum.Material.SmoothPlastic)
	make("BowlWallBack", V(2.48, 0.53, 0.06), vanityCF * CF(0, 2.585, 0.45), "ECECE8", Enum.Material.SmoothPlastic)
	make("BowlWallFront", V(2.48, 0.53, 0.06), vanityCF * CF(0, 2.585, -0.85), "ECECE8", Enum.Material.SmoothPlastic)

	-- Clean raised drop-in porcelain rim strictly above y = 2.85 (y in [2.85, 2.88]).
	make("BowlRimL", V(0.14, 0.03, 1.52), vanityCF * CF(-1.31, 2.865, -0.20), "ECECE8", Enum.Material.SmoothPlastic)
	make("BowlRimR", V(0.14, 0.03, 1.52), vanityCF * CF(1.31, 2.865, -0.20), "ECECE8", Enum.Material.SmoothPlastic)
	make("BowlRimBack", V(2.48, 0.03, 0.14), vanityCF * CF(0, 2.865, 0.49), "ECECE8", Enum.Material.SmoothPlastic)
	make("BowlRimFront", V(2.48, 0.03, 0.14), vanityCF * CF(0, 2.865, -0.89), "ECECE8", Enum.Material.SmoothPlastic)

	local drainRing = make("DrainRing", V(0.02, 0.34, 0.34), vanityCF * CF(0, 2.33, -0.20) * angle(0, 0, math.pi / 2), "9AA3A8", metal)
	drainRing.Shape = Enum.PartType.Cylinder
	drainRing.CanCollide = false
	drainRing.CanQuery = false
	local drain = make("SinkDrain", V(0.02, 0.22, 0.22), vanityCF * CF(0, 2.336, -0.20) * angle(0, 0, math.pi / 2), "1F2326", metal)
	drain.Shape = Enum.PartType.Cylinder
	drain.CanCollide = false
	drain.CanQuery = false
	local drainPipe = make("DrainPipe", V(2.0, 0.26, 0.26), vanityCF * CF(0, 1.22, -0.20) * angle(0, 0, math.pi / 2), "8B9398", metal)
	drainPipe.Shape = Enum.PartType.Cylinder

	local basinWater = make("BasinWater", V(2.46, 0.04, 1.22), vanityCF * CF(0, 2.34, -0.20), "7FC8DF", glass)
	basinWater.Transparency = 1
	basinWater.CanCollide = false
	basinWater.CanQuery = false
	basinWater:SetAttribute("RoomKey", roomKey)

	-- Under-sink interactive cabinet doors (y = 0.22..2.18, cleanly below the recessed porcelain bowl at y = 2.22).
	local under = Instance.new("Model")
	under.Name = "UnderSinkCabinet"
	under.Parent = model
	tagInteractive(under, "UnderSink", roomKey, segmentTag)
	local um = furniture(under, frame, segmentTag)
	local leftDoor = um("DoorLeft", V(1.86, 1.96, 0.16), vanityCF * CF(-0.95, 1.20, -1.04), "525752", wood)
	local rightDoor = um("DoorRight", V(1.86, 1.96, 0.16), vanityCF * CF(0.95, 1.20, -1.04), "525752", wood)
	under.PrimaryPart = leftDoor
	-- Tiny handles visually attached to static frame reference skipped so hinge stays clean.
	leftDoor:SetAttribute("RoomKey", roomKey)
	rightDoor:SetAttribute("RoomKey", roomKey)

	-- Sink faucet part (exact SinkFlood anomaly attribute contract).
	local faucet = make("SinkFaucet", V(0.3, 0.72, 0.3), vanityCF * CF(0, 3.21, 0.72), "BDCBCC", metal)
	faucet:SetAttribute("InteractiveKind", "SinkFaucet")
	faucet:SetAttribute("RoomKey", roomKey)
	faucet:SetAttribute("FloodAnomaly", false)
	faucet:SetAttribute("FloodTriggered", false)
	faucet:SetAttribute("FloodActive", false)
	faucet:SetAttribute("RoomOriginRel", vanityCF:Inverse())
	faucet:SetAttribute("BasinBottomY", 2.32)
	faucet:SetAttribute("BasinRimY", 2.85)
	faucet:SetAttribute("RoomWidth", roomWidth or 12)
	faucet:SetAttribute("RoomDepth", roomDepth or 13)
	make("FaucetSpout", V(0.18, 0.14, 0.56), vanityCF * CF(0, 3.44, 0.44), "BDCBCC", metal)

	local stream = make("WaterStream", V(0.14, 1.06, 0.14), vanityCF * CF(0, 2.88, 0.18), "7FC8DF", glass)
	stream.Transparency = 1
	stream.CanCollide = false
	stream.CanQuery = false
	stream:SetAttribute("RoomKey", roomKey)

	-- Mirror above vanity.
	make("MirrorFrame", V(3.8, 3.6, 0.2), vanityCF * CF(0, 5.7, 1.05), brass, metal)
	make("Mirror", V(3.5, 3.3, 0.1), vanityCF * CF(0, 5.7, 0.92), "91ACB5", metal).Reflectance = 0.32
	local lamp = make("VanityLamp", V(3.2, 0.28, 0.52), vanityCF * CF(0, 8.0, 0.88), "C6D3CF", neon)
	lamp:SetAttribute("RoomKey", roomKey)
	parts.Light(lamp, 13, 0.72)

	return vanityCF * CF(0, 3.05, -0.05), vanityCF * CF(0, 0.95, 0.0)
end

local function buildToilet(model, frame, wcCF, roomKey, segmentTag)
	local make = furniture(model, frame, segmentTag)
	make("WC", V(2.0, 1.4, 2.5), wcCF * CF(0, 0.7, -0.3), "E2E4DF", tile)
	local cistern = make("Cistern", V(2.0, 2.6, 0.8), wcCF * CF(0, 1.3, 0.95), "E2E4DF", tile)
	cistern:SetAttribute("InteractiveKind", "ToiletFlush")
	cistern:SetAttribute("RoomKey", roomKey)
	local flush = make("FlushHandle", V(0.32, 0.12, 0.2), wcCF * CF(-0.7, 2.66, 0.5), brass, metal)
	flush.CanCollide = false
end

local function buildExhaustVent(model, frame, ventCF, roomKey, segmentTag)
	local m = Instance.new("Model")
	m.Name = "ExhaustVent"
	m.Parent = model
	tagInteractive(m, "ExhaustVent", roomKey, segmentTag)
	local make = furniture(m, frame, segmentTag)
	local housing = make("VentHousing", V(1.6, 1.6, 0.24), ventCF, "5E6668", metal)
	housing:SetAttribute("StaticFrame", true)
	local b1 = make("VentBlade", V(1.1, 0.16, 0.08), ventCF * CF(0, 0, -0.14), "32373A", metal)
	local b2 = make("VentBlade", V(0.16, 1.1, 0.08), ventCF * CF(0, 0, -0.14), "32373A", metal)
	b1.CanCollide, b2.CanCollide = false, false
	m.PrimaryPart = housing
end

local function buildTubWithCurtain(model, frame, width, depth, roomKey, segmentTag)
	local make = furniture(model, frame, segmentTag)
	local tubW = width - 1.6
	local tubZ = depth - 1.9
	make("TubWallFront", V(tubW, 1.85, 0.28), CF(0, 0.925, tubZ - 1.25), "EAEBE6", tile)
	make("TubBase", V(tubW, 0.35, 2.5), CF(0, 0.175, tubZ), "D8DFDD", tile)
	make("TubWater", V(tubW - 0.5, 0.08, 2.0), CF(0, 1.05, tubZ), "69A6B5", glass).Transparency = 0.48
	make("ShowerHead", V(0.28, 0.28, 0.55), CF(-tubW * 0.44, 6.8, tubZ), "BDCBCC", metal)
	local rod = make("CurtainRod", V(tubW + 0.1, 0.14, 0.14), CF(0, 7.2, tubZ - 1.26), brass, metal)
	rod.CanCollide = false

	local curtainModel = Instance.new("Model")
	curtainModel.Name = "ShowerCurtain"
	curtainModel:SetAttribute("SlideOffset", V(tubW * 0.46, 0, 0))
	curtainModel.Parent = model
	tagInteractive(curtainModel, "ShowerCurtain", roomKey, segmentTag)
	local cm = furniture(curtainModel, frame, segmentTag)
	local curtain = cm("CurtainPanel", V(tubW * 0.62, 6.3, 0.14), CF(-tubW * 0.18, 4.0, tubZ - 1.26), "ECE6D9", fabric)
	curtain.CanCollide = false
	curtainModel.PrimaryPart = curtain

	return CF(-tubW * 0.22, 0.15, tubZ - 0.3)
end

function Interior.Bathroom(model, frame, anchors, id, segmentTag, variant)
	local chosen = if variant and Interior.Specs[variant] then variant else "ClassicTub"
	local spec = Interior.Specs[chosen]
	local width, depth = spec.Width, spec.Depth
	local make = furniture(model, frame, segmentTag)
	local roomKey = id
	local zone = "санузел (" .. spec.Label .. ")"

	if chosen == "VintageTile" then
		-- Checkered vintage floor slabs with zero Z-fighting.
		local cols, rows = 4, 4
		local cw, cd = width / cols, depth / rows
		for ix = 0, cols - 1 do
			for iz = 0, rows - 1 do
				local hex = if (ix + iz) % 2 == 0 then "DFD9CA" else "526E6C"
				make("Tile", V(cw, 0.5, cd), CF(-width * 0.5 + (ix + 0.5) * cw, -0.25, (iz + 0.5) * cd), hex, tile)
			end
		end
	else
		make("Tile", V(width, 0.5, depth), CF(0, -0.25, depth * 0.5), "A2B0AF", tile)
	end
	make("Ceiling", V(width, 0.5, depth), CF(0, 10.25, depth * 0.5), "B9C1BF")
	local wallHex = if chosen == "VintageTile" then "4F6F6D" else "57777A"
	for _, x in { -width * 0.5, width * 0.5 } do
		make("TileWall", V(1, 10, depth - 0.5), CF(x, 5, depth * 0.5 + 0.25), wallHex, tile)
	end
	make("TileWall", V(width + 1, 10, 1), CF(0, 5, depth), wallHex, tile)

	lightSwitch(model, frame, CF(3.2, 4.5, 0.62), roomKey, segmentTag)
	buildExhaustVent(model, frame, CF(width * 0.5 - 2.2, 8.6, depth - 0.62), roomKey, segmentTag)

	local sinkOffset, underSinkOffset, curtainOffset
	if chosen == "GlassShower" then
		-- Walk-in glass shower stall back-left.
		make("ShowerTray", V(5.4, 0.26, 5.2), CF(-3.7, 0.13, 10.8), "D6DCDD", tile)
		local glassSide = make("ShowerGlass", V(0.16, 7.2, 5.2), CF(-1.0, 3.6, 10.8), "CFE5EA", glass)
		glassSide.Transparency = 0.55
		local glassFront = make("ShowerGlass", V(3.4, 7.2, 0.16), CF(-4.7, 3.6, 8.2), "CFE5EA", glass)
		glassFront.Transparency = 0.55
		make("ShowerHead", V(0.32, 0.32, 0.65), CF(-6.0, 7.2, 10.8), "BDCBCC", metal)
		buildToilet(model, frame, CF(3.8, 0, 11.4), roomKey, segmentTag)
		sinkOffset, underSinkOffset = buildVanityWithSink(model, frame, CF(5.4, 0, 6.0) * angle(0, math.pi / 2, 0), roomKey, segmentTag, width, depth)
		-- Medicine cabinet trim hint on right wall.
		make("MedCabinetTrim", V(0.18, 3.8, 4.0), CF(6.38, 5.7, 6.0), brass, metal)
	else
		curtainOffset = buildTubWithCurtain(model, frame, width, depth, roomKey, segmentTag)
		local sideX = width * 0.5 - 1.6
		sinkOffset, underSinkOffset = buildVanityWithSink(model, frame, CF(-sideX, 0, 5.4) * angle(0, -math.pi / 2, 0), roomKey, segmentTag, width, depth)
		buildToilet(model, frame, CF(sideX - 0.15, 0, 5.6) * angle(0, math.pi / 2, 0), roomKey, segmentTag)
	end

	local bathAnchor = Interior.Anchor(anchors, id, frame * CF(0, 0.1, 5.5) * angle(0, math.pi, 0), zone, "Bathroom", id, "Medium", false)
	bathAnchor:SetAttribute("RoomVariant", chosen)
	Interior.TinyAnchor(anchors, id .. "_Sink", frame * sinkOffset, zone .. ", BathroomSink", "BathroomSink", id)
	Interior.TinyAnchor(anchors, id .. "_UnderSink", frame * underSinkOffset, zone .. ", UnderSink", "UnderSink", id)
	if curtainOffset then
		Interior.HiddenAnchor(anchors, id .. "_ShowerCurtain", frame * curtainOffset, zone .. ", ShowerCurtain", "ShowerCurtain", id)
	end
end

function Interior.Corridor(model, location, frame, anchors, level)
	local halfWidth = location.Width / 2
	local prefix = "Corridor" .. level
	local distance = -location.Length + 5
	Interior.HiddenAnchor(anchors, prefix .. "_FloorCorner", frame * CF(-3.95, 0.08, distance),
		"дальний коридор, левый угол у пола", "FloorCorner", if level == 1 then "Far" else "UpperFar")
	Interior.HiddenAnchor(anchors, prefix .. "_CeilingCorner", frame * CF(3.95, 9.92, distance) * angle(0, 0, math.pi),
		"дальний коридор, правый угол у потолка", "CeilingCorner", if level == 1 then "Far" else "UpperFar")
	for z = -31, -location.Length + 5, -12 do
		local lamp = parts.Block(model, "Pendant", V(2.8, 0.22, 1.1), frame * CF(0, 9.55, z), "CCB595", neon)
		lamp:SetAttribute("ThemeProp", "CeilingDecor")
		parts.Light(lamp, 15, 0.62)
	end
	local lamp = parts.Block(model, "HallPendant", V(6, 0.3, 1.8), frame * CF(0, 9.55, -13), "CCB595", neon)
	lamp:SetAttribute("ThemeProp", "CeilingDecor")
	parts.Light(lamp, 22, 1.1)
	for _, side in { -1, 1 } do
		painting(model, frame * CF(side * (halfWidth - 0.65), 6.1, -31) * angle(0, side * math.pi / 2, 0), location.Carpet)
	end
end

function Interior.Painting(model, frame, accent, segmentTag)
	local container = Instance.new("Folder")
	container.Name = "DefaultPainting"
	container.Parent = model
	local anchor = parts.Marker(container, "PaintingAnchor", frame)
	anchor:SetAttribute("ThemeProp", "Painting")
	anchor:SetAttribute("ReplaceContainer", true)
	painting(container, frame, accent, segmentTag)
end

function Interior.AtriumReception(model, location, anchors, origin)
	local make = furniture(model, origin)
	-- Strictly tucked against guaranteed-closed E wall (x in [6.2, 10.8], wall inner face at x = 11.0).
	make("ConciergeDesk", V(2.8, 3, 8), CF(7.8, 1.5, 1.5), walnut, wood)
	make("Counter", V(3.2, 0.35, 8.4), CF(7.8, 3.175, 1.5), cream, Enum.Material.Marble)
	buildReceptionBell(model, origin, V(7.5, 3.42, 4.1), nil)
	make("KeyPanel", V(0.35, 4, 8), CF(10.8, 4.2, 1.5), walnut, wood)
	for i = 1, 6 do
		for row = 1, 3 do
			make("Key", V(0.2, 0.55, 0.2), CF(10.525, 4.2 + row - 2, 1.5 + i * 1.2 - 4.2), brass, metal)
		end
	end
	tableLamp(model, origin, 7.5, 3.35, -1.2, "Near", nil, "D3B68E", true)
	local clock = make("Clock", V(0.3, 2.4, 2.4), CF(10.8, 7.45, 1.5), brass, metal)
	clock.Shape = Enum.PartType.Cylinder
	make("MinuteHand", V(0.1, 0.9, 0.1), CF(10.6, 7.85, 1.5), walnut, metal)
	make("HourHand", V(0.1, 0.1, 0.65), CF(10.6, 7.45, 1.8), walnut, metal)
	local plant = make("Planter", V(2, 1.6, 2), CF(8.2, 0.8, 7.8), "9C6745", tile)
	plant:SetAttribute("ThemeRole", "Wood")
	make("Leaves", V(2.4, 2.8, 2.4), CF(8.2, 3.0, 7.8), "3A7351", Enum.Material.Grass).Shape = Enum.PartType.Ball
	floorLamp(model, origin, 8.8, -5.0, "Near", nil, "E2C493")
	local anchor = Interior.Anchor(anchors, "Near", origin * CF(-2.5, 0.1, -4), "ресепшн", "Reception", "Near", "Large", true)
	anchor:SetAttribute("Level", 1)
end

function Interior.AtriumLounge(model, location, anchors, origin, segmentTag)
	local make = furniture(model, origin, segmentTag)
	-- Strictly tucked against guaranteed-closed E wall (x in [6.2, 10.8], wall inner face at x = 11.0).
	make("SofaBack", V(0.7, 2.3, 6.8), CF(10.45, 1.15, 0), location.Carpet, fabric):SetAttribute("ThemeRole", "Carpet")
	make("Sofa", V(2.3, 1.5, 6.8), CF(8.95, 0.75, 0), location.Carpet, fabric):SetAttribute("ThemeRole", "Carpet")
	for _, offset in { -3.675, 3.675 } do
		make("Armrest", V(2.3, 1.95, 0.55), CF(8.95, 0.975, offset), walnut, wood)
	end
	-- Painting GiltFrame depth is 0.24; x = 10.88 puts back face flush at 11.0 facing -X.
	Interior.Painting(model, origin * CF(10.88, 6.1, 0) * angle(0, math.pi / 2, 0), location.Carpet, segmentTag)
	make("CoffeeTable", V(1.4, 0.22, 3.6), CF(6.9, 1.55, 0), walnut, wood)
	make("Pedestal", V(0.65, 1.44, 0.65), CF(6.9, 0.72, 0), brass, metal):SetAttribute("ThemeRole", "Trim")
	floorLamp(model, origin, 9.1, -5.6, "UpperLevel", segmentTag, "E2C493")
	local anchor = Interior.Anchor(anchors, "UpperLevel", origin * CF(-1.5, 0.1, 0) * angle(0, math.pi, 0), "гостиная", "UpperLevel", "UpperLevel", "Large", true)
	anchor:SetAttribute("Level", 2)
end

return Interior
