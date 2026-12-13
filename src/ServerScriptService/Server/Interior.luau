local parts = require(script.Parent.Parts)
local V, CF, angle = Vector3.new, CFrame.new, CFrame.Angles
local wood, metal, neon = Enum.Material.Wood, Enum.Material.Metal, Enum.Material.Neon
local walnut, brass, cream = "492830", "DEAD64", "FFE7BA"
local Interior = {}

local function furniture(model, frame)
	return function(name, size, offset, color, material)
		return parts.Block(model, name, size, frame * offset, color, material)
	end
end

local function tableLamp(make, x, y, z)
	make("Stem",V(0.18,1.4,0.18),CF(x,y+0.7,z),brass,metal)
	local shade = make("Shade",V(1.3,1.7,1.7),CF(x,y+1.6,z)*angle(0,0,math.pi/2),cream,neon)
	shade.Shape = Enum.PartType.Cylinder
	parts.Light(shade,11,0.8)
end

local function painting(model, frame, accent)
	local make = furniture(model, frame)
	make("GiltFrame", V(6,4.4,0.24), CF(), brass,metal)
	make("Dusk", V(5.5,3.9,0.14), CF(0,0,-0.18), "282846")
	make("Moon", V(0.12,1.45,1.45), CF(1.35,0.75,-0.31)*angle(0,math.pi/2,0), cream).Shape = Enum.PartType.Cylinder
	for i=-2,2 do
		local height = if i%2 == 0 then 1.8 else 1.1
		make("Skyline",V(1,height,0.15),CF(i,-1.9+height/2,-0.33),accent)
		make("Window",V(0.22,0.36,0.06),CF(i,-1.9+height-0.44,-0.43),cream,neon)
	end
end

-- The local +Z axis points into the bedroom. The middle lane stays open.
local function bedroom(model, frame, id, location, anchors)
	local make = furniture(model, frame)
	make("Parquet",V(22,1,21),CF(0,-0.5,10.5),"674139",Enum.Material.WoodPlanks)
	make("Ceiling",V(22,1,21),CF(0,14.5,10.5),"25243A")
	make("Wallpaper",V(22,14,1),CF(0,7,21),location.Wall)
	for _, x in {-11,11} do
		make("Wallpaper",V(1,14,21),CF(x,7,10.5),location.Wall)
	end
	make("RugBorder",V(8,0.08,14),CF(0,0,10),brass)
	make("Rug",V(7.5,0.1,13.5),CF(0,0,10),location.Carpet,Enum.Material.Fabric)
	make("Headboard",V(6.6,4.8,0.6),CF(-6.8,2.4,20),walnut,wood)
	make("Bed",V(6.4,1.6,9),CF(-6.8,0.8,15.2),walnut,wood)
	make("Linen",V(6.2,0.8,8.9),CF(-6.8,2,15.2),cream,Enum.Material.Fabric)
	make("Duvet",V(6.3,0.32,6),CF(-6.8,2.46,13.7),location.Carpet,Enum.Material.Fabric)
	for _, x in {-8.3,-5.3} do
		make("Pillow",V(2.6,0.55,1.8),CF(x,2.65,18.3),"FFF8E9",Enum.Material.Fabric)
	end
	make("Nightstand",V(2.6,2.5,3),CF(-2,1.25,18.7),walnut,wood)
	make("Drawer",V(1,0.2,0.2),CF(-2,1.8,17.1),brass,metal)
	tableLamp(make,-2,2.5,18.7)
	make("Wardrobe",V(5.5,9,3.5),CF(7.4,4.5,18.7),walnut,wood)
	for _, x in {6.1,8.7} do
		make("Panel",V(2.4,8.4,0.15),CF(x,4.5,16.9),"794735",wood)
		make("Handle",V(0.18,1.2,0.3),CF(x,4.6,16.7),brass,metal)
	end
	make("Desk",V(4,0.35,7),CF(8.4,3.1,8),walnut,wood)
	for _, z in {5,11} do make("Leg",V(3.6,3,0.32),CF(8.4,1.5,z),walnut,wood) end
	make("TV",V(0.5,3.7,6),CF(10,6,8),"100E1E")
	make("Screen",V(0.1,3.25,5.5),CF(9.7,6,8),"25354E",Enum.Material.Glass)
	tableLamp(make,7.4,3.3,5.6)
	painting(model,frame*CF(-6.6,8,20.33),location.Carpet)
	parts.Light(make("Pendant",V(3,0.45,3),CF(0,12.5,10),cream,neon),21,1.4)
	local anchor = parts.Marker(anchors,id,frame*CF(0,0.1,11)*angle(0,math.pi,0))
	anchor:SetAttribute("Zone","номер "..id)
	anchor:SetAttribute("Entrance",true)
end

function Interior.Build(model, location, anchors)
	local w = location.Width/2
	local make = furniture(model,CF())
	local function wall(side,a,b)
		make("Wall",V(1,14,b-a),CF(side*w,7,(a+b)/2),location.Wall)
		for _, y in {0.5,10.6} do
			make("Moulding",V(0.2,0.27,b-a),CF(side*(w-0.5),y,(a+b)/2),brass,metal)
		end
	end
	for _, side in {-1,1} do
		local z = if side == -1 then 3 else -8
		local id = if side == -1 then "101" else "102"
		local frame = CF(w*side,0,z)*angle(0,side*math.pi/2,0)
		local door = furniture(model,frame)
		local open = side == -1 or location.Side or location.Id == "Hotel_Corridor_A"
		wall(side,-26,z-4)
		wall(side,z+4,30)
		door("Lintel",V(8,4,1),CF(0,12,0),location.Wall)
		if open then
			bedroom(model,frame,id,location,anchors)
		else
			door("Closed",V(8,10,1),CF(0,5,0),walnut,wood)
		end
		for _, x in {-4,4} do
			door("DoorFrame",V(0.34,10,1.25),CF(x,5,0),brass,metal)
		end
		parts.Label(door("Plaque",V(5,1.6,0.4),CF(0,11.3,-0.68),"171425"),id,cream)
		local artZ = if side == -1 then -8 else 3
		painting(model,CF((w-0.7)*side,6.6,artZ)*angle(0,side*math.pi/2,0),location.Carpet)
		for _, lampZ in {-20,9,20} do
			local p = make("Sconce",V(0.7,2,1),CF((w-0.88)*side,6,lampZ),cream,neon)
			parts.Light(p,11,0.55)
		end
	end
	local third = furniture(model,CF(-w+0.6,0,-17)*angle(0,-math.pi/2,0))
	third("Closed",V(6,9,0.4),CF(0,4.5,0),walnut,wood)
	parts.Label(third("Plaque",V(3,1.4,0.3),CF(0,6,-0.35),"191624"),"103",cream)
	third("Knob",V(0.4,0.5,0.5),CF(2,4,-0.45),brass,metal)
	make("Concierge",V(4,3.4,7),CF(w-2.7,1.7,12),walnut,wood)
	make("Marble",V(4.3,0.4,7.3),CF(w-2.7,3.6,12),cream,Enum.Material.Marble)
	tableLamp(make,w-2.7,3.8,10)
	parts.Label(make("Welcome",V(3.6,1.4,0.2),CF(w-2.7,2,15.55)*angle(0,math.pi,0),"16172A"),"CHECK IN",brass)
	for _, z in {0,15} do
		make("Console",V(2,2.6,4),CF(-w+1.6,1.3,z+11),walnut,wood)
		tableLamp(make,-w+1.6,2.6,z+11)
	end
end

return Interior
