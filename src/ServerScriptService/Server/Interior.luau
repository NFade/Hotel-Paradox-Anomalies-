local parts = require(script.Parent.Parts)
local doors = require(script.Parent.Doors)
local V, CF, angle = Vector3.new, CFrame.new, CFrame.Angles
local wood, metal, neon = Enum.Material.Wood, Enum.Material.Metal, Enum.Material.Neon
local walnut, brass, cream = "492830", "DEAD64", "FFE7BA"
local Interior = {Width = {Bedroom = 22, Bathroom = 12}}

local function furniture(model, frame, segmentTag)
	return function(name, size, offset, color, material)
		local p = parts.Block(model, name, size, frame * offset, color, material)
		if segmentTag then p:SetAttribute("SegmentTag", segmentTag) end
		return p
	end
end

local function tableLamp(make, x, y, z)
	make("Stem",V(0.18,1.4,0.18),CF(x,y+0.7,z),brass,metal)
	local shade = make("Shade",V(1.3,1.7,1.7),CF(x,y+1.6,z)*angle(0,0,math.pi/2),"D3B68E",neon)
	shade.Shape = Enum.PartType.Cylinder
	parts.Light(shade,10,0.52)
end

local function painting(model, frame, accent, segmentTag)
	local make = furniture(model, frame, segmentTag)
	make("GiltFrame", V(6,4.4,0.24), CF(), brass,metal)
	make("Dusk", V(5.5,3.9,0.14), CF(0,0,-0.18), "282846")
	make("Moon", V(0.12,1.45,1.45), CF(1.35,0.75,-0.31)*angle(0,math.pi/2,0), cream).Shape = Enum.PartType.Cylinder
	for i=-2,2 do
		local height = if i%2 == 0 then 1.8 else 1.1
		make("Skyline",V(1,height,0.15),CF(i,-1.9+height/2,-0.33),accent)
		make("Window",V(0.22,0.36,0.06),CF(i,-1.9+height-0.44,-0.43),cream,Enum.Material.Glass)
	end
end

-- The local +Z axis points into the bedroom. The middle lane stays open.
function Interior.Bedroom(model, frame, id, location, anchors, segmentTag)
	local make = furniture(model, frame, segmentTag)
	make("Parquet",V(22,0.5,21),CF(0,-0.25,10.5),"674139",Enum.Material.WoodPlanks)
	make("Ceiling",V(22,0.5,21),CF(0,10.25,10.5),"25243A")
	make("Wallpaper",V(23,10,1),CF(0,5,21),location.Wall)
	for _, x in {-11,11} do
		make("Wallpaper",V(1,10,20),CF(x,5,10.5),location.Wall)
	end
	make("RugBorder",V(8,0.04,14),CF(0,0.02,10),brass)
	make("Rug",V(7.5,0.06,13.5),CF(0,0.03,10),location.Carpet,Enum.Material.Fabric)
	make("Headboard",V(6.6,4.8,0.6),CF(-6.8,2.4,20),walnut,wood)
	make("Bed",V(6.4,1.2,9),CF(-6.8,0.6,15.2),walnut,wood)
	make("Linen",V(6.2,0.8,8.9),CF(-6.8,1.6,15.2),cream,Enum.Material.Fabric)
	make("Duvet",V(6.3,0.32,6),CF(-6.8,2.06,13.7),location.Carpet,Enum.Material.Fabric)
	for _, x in {-8.3,-5.3} do
		make("Pillow",V(2.6,0.55,1.8),CF(x,2.25,18.3),"FFF8E9",Enum.Material.Fabric)
	end
	make("Nightstand",V(2.6,2.5,3),CF(-2,1.25,18.7),walnut,wood)
	make("Drawer",V(1,0.2,0.2),CF(-2,1.8,17.1),brass,metal)
	tableLamp(make,-2,2.5,18.7)
	for _, x in {4.75,10.05} do
		make("WardrobeSide",V(0.22,7.6,3.5),CF(x,3.8,18.7),walnut,wood)
	end
	for _, y in {0.12,7.48} do
		make("WardrobeShelf",V(5.5,0.24,3.5),CF(7.4,y,18.7),walnut,wood)
	end
	make("WardrobeBack",V(5.5,7.6,0.22),CF(7.4,3.8,20.35),walnut,wood)
	doors.BuildWardrobe(model.Wardrobes,frame*CF(7.4,3.805,17),id)
	make("Desk",V(4,0.35,7),CF(8.4,2.65,8),walnut,wood)
	for _, z in {5,11} do make("Leg",V(3.6,2.5,0.32),CF(8.4,1.25,z),walnut,wood) end
	if tonumber(id) % 2 == 0 then
		make("MirrorFrame", V(0.5,4.6,5), CF(10,6.3,8), brass, metal)
		make("Mirror", V(0.12,4,4.4), CF(9.7,6.3,8), "AFC6CB", metal).Reflectance = 0.35
	else
		make("TV", V(0.5,3.7,6), CF(10,6,8), "100E1E")
		make("Screen", V(0.1,3.25,5.5), CF(9.7,6,8), "25354E", Enum.Material.Glass)
	end
	tableLamp(make,7.4,2.85,5.6)
	Interior.Painting(model,frame*CF(-6.6,7.3,20.33),location.Carpet,segmentTag)
	parts.Light(make("Pendant",V(3,0.45,3),CF(0,9.55,6),"D3B68E",neon),17,0.78)
	local zone = "номер "..id
	Interior.Anchor(anchors,id,frame*CF(0,0.1,11)*angle(0,math.pi,0),zone,"Bedroom",id)
	local hidingPlaces = {
		{ "Wardrobe", CF(7.4,0.25,18.65), "в шкафу" },
		{ "UnderDesk", CF(7.85,0.08,8)*angle(0,math.pi/2,0), "под столом" },
		{ "BehindDoor", CF(-3.35,0.08,2.1)*angle(0,math.pi,0), "за входной дверью" },
		{ "FloorCorner", CF(-8.8,0.08,1.3), "в углу у пола" },
		{ "CeilingCorner", CF(-8.8,9.92,18.4)*angle(0,0,math.pi), "в углу у потолка" },
	}
	for _, spot in hidingPlaces do
		local kind, offset, description = table.unpack(spot)
		Interior.HiddenAnchor(anchors,id.."_"..kind,frame*offset,zone..", "..description,kind,id)
	end
end

function Interior.Anchor(anchors, name, frame, zone, kind, roomKey)
	local anchor = parts.Marker(anchors, name, frame)
	anchor:SetAttribute("Zone", zone)
	anchor:SetAttribute("Kind", kind)
	anchor:SetAttribute("RoomKey", roomKey or name)
	return anchor
end

function Interior.HiddenAnchor(anchors, name, frame, zone, kind, roomKey)
	local marker = Interior.Anchor(anchors,name,frame,zone,kind,roomKey)
	marker:SetAttribute("Hidden",true)
end

function Interior.Reception(model, location, anchors)
	local make = furniture(model, CF())
	make("ConciergeDesk", V(3.2,3,8), CF(9.8,1.5,-13), walnut, wood)
	make("Counter", V(3.6,0.35,8.4), CF(9.8,3.175,-13), cream, Enum.Material.Marble)
	local keys = make("KeyPanel", V(0.35,4,9), CF(14.25,4.3,-13), walnut, wood)
	for i = 1, 6 do
		for row = 1, 3 do
			make("Key", V(0.2,0.55,0.2), keys.CFrame*CF(-0.25,row-2,i*1.35-4.7), brass, metal)
		end
	end
	tableLamp(make, 9.5, 3.35, -16)
	local clock = make("Clock", V(0.3,2.6,2.6), CF(14.25,8,-13), brass, metal)
	clock.Shape = Enum.PartType.Cylinder
	make("MinuteHand", V(0.12,1,0.1), CF(14.06,8.45,-13), walnut, metal)
	make("HourHand", V(0.12,0.1,0.75), CF(14.05,8,-12.7), walnut, metal)
	for _, z in {-5,-22} do
		make("Planter", V(2,1.6,2), CF(12,0.8,z), "9C6745", Enum.Material.CeramicTiles)
		make("Leaves", V(2.6,3,2.6), CF(12,3,z), "3A7351", Enum.Material.Grass).Shape = Enum.PartType.Ball
	end
	Interior.Anchor(anchors, "Near", CF(-4.6,0.1,-19), "ресепшн", "Reception")
end

function Interior.Lounge(model, location, frame)
	local make = furniture(model, frame)
	for _, z in {-8,-20} do
		make("Sofa", V(3.5,1.5,7), CF(12,0.75,z), location.Carpet, Enum.Material.Fabric)
		make("SofaBack", V(0.8,2.3,7), CF(13.5,2.15,z), location.Carpet, Enum.Material.Fabric)
		for _, offset in {-3.2,3.2} do
			make("Armrest", V(3.5,1,0.6), CF(12,1.65,z+offset), walnut, wood)
		end
		painting(model, frame*CF(14.25,6.1,z)*angle(0,math.pi/2,0), location.Carpet)
	end
	make("CoffeeTable", V(3,0.28,4), CF(9,1.65,-14), walnut, wood)
	make("Pedestal", V(1,1.6,1), CF(9,0.8,-14), brass, metal)
end

function Interior.Bathroom(model, frame, anchors, id, segmentTag)
	local make = furniture(model, frame, segmentTag)
	local tile = Enum.Material.CeramicTiles
	local width = Interior.Width.Bathroom
	make("Tile", V(width,0.5,12), CF(0,-0.25,6), "A2B0AF", tile)
	make("Ceiling", V(width,0.5,12), CF(0,10.25,6), "B9C1BF")
	for _, x in {-width/2,width/2} do
		make("TileWall", V(1,10,11), CF(x,5,6), "57777A", tile)
	end
	make("TileWall", V(width+1,10,1), CF(0,5,12), "57777A", tile)
	make("Vanity", V(4.4,2.4,2.4), CF(-2.95,1.2,10.2), "474B46", wood)
	make("Basin", V(4.5,0.45,2.6), CF(-2.95,2.625,10.2), "DDDCD5", tile)
	make("Bowl", V(3,0.08,1.6), CF(-2.95,2.86,10), "829797", tile)
	make("Tap", V(0.32,0.75,0.32), CF(-2.95,3.2,11), "BDCBCC", metal)
	make("MirrorFrame", V(4.2,4,0.24), CF(-2.95,5.9,11.35), brass, metal)
	make("Mirror", V(3.9,3.7,0.12), CF(-2.95,5.9,11.19), "91ACB5", metal).Reflectance = 0.32
	make("WC", V(2.2,1.45,2.8), CF(3.5,0.725,9.1), "E2E4DF", tile)
	make("Cistern", V(2.2,2.8,0.85), CF(3.5,1.4,10.95), "E2E4DF", tile)
	make("Stall", V(0.22,7,4.2), CF(1.45,3.5,9.4), "596B69", metal)
	parts.Light(make("VanityLamp",V(3.6,0.32,0.6),CF(-2.95,8.35,11),"BACDC8",neon),14,0.85)
	Interior.Anchor(anchors,id,frame*CF(0,0.1,5.5)*angle(0,math.pi,0),"санузел","Bathroom")
end

function Interior.Corridor(model, location, frame, anchors, level)
	local halfWidth = location.Width/2
	local prefix = "Corridor"..level
	local distance = -location.Length+5
	Interior.HiddenAnchor(anchors,prefix.."_FloorCorner",frame*CF(-3.95,0.08,distance),
		"дальний коридор, левый угол у пола","FloorCorner",if level == 1 then "Far" else "UpperFar")
	Interior.HiddenAnchor(anchors,prefix.."_CeilingCorner",frame*CF(3.95,9.92,distance)*angle(0,0,math.pi),
		"дальний коридор, правый угол у потолка","CeilingCorner",if level == 1 then "Far" else "UpperFar")
	for z = -31, -location.Length+5, -12 do
		local lamp = parts.Block(model, "Pendant", V(2.8,0.22,1.1), frame*CF(0,9.55,z), "CCB595", neon)
		parts.Light(lamp, 15, 0.62)
	end
	local lamp = parts.Block(model, "HallPendant", V(6,0.3,1.8), frame*CF(0,9.55,-13), "CCB595", neon)
	parts.Light(lamp, 22, 1.1)
	for _, side in {-1,1} do
		painting(model, frame*CF(side*(halfWidth-0.65),6.1,-31)*angle(0,side*math.pi/2,0), location.Carpet)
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
	make("ConciergeDesk", V(2.8,3,8), CF(7.8,1.5,1.5), walnut, wood)
	make("Counter", V(3.2,0.35,8.4), CF(7.8,3.175,1.5), cream, Enum.Material.Marble)
	make("KeyPanel", V(0.35,4,8), CF(10.8,4.2,1.5), walnut, wood)
	for i = 1, 6 do
		for row = 1, 3 do
			make("Key", V(0.2,0.55,0.2), CF(10.525, 4.2 + row - 2, 1.5 + i*1.2 - 4.2), brass, metal)
		end
	end
	tableLamp(make, 7.5, 3.35, -1.2)
	local clock = make("Clock", V(0.3,2.4,2.4), CF(10.8,7.45,1.5), brass, metal)
	clock.Shape = Enum.PartType.Cylinder
	make("MinuteHand", V(0.1,0.9,0.1), CF(10.6,7.85,1.5), walnut, metal)
	make("HourHand", V(0.1,0.1,0.65), CF(10.6,7.45,1.8), walnut, metal)
	local plant = make("Planter", V(2,1.6,2), CF(8.2,0.8,7.8), "9C6745", Enum.Material.CeramicTiles)
	plant:SetAttribute("ThemeRole", "Wood")
	make("Leaves", V(2.4,2.8,2.4), CF(8.2,3.0,7.8), "3A7351", Enum.Material.Grass).Shape = Enum.PartType.Ball
	local anchor = Interior.Anchor(anchors, "Near", origin*CF(-2.5,0.1,-4), "ресепшн", "Reception")
	anchor:SetAttribute("Level", 1)
end

function Interior.AtriumLounge(model, location, anchors, origin, segmentTag)
	local make = furniture(model, origin, segmentTag)
	-- Strictly tucked against guaranteed-closed E wall (x in [6.2, 10.8], wall inner face at x = 11.0).
	make("SofaBack", V(0.7,2.3,6.8), CF(10.45,1.15,0), location.Carpet, Enum.Material.Fabric):SetAttribute("ThemeRole", "Carpet")
	make("Sofa", V(2.3,1.5,6.8), CF(8.95,0.75,0), location.Carpet, Enum.Material.Fabric):SetAttribute("ThemeRole", "Carpet")
	for _, offset in {-3.675, 3.675} do
		make("Armrest", V(2.3,1.95,0.55), CF(8.95,0.975,offset), walnut, wood)
	end
	-- Painting GiltFrame depth is 0.24; x = 10.88 puts back face flush at 11.0 facing -X.
	Interior.Painting(model, origin*CF(10.88,6.1,0)*angle(0,math.pi/2,0), location.Carpet, segmentTag)
	make("CoffeeTable", V(1.4,0.22,3.6), CF(6.9,1.55,0), walnut, wood)
	make("Pedestal", V(0.65,1.44,0.65), CF(6.9,0.72,0), brass, metal):SetAttribute("ThemeRole", "Trim")
	local anchor = Interior.Anchor(anchors, "UpperLevel", origin*CF(-1.5,0.1,0)*angle(0,math.pi,0), "гостиная", "UpperLevel")
	anchor:SetAttribute("Level", 2)
end

return Interior
