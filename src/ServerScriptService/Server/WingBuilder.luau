local parts = require(script.Parent.Parts)
local doors = require(script.Parent.Doors)
local interior = require(script.Parent.Interior)
local V, CF, angle = Vector3.new, CFrame.new, CFrame.Angles
local neon, metal, tile = Enum.Material.Neon, Enum.Material.Metal, Enum.Material.CeramicTiles
local Wing = {}

local serviceLabels = {
	Laundry = "ПРАЧЕЧНАЯ",
	Dining = "БУФЕТ",
	Storage = "ПОДСОБКА",
}

local styles = {
	Laundry = { "A8C3C0", "57716F", "E2FAEE", 29, "прачечная" },
	Dining = { "694737", "6E3946", "FFDAA6", 35, "буфет" },
	Storage = { "666266", "494957", "F1DBA4", 28, "подсобка" },
	Backrooms = { "A19568", "A19740", "FFF177", 49, "Backrooms, офисы" },
	Poolrooms = { "61AFCC", "337EAC", "9FFCFF", 42, "Poolrooms, водный зал" },
	Radiation = { "444E47", "3B5042", "A4FF51", 42, "радиационный отсек" },
	Rift = { "322640", "4F315A", "F87AFF", 46, "Разлом" },
	Void = { "09090F", "06060C", "8274C4", 90, "Void, Бездна" },
}

function Wing.ServiceLabel(kind)
	return serviceLabels[kind]
end

local function laundry(make)
	for _, z in {10,17,24} do
		make("Washer", V(4,3.8,4), CF(-8.1,1.9,z), "E2ECE8", metal)
		local port = make("Drum", V(0.35,2.7,2.7), CF(-5.95,1.8,z), "344853", metal)
		port.Shape = Enum.PartType.Cylinder
		make("Status", V(0.18,0.2,0.9), CF(-5.95,3.5,z-0.8), "80FFD6", neon)
		make("Linen", V(3.2,0.68,3.8), CF(8,3.3,z), "EEE9C9", Enum.Material.Fabric)
	end
	make("FoldingTable", V(4.5,3,17), CF(8,1.5,17), "788E85", metal)
end

local function dining(make)
	for _, z in {10,20,30} do
		make("BistroTable", V(5,0.35,4), CF(-6.8,2.7,z), "DEAA75", Enum.Material.Wood)
		make("Base", V(0.7,2.55,0.7), CF(-6.8,1.275,z), "422C39", metal)
		for _, offset in {-3.4,3.4} do
			make("Banquette", V(4.5,1.6,2), CF(-7.1,0.8,z+offset), "9D4A55", Enum.Material.Fabric)
		end
	end
	make("Buffet", V(4,3.3,18), CF(8,1.65,14), "C18568", Enum.Material.Marble)
	for _, z in {8,14,20} do
		make("ServingTray", V(2.5,0.18,2.2), CF(7.5,3.4,z), "E9D4A4", metal)
	end
end

local function storage(make)
	for _, side in {-1,1} do
		for _, z in {8,15,22} do
			for _, y in {0.25,3,6} do
				make("Shelf", V(4,0.35,6.6), CF(side*8.4,y,z), "A39068", metal)
				make("Crate", V(3.5,2.2,3.8), CF(side*8.5,y+1.25,z), "846148", Enum.Material.WoodPlanks)
			end
			make("Upright", V(0.25,7.4,0.25), CF(side*6.45,3.7,z-3), "65544B", metal)
		end
	end
end

local function backrooms(make)
	for _, z in {14,26,38} do
		local side = if z == 26 then 1 else -1
		make("Partition", V(13,10,0.75), CF(4*side,5,z), "C9B862", Enum.Material.Fabric)
		make("CubicleDesk", V(6,2.6,3), CF(6.7*side,1.3,z+3.4), "B9A26C", Enum.Material.Wood)
		make("Monitor", V(2.6,2.1,0.65), CF(6.7*side,3.68,z+3.9), "73775C")
		make("OfficeChair", V(2.2,2.2,2.2), CF(6.7*side,1.1,z+6.6), "77654F", Enum.Material.Fabric)
	end
end

local function poolrooms(make)
	local water = make("Water", V(21,0.26,32), CF(0,0.1,24), "48BDD2", Enum.Material.Glass)
	water.Transparency = 0.53
	water.CanCollide, water.CanTouch, water.CanQuery = false, false, false
	for _, z in {11,23,35} do
		for _, x in {-7.8,7.8} do
			make("PoolColumn", V(2,10,2), CF(x,5,z), "AFE3ED", tile)
		end
	end
	for _, x in {-9.6,9.6} do
		make("PoolCoping", V(0.7,0.2,34), CF(x,0.17,24), "C2F6FB", tile)
	end
end

local function radiation(make)
	for _, side in {-1,1} do
		make("Bulkhead", V(4,10,2), CF(side*7.9,5,6), "738177", metal)
		make("BulkheadTrack", V(0.4,10,2.2), CF(side*5.8,5,6), "B6F45A", neon)
		for _, z in {14,24,34} do
			local drum = make("Barrel", V(4.3,3.1,3.1), CF(side*8.2,2.15,z)*angle(0,0,math.pi/2), "9BA92B", metal)
			drum.Shape = Enum.PartType.Cylinder
		end
	end
	local sign = make("HazardPlaque", V(10,2,0.6), CF(0,8.8,6), "273824", metal)
	parts.Label(sign, "☢  ЗОНА КОНТРОЛЯ", "D6FE71")
	for _, z in {14,33} do
		local pipe = make("ReactorVent", V(1,0.35,7), CF(9,1.6,z), "67FF62", neon)
		parts.Light(pipe, 17, 2.2)
	end
end

local function rift(make)
	for _, z in {11,23,34} do
		local side = if z == 23 then 1 else -1
		local tilt = CF(6.7*side,7,z)*angle(0,z*0.14,math.pi+side*0.2)
		make("InvertedTable", V(5,0.5,4), tilt, "A6749A", Enum.Material.Wood)
		for _, x in {-1.9,1.9} do
			make("CeilingLeg", V(0.45,3.2,0.45), tilt*CF(x,-1.7,-1.4), "603963", Enum.Material.Wood)
		end
		make("ObliqueFrame", V(0.5,5,4), CF(side*9.7,5,z)*angle(0,0,side*0.23), "AB567F", neon)
	end
	local aperture = make("RiftAperture", V(8,9,0.3), CF(0,5,44), "D548C7", neon)
	aperture.Transparency = 0.31
	parts.Light(aperture, 21, 2.5)
end

local function void(make)
	-- The shaft begins past the longest standard wing on either floor.
	local start, finish, bottom = 54, 90, -32
	local center, span = (start+finish)/2, finish-start
	make("Vestibule",V(22,0.5,start),CF(0,-0.25,start/2),"111017")
	make("Baffle",V(13,10,0.8),CF(-4.5,5,12),"08080E")
	make("Baffle",V(13,10,0.8),CF(4.5,5,24),"08080E")
	make("Abyss",V(22,1,span),CF(0,bottom-0.5,center),"050508")
	make("AbyssWall",V(22,-bottom,1),CF(0,bottom/2,start),"050508")
	make("AbyssWall",V(22,-bottom,1),CF(0,bottom/2,finish),"050508")
	for _, side in {-1,1} do
		make("AbyssWall",V(1,-bottom,span),CF(side*11,bottom/2,center),"050508")
		local rail = make("LedgeBarrier",V(0.16,10,span),CF(side*3.85,5,center),"09090F")
		rail.Transparency, rail.CanQuery = 1, false
		local edge = make("VestibuleBarrier",V(7,10,0.18),CF(side*7.5,5,start),"09090F")
		edge.Transparency, edge.CanQuery = 1, false
	end
	for i = 1,6 do
		local z = start+(i-0.5)*6
		make("FloatingTile",V(7.7,0.55,5.9),CF(0,-0.275,z),"161521")
		if i%2 == 1 then
			local trim = make("TileEdge",V(0.085,0.1,3.8),CF(-3.8,-0.02,z),"8274C4",neon)
			parts.Light(trim,10,0.75)
		end
		local shard = make("SuspendedShard",V(2.4,0.22,3),CF(7*(-1)^i,-2*i,z)*angle(0,0.35*i,0.25),"282436")
		shard.CanCollide, shard.CanTouch = false, false
	end
	local light = make("LandingStrip",V(0.11,4.2,0.15),CF(0,3.2,finish-0.6),"A291ED",neon)
	parts.Light(light,14,1.05)
	for _, offset in { CF(2.5,5,11.4), CF(-2.5,5,23.4), CF(2.5,5,45) } do
		local strip = make("VestibuleStrip",V(0.09,2.4,0.13),offset,"635486",neon)
		parts.Light(strip,13,0.8)
	end
end

local decorate = {
	Laundry = laundry, Dining = dining, Storage = storage, Backrooms = backrooms,
	Poolrooms = poolrooms, Radiation = radiation, Rift = rift, Void = void,
}

function Wing.Build(model, frame, kind, anchors, door)
	local style = styles[kind]
	local depth, height = style[4], 10
	local section = Instance.new("Model")
	section.Name = kind
	section.Parent = model
	local function make(name, size, offset, color, material)
		return parts.Block(section, name, size, frame*offset, color, material)
	end
	local material = if kind == "Poolrooms" or kind == "Laundry" then tile else Enum.Material.Concrete
	if kind ~= "Void" then
		make("Floor", V(22,0.5,depth), CF(0,-0.25,depth/2), style[1], material)
	end
	make("Ceiling", V(22,0.5,depth), CF(0,height+0.25,depth/2), style[2])
	make("EndWall", V(22,height,1), CF(0,height/2,depth), style[2], material)
	for _, side in {-1,1} do
		make("SideWall", V(1,height,depth), CF(side*11,height/2,depth/2), style[2], material)
	end
	for z = 8, (if kind == "Void" then 0 else depth-5), 11 do
		local y = height-0.45
		local lamp = make("Fixture", V(6,0.3,2), CF(0,y,z), style[3], neon)
		parts.Light(lamp, 23, 1.65)
	end
	decorate[kind](make)
	local x = if kind == "Backrooms" then 3 else 0
	local y = 0.1
	local z = if kind == "Backrooms" then depth-5 else depth-8
	local anchor = interior.Anchor(anchors,kind,frame*CF(x,y,z)*angle(0,math.pi,0),style[5],kind)
	if not Wing.ServiceLabel(kind) then
		local number = door.Threshold.ProximityPrompt.ObjectText
		anchor:SetAttribute("PublicZone","номер "..number)
		anchor:SetAttribute("RevealDoor",door.Name)
		doors.RevealLights(door,section)
	end
end

return Wing
