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
	Laundry = {Width=22, Depth=29, Floor="94AAA7", Wall="526967", Lamp="B9CEC7", Zone="прачечная"},
	Dining = {Width=30, Depth=44, Floor="674737", Wall="5A3540", Lamp="D3B187", Zone="буфет"},
	Storage = {Width=22, Depth=28, Floor="666266", Wall="494957", Lamp="C6BA9B", Zone="подсобка"},
	Backrooms = {Width=50, Depth=62, Floor="948761", Wall="837847", Lamp="D0C88D", Zone="Backrooms, офисы"},
	Poolrooms = {Width=46, Depth=60, Floor="679DA9", Wall="537F91", Lamp="AACDD1", Zone="Poolrooms, водный зал"},
	Radiation = {Width=22, Depth=42, Floor="444E47", Wall="3B5042", Lamp="BBC99B", Zone="радиационный отсек"},
	Rift = {Width=22, Depth=46, Floor="322640", Wall="4F315A", Lamp="B193C0", Zone="Разлом"},
	Void = {Width=22, Depth=102, Floor="09090F", Wall="06060C", Zone="Void, Бездна"},
}

local function wallMaterial(kind)
	return if kind == "Poolrooms" or kind == "Laundry" then tile else Enum.Material.Concrete
end

function Wing.Width(kind)
	return styles[kind].Width
end

function Wing.ServiceLabel(kind)
	return serviceLabels[kind]
end

function Wing.WallStyle(kind)
	local style = styles[kind]
	if not style then return nil end
	return { Color = style.Wall, Material = wallMaterial(kind) }
end

local function laundry(make)
	for _, z in {10,17,24} do
		make("Washer", V(4,3.8,4), CF(-8.1,1.9,z), "E2ECE8", metal)
		local port = make("Drum", V(0.35,2.7,2.7), CF(-5.95,1.8,z), "344853", metal)
		port.Shape = Enum.PartType.Cylinder
		make("Status", V(0.18,0.2,0.9), CF(-5.95,3.5,z-0.8), "79A99A", metal)
		make("Linen", V(3.2,0.68,3.8), CF(8,3.3,z), "EEE9C9", Enum.Material.Fabric)
	end
	make("FoldingTable", V(4.5,3,17), CF(8,1.5,17), "788E85", metal)
end

local function dining(make, anchor)
	local function tableSet(x,z)
		make("BistroTable", V(4.6,0.3,3.8), CF(x,2.7,z), "AC7951", Enum.Material.Wood)
		make("Base", V(0.7,2.55,0.7), CF(x,1.275,z), "422C39", metal)
		for _, offset in {-3,3} do
			make("Banquette", V(4.5,1.6,1.7), CF(x,0.8,z+offset), "78414D", Enum.Material.Fabric)
		end
	end
	local function column(x,z)
		make("DiningColumn", V(2.6,10,2.6), CF(x,5,z), "795840", Enum.Material.Marble)
		make("ColumnPlinth", V(3,0.65,3), CF(x,0.325,z), "5D4231", Enum.Material.Marble)
		make("ColumnCapital", V(3,0.5,3), CF(x,9.75,z), "5D4231", Enum.Material.Marble)
	end
	make("DiningRunner", V(4.6,0.06,39), CF(0,0.03,22), "6B2A38", Enum.Material.Fabric)
	for _, z in {7,17,27,37} do tableSet(-10.8,z) end
	for _, z in {29,39} do tableSet(10.8,z) end
	for _, z in {12,32} do column(-4.3,z) end
	for _, z in {20,32} do column(4.3,z) end
	-- Front-right buffet serving line with a clean 3.7-stud staff aisle behind it.
	make("Buffet", V(2.8,3.15,11.3), CF(9.4,1.575,10.15), "B98969", Enum.Material.Marble)
	make("BuffetBase", V(2.9,0.45,11.4), CF(9.4,0.225,10.15), "573A30", Enum.Material.Wood)
	for _, z in {6.5,10.15,13.8} do
		make("ServingTray", V(2,0.22,2.2), CF(9.4,3.26,z), "C0AE8A", metal)
	end
	for _, z in {5.2,15.1} do
		make("BuffetPost", V(0.18,1.5,0.18), CF(9.4,3.9,z), "BD9765", metal)
	end
	local canopy = make("BuffetCanopy", V(2.2,0.12,10.4), CF(9.4,4.65,10.15), "D9E3E6", Enum.Material.Glass)
	canopy.Transparency, canopy.CanCollide = 0.55, false
	-- Half-height wood and glazed partition connecting the right column cleanly to the wall.
	make("DiningDivider", V(8.9,3.4,1), CF(10.05,1.7,20), "573A30", Enum.Material.Wood)
	make("DividerCap", V(9,0.25,1.2), CF(10.05,3.525,20), "B98969", Enum.Material.Marble)
	local glass = make("DividerGlass", V(8.7,3.55,0.16), CF(10.05,5.425,20), "D8C8B4", Enum.Material.Glass)
	glass.Transparency = 0.52
	make("DividerHeader", V(8.9,0.45,0.6), CF(10.05,7.425,20), "573A30", Enum.Material.Wood)
	for _, x in {7.8,10.05,12.3} do
		make("DividerMullion", V(0.28,3.6,0.36), CF(x,5.425,20), "573A30", Enum.Material.Wood)
	end
	make("Sideboard", V(8,3,2), CF(0,1.5,42.3), "573A30", Enum.Material.Wood)
	make("SideboardTop", V(8.3,0.25,2.2), CF(0,3.125,42.3), "B98969", Enum.Material.Marble)
	anchor("Dining",0,0,38.5,"буфет, у дальней стены")
	anchor("Dining_Screen",8.5,0,22.9,"буфет, за перегородкой")
	anchor("Dining_Bar",12.6,0,10.2,"буфет, за раздаточной стойкой")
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

local function backrooms(make, anchor)
	local function partition(x,z,w,d)
		make("Partition",V(w,10,d),CF(x,5,z),"AC9C60",Enum.Material.Fabric)
		make("Skirting",V(w+0.06,0.45,d+0.06),CF(x,0.225,z),"635939",Enum.Material.Wood)
	end
	-- Offset L, T and L walls leave two approaches to the middle junction.
	partition(-4.5,12,23,0.8)
	partition(7,16.5,0.8,9)
	partition(9,31,31,0.8)
	partition(-6.5,31,0.8,18)
	partition(-9,49,31,0.8)
	partition(6.5,45.5,0.8,7)
	for _, desk in {{-21,19},{-21,29},{20,38},{20,48},{-19,58},{-9,58}} do
		local x,z = desk[1],desk[2]
		make("CubicleDesk",V(5.5,2.6,2.6),CF(x,1.3,z),"93815A",Enum.Material.Wood)
		make("Monitor",V(2.4,1.8,0.55),CF(x,3.5,z+0.45),"47483F")
		make("OfficeChair",V(2,1.75,2),CF(x,0.875,z-2.6),"675E4B",Enum.Material.Fabric)
		make("CubicleScreen",V(6,5.6,0.4),CF(x,2.8,z+1.6),"948B65",Enum.Material.Fabric)
	end
	anchor("Backrooms",-1,0,55,"Backrooms, дальний офис")
	anchor("Backrooms_Elbow",1,0,18,"Backrooms, за первым поворотом")
	anchor("Backrooms_Junction",-13,0,34,"Backrooms, за Т-образной стеной")
	anchor("Backrooms_Cubicles",14,0,39,"Backrooms, у офисных столов")
end

local basinDrop = 2.7
local function poolrooms(make, anchor, style)
	local width, depth = style.Width, style.Depth
	local deck, run = 10, 8
	local bottom = -basinDrop
	-- A single solid slab extends under the deck and every stair.
	make("BasinFloor",V(width,0.7,depth),CF(0,bottom-0.35,depth/2),style.Floor,tile)
	make("Deck",V(width,basinDrop,deck),CF(0,bottom/2,deck/2), "A2BFC2",tile)
	for i = 1,6 do
		local h = basinDrop*(1-(i-0.5)/6)
		local step = make("PoolStep",V(width-1,h,run/6),CF(0,bottom+h/2,deck+(i-0.5)*run/6),"91B7B9",tile)
		step.CanCollide, step.CanTouch, step.CanQuery = false,false,false
	end
	local slope = math.atan2(basinDrop,run)
	local ramp = make("PoolRamp",V(width-1,0.4,math.sqrt(run^2+basinDrop^2)),
		CF(0,bottom/2-0.2/math.cos(slope),deck+run/2)*angle(slope,0,0),style.Floor)
	ramp.Transparency = 1
	local surface = make("Water",V(width-1,0.12,depth-deck-0.5),
		CF(0,-0.16,(depth+deck-0.5)/2),"429AA7",Enum.Material.SmoothPlastic)
	surface.Transparency, surface.Reflectance = 0.46, 0.09
	surface.CanCollide, surface.CanTouch, surface.CanQuery = false,false,false
	for _, z in {21,37,53} do
		for _, x in {-16,16} do
			make("PoolColumn",V(3,10+basinDrop,3),CF(x,(10+bottom)/2,z),"A4BFC0",tile)
			local lamp = make("PoolLight",V(0.15,0.38,1.5),CF(x*0.9,-1.45,z),"72B6BE",Enum.Material.Glass)
			parts.Light(lamp,15,0.75)
		end
	end
	make("PoolScreen",V(25,10+basinDrop,1),CF(-10,(10+bottom)/2,27),"709BA4",tile)
	make("PoolReturn",V(1,10+basinDrop,6),CF(2,(10+bottom)/2,30.5),"709BA4",tile)
	make("PoolScreen",V(25,10+basinDrop,1),CF(10,(10+bottom)/2,44),"709BA4",tile)
	anchor("Poolrooms",0,bottom,53,"Poolrooms, дальний край бассейна")
	anchor("Poolrooms_Turn",-6,bottom,34,"Poolrooms, за углом в воде")
	anchor("Poolrooms_Column",16,bottom,32,"Poolrooms, за колонной")
	anchor("Poolrooms_Deep",9,bottom,50,"Poolrooms, в глубине за стеной")
end

local function radiation(make)
	for _, side in {-1,1} do
		make("Bulkhead", V(4,10,2), CF(side*7.9,5,6), "738177", metal)
		make("BulkheadTrack", V(0.4,10,2.2), CF(side*5.8,5,6), "9AAC77", metal)
		for _, z in {14,24,34} do
			local drum = make("Barrel", V(4.3,3.1,3.1), CF(side*8.2,2.15,z)*angle(0,0,math.pi/2), "9BA92B", metal)
			drum.Shape = Enum.PartType.Cylinder
		end
	end
	local sign = make("HazardPlaque", V(10,2,0.6), CF(0,8.8,6), "273824", metal)
	parts.Label(sign, "☢  ЗОНА КОНТРОЛЯ", "D6FE71")
	for _, z in {14,33} do
		local pipe = make("ReactorVent", V(1,0.35,7), CF(9,1.6,z), "8EB087", Enum.Material.Glass)
		parts.Light(pipe, 14, 0.6)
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
	parts.Light(aperture, 18, 1.15)
end

local function void(make)
	-- The shaft begins past the longest standard wing on either floor.
	local start, finish, bottom = 66, 102, -32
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

function Wing.Build(model, frame, kind, anchors, door, level)
	local style = styles[kind]
	local width, depth = style.Width, style.Depth
	local section = Instance.new("Model")
	section.Name = kind
	section.Parent = model
	local function make(name, size, offset, color, material)
		local p = parts.Block(section, name, size, frame*offset, color, material)
		p:SetAttribute("SegmentTag", "Wing:" .. kind)
		return p
	end
	local disguised = not Wing.ServiceLabel(kind)
	local function anchor(name,x,y,z,zone)
		local marker = interior.Anchor(anchors,name,frame*CF(x,y+0.1,z)*angle(0,math.pi,0),zone,kind,kind)
		marker:SetAttribute("Level",level)
		if disguised then
			marker:SetAttribute("PublicZone","номер "..door.Threshold.ProximityPrompt.ObjectText)
			marker:SetAttribute("RevealDoor",door.Name)
		end
	end

	local material = wallMaterial(kind)
	local bottom = if kind == "Poolrooms" then -basinDrop else 0
	if kind ~= "Void" and kind ~= "Poolrooms" then
		make("Floor",V(width,0.5,depth),CF(0,-0.25,depth/2),style.Floor,material)
	end
	make("Ceiling",V(width,0.5,depth),CF(0,10.25,depth/2),style.Wall)
	make("EndWall",V(width,10-bottom,1),CF(0,5+bottom/2,depth),style.Wall,material)
	for _, side in {-1,1} do
		make("SideWall",V(1,10-bottom,depth-0.5),CF(side*width/2,5+bottom/2,depth/2+0.25),style.Wall,material)
	end
	if style.Lamp then
		local rows = if width >= 40 then {-12,12} elseif width >= 30 then {-7,7} else {0}
		for _, x in rows do
			for z = 7, depth-3, 15 do
				local lamp = make("Fixture",V(3.6,0.2,1.2),CF(x,9.75,z),style.Lamp,neon)
				parts.Light(lamp,22,0.95)
			end
		end
	end
	decorate[kind](make,anchor,style)
	if kind ~= "Backrooms" and kind ~= "Poolrooms" and kind ~= "Dining" then
		anchor(kind,0,0,depth-8,style.Zone)
	end
	if disguised then doors.RevealLights(door,section) end
end

return Wing
