local parts = require(script.Parent.Parts)
local interior = require(script.Parent.Interior)
local V, CF, angle = Vector3.new, CFrame.new, CFrame.Angles
local neon, metal, tile = Enum.Material.Neon, Enum.Material.Metal, Enum.Material.CeramicTiles
local Wing = {}

local styles = {
	Laundry = { "ПРАЧЕЧНАЯ", "A8C3C0", "57716F", "E2FAEE", 29, "прачечная" },
	Dining = { "БУФЕТ", "694737", "6E3946", "FFDAA6", 35, "буфет" },
	Storage = { "ПОДСОБКА", "666266", "494957", "F1DBA4", 28, "подсобка" },
	Backrooms = { "BACKROOMS", "A19568", "A19740", "FFF177", 49, "Backrooms, офисы" },
	Poolrooms = { "POOLROOMS", "61AFCC", "337EAC", "9FFCFF", 42, "Poolrooms, водный зал" },
	Radiation = { "RADIATION", "444E47", "3B5042", "A4FF51", 42, "радиационный отсек" },
	UpperLevel = { "2-Й ЭТАЖ", "6C4753", "55394F", "FFD7A1", 50, "2-й этаж, балкон" },
	Rift = { "RIFT", "322640", "4F315A", "F87AFF", 46, "Разлом" },
}

function Wing.Label(kind)
	return styles[kind][1]
end

local function laundry(make)
	for _, z in {10,17,24} do
		make("Washer", V(4,4.5,4.7), CF(-8.1,2.25,z), "E2ECE8", metal)
		local port = make("Drum", V(0.35,2.7,2.7), CF(-5.95,2.2,z), "344853", metal)
		port.Shape = Enum.PartType.Cylinder
		make("Status", V(0.18,0.2,0.9), CF(-5.95,4,z-0.8), "80FFD6", neon)
		make("Linen", V(3.2,0.68,3.8), CF(8,3.3,z), "EEE9C9", Enum.Material.Fabric)
	end
	make("FoldingTable", V(4.5,3,17), CF(8,1.5,17), "788E85", metal)
end

local function dining(make)
	for _, z in {10,20,30} do
		make("BistroTable", V(5,0.35,4), CF(-6.8,3,z), "DEAA75", Enum.Material.Wood)
		make("Base", V(0.7,2.8,0.7), CF(-6.8,1.4,z), "422C39", metal)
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
		make("CubicleDesk", V(6,3,3), CF(6.7*side,1.5,z+3.4), "B9A26C", Enum.Material.Wood)
		make("Monitor", V(2.6,2.1,0.65), CF(6.7*side,4.08,z+3.9), "73775C")
		make("OfficeChair", V(2.2,2.2,2.2), CF(6.7*side,1.1,z+6.6), "77654F", Enum.Material.Fabric)
	end
end

local function poolrooms(make)
	local water = make("Water", V(21,0.26,32), CF(0,0.1,24), "48BDD2", Enum.Material.Glass)
	water.Transparency = 0.53
	water.CanCollide, water.CanTouch, water.CanQuery = false, false, false
	for _, z in {11,23,35} do
		for _, x in {-7.8,7.8} do
			make("PoolColumn", V(2,15,2), CF(x,7.5,z), "AFE3ED", tile)
		end
	end
	for _, x in {-9.6,9.6} do
		make("PoolCoping", V(0.7,0.2,34), CF(x,0.17,24), "C2F6FB", tile)
	end
end

local function radiation(make)
	for _, side in {-1,1} do
		make("Bulkhead", V(4,12,2), CF(side*7.9,6,6), "738177", metal)
		make("BulkheadTrack", V(0.4,11.5,2.2), CF(side*5.8,5.75,6), "B6F45A", neon)
		for _, z in {14,24,34} do
			local drum = make("Barrel", V(4.3,3.1,3.1), CF(side*8.2,2.15,z)*angle(0,0,math.pi/2), "9BA92B", metal)
			drum.Shape = Enum.PartType.Cylinder
		end
	end
	local sign = make("HazardPlaque", V(10,2,0.6), CF(0,10.5,6), "273824", metal)
	parts.Label(sign, "☢  ЗОНА КОНТРОЛЯ", "D6FE71")
	for _, z in {14,33} do
		local pipe = make("ReactorVent", V(1,0.35,7), CF(9,1.6,z), "67FF62", neon)
		parts.Light(pipe, 17, 2.2)
	end
end

local function upperLevel(make)
	local height, steps = 10, 20
	for step = 1, steps do
		local tread = make("Tread", V(10,step*0.5,1.32), CF(0,step*0.25,4+(step-0.5)*1.3), "835F50", Enum.Material.Wood)
		tread.CanCollide = false
		tread.CanQuery = false
	end
	local slope = math.atan2(height, 26)
	local ramp = make("StairCollision", V(10,1,math.sqrt(26^2+height^2)), CF(0,height/2-0.53,17)*angle(-slope,0,0), "835F50")
	ramp.Transparency = 1
	make("Balcony", V(22,1,20), CF(0,height-0.5,40), "66414B", Enum.Material.WoodPlanks)
	for _, side in {-1,1} do
		make("Rail", V(0.5,0.45,28), CF(side*5.25,height/2+3.4,17)*angle(-slope,0,0), "E3B66C", metal)
		make("BalconyRail", V(6,3.6,0.45), CF(side*8,height+1.8,30.4), "986955", metal)
		make("Settee", V(3.8,2.5,6.5), CF(side*8,height+1.25,42), "966264", Enum.Material.Fabric)
	end
	for _, z in {5,28} do
		for _, side in {-1,1} do
			local y = (z-4)*height/26
			make("RailPost", V(0.45,3.3,0.45), CF(5.25*side,y+1.65,z), "E3B66C", metal)
		end
	end
end

local function rift(make)
	for _, z in {11,23,34} do
		local side = if z == 23 then 1 else -1
		local tilt = CF(6.7*side,12,z)*angle(0,z*0.14,math.pi+side*0.2)
		make("InvertedTable", V(5,0.5,4), tilt, "A6749A", Enum.Material.Wood)
		for _, x in {-1.9,1.9} do
			make("CeilingLeg", V(0.45,3.2,0.45), tilt*CF(x,-1.7,-1.4), "603963", Enum.Material.Wood)
		end
		make("ObliqueFrame", V(0.5,5,4), CF(side*9.7,5,z)*angle(0,0,side*0.23), "AB567F", neon)
	end
	local aperture = make("RiftAperture", V(8,10,0.3), CF(0,5.6,44), "D548C7", neon)
	aperture.Transparency = 0.31
	parts.Light(aperture, 21, 2.5)
end

local decorate = {
	Laundry = laundry, Dining = dining, Storage = storage, Backrooms = backrooms,
	Poolrooms = poolrooms, Radiation = radiation, UpperLevel = upperLevel, Rift = rift,
}

function Wing.Build(model, frame, kind, anchors)
	local style = styles[kind]
	local depth, height = style[5], if kind == "UpperLevel" then 24 else 15
	local section = Instance.new("Model")
	section.Name = kind
	section.Parent = model
	local function make(name, size, offset, color, material)
		return parts.Block(section, name, size, frame*offset, color, material)
	end
	local material = if kind == "Poolrooms" or kind == "Laundry" then tile else Enum.Material.Concrete
	make("Floor", V(22,1,depth), CF(0,-0.5,depth/2), style[2], material)
	make("Ceiling", V(22,1,depth), CF(0,height+0.5,depth/2), style[3])
	make("EndWall", V(22,height,1), CF(0,height/2,depth), style[3], material)
	for _, side in {-1,1} do
		make("SideWall", V(1,height,depth), CF(side*11,height/2,depth/2), style[3], material)
		make("EntryWall", V(6,height,1), CF(side*8,height/2,0), style[3], material)
	end
	make("HeaderWall", V(10,height-11,1), CF(0,(height+11)/2,0), style[3], material)
	for z = 8, depth-5, 11 do
		local y = if kind == "UpperLevel" then 20 else height-1
		local lamp = make("Fixture", V(6,0.3,2), CF(0,y,z), style[4], neon)
		parts.Light(lamp, 23, 1.65)
	end
	decorate[kind](make)
	local x = if kind == "Backrooms" then 3 else 0
	local y = if kind == "UpperLevel" then 10.1 else 0.1
	local z = if kind == "Backrooms" then depth-5 else depth-8
	interior.Anchor(anchors, kind, frame*CF(x,y,z)*angle(0,math.pi,0), style[6], kind)
end

return Wing
