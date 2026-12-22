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
	Laundry = {Width=20, Depth=24, Floor="94AAA7", Wall="526967", Lamp="B9CEC7", Zone="прачечная"},
	Dining = {Width=30, Depth=44, Floor="674737", Wall="5A3540", Lamp="D3B187", Zone="буфет"},
	Storage = {Width=14, Depth=16, Floor="666266", Wall="494957", Lamp="C6BA9B", Zone="подсобка"},
	Backrooms = {Width=50, Depth=62, Floor="948761", Wall="837847", Lamp="D0C88D", Zone="Backrooms, офисы"},
	Poolrooms = {Width=46, Depth=60, Floor="679DA9", Wall="537F91", Lamp="AACDD1", Zone="Poolrooms, водный зал"},
	Radiation = {Width=22, Depth=42, Floor="444E47", Wall="3B5042", Lamp="BBC99B", Zone="радиационный отсек"},
	Rift = {Width=22, Depth=46, Floor="322640", Wall="4F315A", Lamp="B193C0", Zone="Разлом"},
	Void = {Width=22, Depth=102, Floor="09090F", Wall="06060C", Zone="Void, Бездна"},
}

Wing.Sizes = {}
for k, st in styles do
	Wing.Sizes[k] = { Width = st.Width, Depth = st.Depth }
end

local function wallMaterial(kind)
	return if kind == "Poolrooms" or kind == "Laundry" then tile else Enum.Material.Concrete
end

function Wing.Width(kind)
	return styles[kind].Width
end

function Wing.Depth(kind)
	return styles[kind].Depth
end

function Wing.Size(kind)
	local style = styles[kind]
	return style.Width, style.Depth
end

function Wing.ServiceLabel(kind)
	return serviceLabels[kind]
end

function Wing.WallStyle(kind)
	local style = styles[kind]
	if not style then return nil end
	return { Color = style.Wall, Material = wallMaterial(kind) }
end

local function laundry(make, anchor)
	for _, z in { 7.5, 13.5, 19.5 } do
		make("Washer", V(3.8, 3.8, 3.8), CF(-7.3, 1.9, z), "E2ECE8", metal)
		local port = make("Drum", V(0.35, 2.6, 2.6), CF(-5.25, 1.8, z), "344853", metal)
		port.Shape = Enum.PartType.Cylinder
		make("Status", V(0.18, 0.2, 0.85), CF(-5.25, 3.48, z - 0.8), "79A99A", metal)
		make("Linen", V(3.0, 0.65, 3.6), CF(7.2, 3.3, z), "EEE9C9", Enum.Material.Fabric)
	end
	make("FoldingTable", V(4.0, 3.0, 15.5), CF(7.2, 1.5, 13.5), "788E85", metal)
	anchor("Laundry_Washer", -5.3, 1.8, 7.5, "WasherDrum", "Tiny", false, "WasherDrum", true)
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
	anchor("Dining",0,0,38.5,"буфет, у дальней стены","Large",true)
	anchor("Dining_Screen",8.5,0,22.9,"буфет, за перегородкой","Medium",false)
	anchor("Dining_Bar",12.6,0,10.2,"буфет, за раздаточной стойкой","Medium",false)
end

local function storage(make)
	for _, side in { -1, 1 } do
		for _, z in { 5.5, 11.5 } do
			for _, y in { 0.25, 3, 6 } do
				make("Shelf", V(2.8, 0.32, 5.2), CF(side * 4.8, y, z), "A39068", metal)
				make("Crate", V(2.4, 2.0, 3.0), CF(side * 4.9, y + 1.15, z), "846148", Enum.Material.WoodPlanks)
			end
			make("Upright", V(0.22, 7.2, 0.22), CF(side * 3.4, 3.6, z - 2.4), "65544B", metal)
		end
	end
end

local function subtractInterval(a, b, blockers)
	local segs = { { a, b } }
	for _, blk in blockers do
		local nextSegs = {}
		for _, s in segs do
			local sa, sb = s[1], s[2]
			if blk[2] <= sa + 1e-4 or blk[1] >= sb - 1e-4 then
				table.insert(nextSegs, s)
			else
				if blk[1] > sa + 1e-4 then table.insert(nextSegs, { sa, blk[1] }) end
				if blk[2] < sb - 1e-4 then table.insert(nextSegs, { blk[2], sb }) end
			end
		end
		segs = nextSegs
	end
	return segs
end

local function coversPoint(rects, x, z)
	for _, r in rects do
		if x > r[1] + 1e-4 and x < r[2] - 1e-4 and z > r[3] + 1e-4 and z < r[4] - 1e-4 then
			return true
		end
	end
	return false
end

local function buildShell(make, rects, style, mat, bottom, emitFloor, fixtures)
	local wallH = 10 - bottom
	local wallY = (10 + bottom) * 0.5
	local placedCorners = {}
	local function addCorner(cx, cz)
		local key = string.format("%.2f,%.2f", cx, cz)
		if placedCorners[key] then return end
		placedCorners[key] = true
		make("CornerWall", V(1, wallH, 1), CF(cx, wallY, cz), style.Wall, mat)
	end

	for _, r in rects do
		local x0, x1, z0, z1 = r[1], r[2], r[3], r[4]
		local cx, w = (x0 + x1) * 0.5, x1 - x0
		local zSpan0 = if z0 <= 0.51 then 0.0 else z0
		local czSpan, dSpan = (zSpan0 + z1) * 0.5, z1 - zSpan0
		if emitFloor then
			make("Floor", V(w, 0.5, dSpan), CF(cx, -0.25, czSpan), style.Floor, mat)
		end
		make("Ceiling", V(w, 0.5, dSpan), CF(cx, 10.25, czSpan), style.Wall)

		local bW, bE, bS, bN = {}, {}, {}, {}
		for _, o in rects do
			if o == r then continue end
			if math.abs(o[2] - x0) < 1e-3 and o[4] > z0 and o[3] < z1 then
				table.insert(bW, { math.max(z0, o[3]), math.min(z1, o[4]) })
			end
			if math.abs(o[1] - x1) < 1e-3 and o[4] > z0 and o[3] < z1 then
				table.insert(bE, { math.max(z0, o[3]), math.min(z1, o[4]) })
			end
			if math.abs(o[4] - z0) < 1e-3 and o[2] > x0 and o[1] < x1 then
				table.insert(bS, { math.max(x0, o[1]), math.min(x1, o[2]) })
			end
			if math.abs(o[3] - z1) < 1e-3 and o[2] > x0 and o[1] < x1 then
				table.insert(bN, { math.max(x0, o[1]), math.min(x1, o[2]) })
			end
		end

		for _, s in subtractInterval(z0, z1, bW) do
			local len = s[2] - s[1]
			if len > 0.05 then
				make("SideWall", V(1, wallH, len), CF(x0 - 0.5, wallY, (s[1] + s[2]) * 0.5), style.Wall, mat)
			end
		end
		for _, s in subtractInterval(z0, z1, bE) do
			local len = s[2] - s[1]
			if len > 0.05 then
				make("SideWall", V(1, wallH, len), CF(x1 + 0.5, wallY, (s[1] + s[2]) * 0.5), style.Wall, mat)
			end
		end
		if z0 > 0.51 then
			for _, s in subtractInterval(x0, x1, bS) do
				local a, b = s[1], s[2]
				if coversPoint(rects, a - 0.5, z0 - 0.5) then a += 1 end
				if coversPoint(rects, b + 0.5, z0 - 0.5) then b -= 1 end
				local len = b - a
				if len > 0.05 then
					make("EndWall", V(len, wallH, 1), CF((a + b) * 0.5, wallY, z0 - 0.5), style.Wall, mat)
				end
			end
		end
		for _, s in subtractInterval(x0, x1, bN) do
			local a, b = s[1], s[2]
			if coversPoint(rects, a - 0.5, z1 + 0.5) then a += 1 end
			if coversPoint(rects, b + 0.5, z1 + 0.5) then b -= 1 end
			local len = b - a
			if len > 0.05 then
				make("EndWall", V(len, wallH, 1), CF((a + b) * 0.5, wallY, z1 + 0.5), style.Wall, mat)
			end
		end

		if not coversPoint(rects, x0 - 0.5, z1 + 0.5) and not coversPoint(rects, x0 - 0.5, z1 - 0.5) and not coversPoint(rects, x0 + 0.5, z1 + 0.5) then
			addCorner(x0 - 0.5, z1 + 0.5)
		end
		if not coversPoint(rects, x1 + 0.5, z1 + 0.5) and not coversPoint(rects, x1 + 0.5, z1 - 0.5) and not coversPoint(rects, x1 - 0.5, z1 + 0.5) then
			addCorner(x1 + 0.5, z1 + 0.5)
		end
		if z0 > 0.51 then
			if not coversPoint(rects, x0 - 0.5, z0 - 0.5) and not coversPoint(rects, x0 - 0.5, z0 + 0.5) and not coversPoint(rects, x0 + 0.5, z0 - 0.5) then
				addCorner(x0 - 0.5, z0 - 0.5)
			end
			if not coversPoint(rects, x1 + 0.5, z0 - 0.5) and not coversPoint(rects, x1 + 0.5, z0 + 0.5) and not coversPoint(rects, x1 - 0.5, z0 - 0.5) then
				addCorner(x1 + 0.5, z0 - 0.5)
			end
		end
	end

	if fixtures and style.Lamp then
		for _, lp in fixtures do
			local lamp = make("Fixture", V(3.6, 0.2, 1.2), CF(lp[1], 9.75, lp[2]), style.Lamp, neon)
			parts.Light(lamp, 24, 0.95)
		end
	end
end

local BACKROOMS_VARIANTS = {
	{
		Name = "L_Maze",
		Rects = {
			{ -13, 13, 0.5, 24 },
			{ 13, 24.5, 8, 22 },
			{ -24.5, 24.5, 24, 42 },
			{ -24.5, 6, 42, 61.5 },
			{ 6, 18, 42, 54 },
		},
		Partitions = {
			-- Entrance baffle blocking doorway LOS (side passages = 7.0 studs each).
			{ 0, 9.2, 12.0, 2.0 },
			{ -9.0, 17.8, 8.0, 1.8 },
			-- Mid labyrinth weaving corridors (varied 1.6-2.6 stud structural walls).
			{ -14.0, 29.5, 2.2, 11.0 },
			{ -5.5, 36.5, 1.6, 11.0 },
			{ 4.2, 29.5, 2.6, 11.0 },
			{ 13.0, 36.5, 1.8, 11.0 },
			-- Far labyrinth split + north office nook.
			{ -16.5, 48.0, 2.0, 12.0 },
			{ -7.8, 55.5, 2.4, 12.0 },
		},
		Pillars = {
			{ -23.3, 25.2, 2.4 },
			{ 23.3, 40.8, 2.4 },
			{ -23.5, 43.0, 2.0 },
		},
		-- Overhead archway lintels spanning y = 8..10 (8.0 headroom preserved).
		ArchHeaders = {
			{ -9.5, 9.2, 7.0, 1.4 },
			{ 9.5, 9.2, 7.0, 1.4 },
			{ 13.0, 15.0, 1.4, 14.0 },
			{ 0.65, 42.0, 10.7, 1.4 },
			{ 6.0, 48.0, 1.4, 12.0 },
		},
		-- { x, z, rotY }: local +Z faces the wall/partition, local -Z faces open room (chair side).
		Desks = {
			{ 19.2, 20.7, 0 },
			{ 23.2, 34.5, math.pi / 2 },
			{ -23.2, 57.5, -math.pi / 2 },
			{ 16.7, 48.0, math.pi / 2 },
			{ -12.2, 60.2, 0 },
		},
		Fixtures = {
			{ -9.0, 5.0 }, { 9.0, 5.0 }, { 8.5, 15.0 }, { 19.0, 14.5 }, { 4.0, 20.5 },
			{ -19.5, 29.0 }, { -19.5, 38.0 }, { -9.8, 32.0 }, { -0.9, 31.0 }, { -0.9, 39.0 },
			{ 9.2, 28.5 }, { 9.2, 38.0 }, { 18.5, 31.0 },
			{ -20.5, 48.0 }, { -12.2, 48.0 }, { -12.2, 55.0 }, { 0, 48.0 }, { 0, 56.0 }, { 11.5, 48.0 },
		},
		Anchors = {
			{ "Backrooms", 0, 0, 54.0, "Backrooms, дальний офис" },
			{ "Backrooms_Elbow", -5.0, 0, 14.2, "Backrooms, за первым поворотом" },
			{ "Backrooms_Junction", -19.5, 0, 34.0, "Backrooms, за Т-образной стеной" },
			{ "Backrooms_Cubicles", 9.5, 0, 29.5, "Backrooms, у офисных столов" },
		},
	},
	{
		Name = "T_Cross",
		Rects = {
			{ -12.5, 12.5, 0.5, 24 },
			{ -20.5, -12.5, 10, 22 },
			{ -24.5, 24.5, 24, 48 },
			{ -16, 16, 48, 61.5 },
		},
		Partitions = {
			-- Entrance baffle blocking doorway LOS (side passages = 7.0 studs each).
			{ 0, 9.0, 11.0, 2.0 },
			{ 8.0, 17.5, 9.0, 1.8 },
			-- Cross-hall alternating labyrinth lanes (passages >= 6.5 studs).
			{ -16.5, 31.8, 2.2, 15.6 },
			{ -8.0, 40.2, 1.4, 15.6 },
			{ 0.0, 36.0, 2.8, 10.0 },
			{ 8.8, 31.8, 1.4, 15.6 },
			{ 16.9, 40.2, 1.8, 15.6 },
			-- Far north twin office split.
			{ 0, 56.5, 2.0, 10.0 },
		},
		Pillars = {
			{ -14.8, 49.2, 2.4 },
			{ 14.8, 49.2, 2.4 },
		},
		ArchHeaders = {
			{ -9.0, 9.0, 7.0, 1.4 },
			{ 9.0, 9.0, 7.0, 1.4 },
			{ -12.5, 16.0, 1.4, 12.0 },
			{ 0.0, 48.0, 14.6, 1.4 },
		},
		Desks = {
			{ -19.2, 16.0, -math.pi / 2 },
			{ -23.2, 43.0, -math.pi / 2 },
			{ 23.2, 29.0, math.pi / 2 },
			{ -14.7, 56.5, -math.pi / 2 },
			{ 14.7, 56.5, math.pi / 2 },
		},
		Fixtures = {
			{ -6.0, 5.0 }, { 6.0, 5.0 }, { -5.5, 15.5 }, { 0.0, 21.0 }, { -16.0, 16.0 },
			{ -20.5, 30.0 }, { -20.5, 42.0 }, { -12.2, 31.0 }, { -12.2, 42.0 },
			{ -4.3, 28.0 }, { -4.3, 44.0 }, { 4.5, 28.0 }, { 4.5, 44.0 },
			{ 12.5, 31.0 }, { 12.5, 42.0 }, { 20.8, 30.0 }, { 20.8, 42.0 },
			{ -7.5, 55.0 }, { 7.5, 55.0 },
		},
		Anchors = {
			{ "Backrooms", -5.5, 0, 56.0, "Backrooms, дальний офис" },
			{ "Backrooms_Elbow", -4.8, 0, 14.0, "Backrooms, за первым поворотом" },
			{ "Backrooms_Junction", -12.0, 0, 32.0, "Backrooms, за Т-образной стеной" },
			{ "Backrooms_Cubicles", 12.8, 0, 36.0, "Backrooms, у офисных столов" },
		},
	},
	{
		Name = "U_Loop",
		Rects = {
			{ -20, 20, 0.5, 16 },
			{ -24.5, -7, 16, 42 },
			{ 7, 24.5, 16, 42 },
			{ -24.5, 24.5, 42, 61.5 },
		},
		Partitions = {
			-- Wide foyer baffle blocking all doorway LOS (side passages = 13.5 studs each).
			{ 0, 8.5, 13.0, 2.0 },
			-- West zigzag wing (passages = 7.5 studs).
			{ -19.5, 24.5, 10.0, 2.0 },
			{ -12.0, 33.5, 10.0, 1.8 },
			-- East zigzag wing (mirrored).
			{ 19.5, 24.5, 10.0, 2.0 },
			{ 12.0, 33.5, 10.0, 1.8 },
			-- Far north bar with twin side cubicles and thick central baffle.
			{ 0, 50.5, 14.0, 2.4 },
			{ -14.5, 56.5, 1.8, 10.0 },
			{ 14.5, 56.5, 1.8, 10.0 },
		},
		Pillars = {
			{ -19.0, 1.5, 2.0 },
			{ 19.0, 1.5, 2.0 },
			{ -23.3, 43.2, 2.4 },
			{ 23.3, 43.2, 2.4 },
		},
		ArchHeaders = {
			{ -13.25, 8.5, 13.5, 1.4 },
			{ 13.25, 8.5, 13.5, 1.4 },
			{ -13.5, 16.0, 13.0, 1.4 },
			{ 13.5, 16.0, 13.0, 1.4 },
			{ -10.3, 50.5, 6.6, 1.4 },
			{ 10.3, 50.5, 6.6, 1.4 },
		},
		Desks = {
			{ -23.2, 20.0, -math.pi / 2 },
			{ 23.2, 20.0, math.pi / 2 },
			{ -23.2, 56.5, -math.pi / 2 },
			{ 23.2, 56.5, math.pi / 2 },
			{ 0, 60.2, 0 },
		},
		Fixtures = {
			{ -14.5, 12.5 }, { 0, 4.5 }, { 0, 12.8 }, { 14.5, 12.5 },
			{ -11.0, 20.5 }, { -19.5, 29.0 }, { -11.0, 38.0 },
			{ 11.0, 20.5 }, { 19.5, 29.0 }, { 11.0, 38.0 },
			{ -18.5, 46.5 }, { 0, 46.0 }, { 18.5, 46.5 },
			{ -19.0, 56.5 }, { 0, 55.5 }, { 19.0, 56.5 },
		},
		Anchors = {
			{ "Backrooms", 0, 0, 54.5, "Backrooms, дальний офис" },
			{ "Backrooms_Elbow", 6.0, 0, 12.5, "Backrooms, за первым поворотом" },
			{ "Backrooms_Junction", -15.5, 0, 29.0, "Backrooms, за Т-образной стеной" },
			{ "Backrooms_Cubicles", 15.5, 0, 29.0, "Backrooms, у офисных столов" },
		},
	},
	{
		Name = "Alcove_Hall",
		Rects = {
			{ -13.5, 13.5, 0.5, 14 },
			{ -24.5, 6, 14, 28 },
			{ 6, 22, 14, 28 },
			{ -6, 24.5, 28, 42 },
			{ -24.5, -6, 30, 46 },
			{ -6, 14, 42, 49 },
			{ -18, 18, 49, 61.5 },
		},
		Partitions = {
			-- Entrance baffle blocking doorway LOS (side passages = 7.0 studs each).
			{ 0, 7.6, 13.0, 2.0 },
			-- First staggered hall (passages >= 7.0 studs).
			{ -12.0, 17.5, 2.0, 7.0 },
			{ 2.0, 17.5, 2.4, 7.0 },
			{ 12.0, 24.5, 1.6, 7.0 },
			-- Mid east weaving corridor.
			{ 4.0, 31.5, 2.0, 7.0 },
			{ 14.0, 38.5, 2.2, 7.0 },
			-- Mid west office divider.
			{ -15.0, 34.0, 1.6, 8.0 },
			-- Far north recessed twin-office split.
			{ 0.0, 58.8, 2.6, 5.4 },
		},
		Pillars = {
			{ -12.5, 1.5, 2.0 },
			{ 12.5, 1.5, 2.0 },
			{ -16.8, 50.2, 2.4 },
			{ 16.8, 50.2, 2.4 },
		},
		ArchHeaders = {
			{ -10.0, 7.6, 7.0, 1.4 },
			{ 10.0, 7.6, 7.0, 1.4 },
			{ 0.0, 28.0, 12.0, 1.4 },
			{ 4.0, 49.0, 20.0, 1.4 },
		},
		Desks = {
			{ -23.2, 21.0, -math.pi / 2 },
			{ 20.7, 21.0, math.pi / 2 },
			{ -23.2, 41.0, -math.pi / 2 },
			{ 23.2, 34.0, math.pi / 2 },
			{ -16.7, 56.5, -math.pi / 2 },
			{ 16.7, 56.5, math.pi / 2 },
		},
		Fixtures = {
			{ -8.0, 4.5 }, { 8.0, 4.5 }, { -18.0, 21.0 }, { -5.0, 21.0 }, { 7.0, 21.0 }, { 16.5, 21.0 },
			{ -19.5, 36.0 }, { -10.5, 41.0 }, { -1.0, 35.0 }, { 9.0, 35.0 }, { 19.5, 35.0 },
			{ 4.0, 45.5 }, { -10.0, 54.5 }, { 10.0, 54.5 },
		},
		Anchors = {
			{ "Backrooms", -8.0, 0, 55.0, "Backrooms, дальний офис" },
			{ "Backrooms_Elbow", -6.0, 0, 21.0, "Backrooms, за первым поворотом" },
			{ "Backrooms_Junction", 9.0, 0, 35.0, "Backrooms, за Т-образной стеной" },
			{ "Backrooms_Cubicles", -15.0, 0, 42.0, "Backrooms, у офисных столов" },
		},
	},
}

local function computerStation(make, x, z, rotY)
	local sf = CF(x, 0, z) * angle(0, rotY or 0, 0)
	-- Desktop, legs, modesty panel, and drawer pedestal tucked flush against wall (+Z).
	make("CubicleDesk", V(5.2, 0.22, 2.4), sf * CF(0, 2.55, 0), "93815A", Enum.Material.Wood)
	make("DeskSideL", V(0.22, 2.44, 2.3), sf * CF(-2.45, 1.22, 0), "7A6A4A", Enum.Material.Wood)
	make("DeskSideR", V(0.22, 2.44, 2.3), sf * CF(2.45, 1.22, 0), "7A6A4A", Enum.Material.Wood)
	make("DeskBack", V(4.9, 1.8, 0.16), sf * CF(0, 1.54, 1.1), "7A6A4A", Enum.Material.Wood)
	make("DeskPedestal", V(1.2, 2.3, 2.1), sf * CF(1.82, 1.15, 0.05), "80714F", Enum.Material.Wood)
	-- Retro CRT monitor with dim greenish terminal glass (no harsh neon).
	make("MonitorStand", V(0.9, 0.14, 0.8), sf * CF(-0.35, 2.73, 0.45), "ABA187", Enum.Material.SmoothPlastic)
	make("Monitor", V(1.85, 1.45, 1.15), sf * CF(-0.35, 3.52, 0.45), "B8AE94", Enum.Material.SmoothPlastic)
	make("MonitorScreen", V(1.5, 1.1, 0.08), sf * CF(-0.35, 3.55, -0.14), "273D35", Enum.Material.Glass)
	-- Keyboard, mouse pad, mouse, and beige PC tower.
	make("Keyboard", V(1.65, 0.1, 0.56), sf * CF(-0.35, 2.71, -0.62), "9E947C", Enum.Material.SmoothPlastic)
	make("MousePad", V(0.62, 0.04, 0.52), sf * CF(0.82, 2.68, -0.62), "3D4540", Enum.Material.Fabric)
	make("Mouse", V(0.24, 0.09, 0.34), sf * CF(0.82, 2.74, -0.62), "ADA38A", Enum.Material.SmoothPlastic)
	make("PCTower", V(0.85, 1.75, 1.6), sf * CF(1.82, 3.54, 0.28), "ABA187", Enum.Material.SmoothPlastic)
	-- Office chair tucked neatly in front (-Z), facing the monitor (+Z).
	make("ChairBase", V(1.6, 0.16, 1.6), sf * CF(-0.3, 0.08, -1.75), "3B3732", metal)
	make("ChairStem", V(0.24, 0.88, 0.24), sf * CF(-0.3, 0.56, -1.75), "2F2C28", metal)
	make("OfficeChair", V(1.9, 0.28, 1.85), sf * CF(-0.3, 1.1, -1.75), "675E4B", Enum.Material.Fabric)
	make("ChairBack", V(1.85, 1.55, 0.26), sf * CF(-0.3, 1.98, -2.55), "5C5442", Enum.Material.Fabric)
end

local BACKROOMS_WALL_TONES = { "C2B677", "B5A868", "C9BE82", "A89B5E" }
local BACKROOMS_WALL_MATS = { Enum.Material.Concrete, Enum.Material.SmoothPlastic }

local function backrooms(make, anchor, style, variant, section)
	local spec = BACKROOMS_VARIANTS[variant] or BACKROOMS_VARIANTS[1]
	section:SetAttribute("Variant", spec.Name)
	local partIdx = 0
	local function nextWallFinish()
		partIdx += 1
		local tone = BACKROOMS_WALL_TONES[((partIdx + variant - 1) % #BACKROOMS_WALL_TONES) + 1]
		local mat = BACKROOMS_WALL_MATS[((partIdx - 1) % #BACKROOMS_WALL_MATS) + 1]
		return tone, mat, partIdx
	end
	local function dampPatch(x, y, z, sx, sy, sz, idx)
		local color = if idx % 2 == 0 then "7A7047" else "6B623D"
		local patch = make("DampPatch", V(sx, sy, sz), CF(x, y, z), color, Enum.Material.SmoothPlastic)
		patch.CanCollide, patch.CanQuery, patch.CanTouch = false, false, false
		patch.Transparency = 0.35
	end
	local function partition(x, z, w, d)
		local tone, mat, idx = nextWallFinish()
		make("Partition", V(w, 10, d), CF(x, 5, z), tone, mat)
		make("Skirting", V(w + 0.08, 0.45, d + 0.08), CF(x, 0.225, z), "6D623C", Enum.Material.Wood)
		make("CoveTrim", V(w + 0.08, 0.36, d + 0.08), CF(x, 9.82, z), "9C915A", Enum.Material.Wood)
		if idx % 2 == 0 or idx == 1 then
			local high = idx % 4 == 0
			local py = if high then 9.0 else 1.05
			local ph = if high then 1.15 else 1.2
			if w > d then
				local span = math.max(1.2, math.min(3.4, w - 1.6))
				local side = if idx % 3 == 0 then 1 else -1
				dampPatch(x, py, z + side * (d * 0.5 + 0.03), span, ph, 0.06, idx)
			else
				local span = math.max(1.2, math.min(3.4, d - 1.6))
				local side = if idx % 3 == 0 then 1 else -1
				dampPatch(x + side * (w * 0.5 + 0.03), py, z, 0.06, ph, span, idx)
			end
		end
	end
	local function pillar(x, z, size)
		local tone, mat = nextWallFinish()
		make("Pillar", V(size, 10, size), CF(x, 5, z), tone, mat)
		make("Skirting", V(size + 0.1, 0.45, size + 0.1), CF(x, 0.225, z), "6D623C", Enum.Material.Wood)
		make("CoveTrim", V(size + 0.1, 0.36, size + 0.1), CF(x, 9.82, z), "9C915A", Enum.Material.Wood)
	end
	local function archHeader(x, z, w, d)
		local tone, mat = nextWallFinish()
		make("ArchHeader", V(w, 2.0, d), CF(x, 9.0, z), tone, mat)
		make("CoveTrim", V(w + 0.06, 0.24, d + 0.06), CF(x, 8.12, z), "9C915A", Enum.Material.Wood)
	end
	buildShell(make, spec.Rects, style, Enum.Material.Concrete, 0, true, spec.Fixtures)
	for _, p in spec.Partitions do
		partition(p[1], p[2], p[3], p[4])
	end
	for _, c in spec.Pillars do
		pillar(c[1], c[2], c[3])
	end
	for _, h in spec.ArchHeaders or {} do
		archHeader(h[1], h[2], h[3], h[4])
	end
	for _, desk in spec.Desks do
		computerStation(make, desk[1], desk[2], desk[3])
	end
	for i, a in spec.Anchors do
		local isMain = (i == 1 or a[1] == "Backrooms_Elbow")
		anchor(a[1], a[2], a[3], a[4], a[5], if isMain then "Large" else "Medium", isMain)
	end
end

local basinDrop = 2.7
local function buildPoolSteps(make, style, x0, x1, zHigh, zLow)
	local bottom = -basinDrop
	local cx, w = (x0 + x1) * 0.5, x1 - x0
	local run = math.abs(zLow - zHigh)
	local dirZ = if zLow >= zHigh then 1 else -1
	for i = 1, 6 do
		local h = basinDrop * (1 - (i - 0.5) / 6)
		local step = make("PoolStep", V(w, h, run / 6), CF(cx, bottom + h * 0.5, zHigh + dirZ * (i - 0.5) * run / 6), "91B7B9", tile)
		step.CanCollide, step.CanTouch, step.CanQuery = false, false, false
	end
	local slope = math.atan2(basinDrop, run)
	local rampLen = math.sqrt(run * run + basinDrop * basinDrop)
	local thick = 0.4
	local midZ = (zHigh + zLow) * 0.5
	local yaw = if dirZ > 0 then 0 else math.pi
	local ramp = make("PoolRamp", V(w, thick, rampLen),
		CF(cx, -basinDrop * 0.5 - (thick * 0.5) * math.cos(slope), midZ - dirZ * (thick * 0.5) * math.sin(slope))
			* angle(0, yaw, 0) * angle(slope, 0, 0),
		style.Floor)
	ramp.Transparency = 1
end

local POOLROOMS_VARIANTS = {
	{
		Name = "L_Basin",
		Rects = {
			{ -12, 16, 0.5, 22 },
			{ -22.5, 22.5, 22, 42 },
			{ -22.5, 4, 42, 59.5 },
			{ 4, 14, 42, 50 },
		},
		Decks = {
			{ -12, 16, 0.0, 9.0 },
		},
		Steps = {
			{ -12, 16, 9.0, 17.0 },
		},
		Waters = {
			{ -12, 16, 9.0, 22 },
			{ -22.5, 22.5, 22, 42 },
			{ -22.5, 4, 42, 59.5 },
			{ 4, 14, 42, 50 },
		},
		Ledges = {},
		Columns = {
			{ -15, 32 }, { 15, 32 }, { -15, 50 }, { 2, 23 },
		},
		Screens = {
			{ -2, 32, 16, 1 },
			{ 5.5, 35, 1, 5 },
		},
		Fixtures = {
			{ 0, 6 }, { 0, 17 },
			{ -14, 28 }, { 14, 28 }, { -12, 38 }, { 12, 38 },
			{ -10, 51 }, { 9, 46 },
		},
		Anchors = {
			{ "Poolrooms", -6, -basinDrop, 53, "Poolrooms, дальний край бассейна" },
			{ "Poolrooms_Turn", -14, -basinDrop, 26, "Poolrooms, за углом в воде" },
			{ "Poolrooms_Column", 15, -basinDrop, 38, "Poolrooms, за колонной" },
			{ "Poolrooms_Deep", 9, -basinDrop, 46, "Poolrooms, в глубине за стеной" },
		},
	},
	{
		Name = "Island_Bridge",
		Rects = {
			{ -18, 18, 0.5, 18 },
			{ -22.5, 22.5, 18, 48 },
			{ -16, 16, 48, 59.5 },
		},
		Decks = {
			{ -18, 18, 0.0, 9.0 },
			{ -5, 5, 9.0, 26.0 },
			{ -8, 8, 26.0, 40.0 },
		},
		Steps = {
			{ -18, -5, 9.0, 17.0 },
			{ 5, 18, 9.0, 17.0 },
			{ -6, 6, 40.0, 47.0 },
		},
		Waters = {
			{ -18, -5, 9.0, 18 },
			{ 5, 18, 9.0, 18 },
			{ -22.5, -8, 18, 48 },
			{ 8, 22.5, 18, 48 },
			{ -8, -5, 18, 26 },
			{ 5, 8, 18, 26 },
			{ -8, 8, 40, 48 },
			{ -16, 16, 48, 59.5 },
		},
		Ledges = {},
		Columns = {
			{ -15, 23 }, { 15, 23 }, { -15, 34 }, { 15, 34 }, { -15, 45 }, { 15, 45 },
		},
		Screens = {
			{ 0, 52, 12, 1 },
		},
		Fixtures = {
			{ -9, 6 }, { 9, 6 }, { 0, 19.5 },
			{ -14, 29 }, { 0, 33 }, { 14, 29 },
			{ -14, 42 }, { 14, 42 },
			{ -8, 54 }, { 8, 54 },
		},
		Anchors = {
			{ "Poolrooms", 0, -basinDrop, 56, "Poolrooms, дальний край бассейна" },
			{ "Poolrooms_Turn", -12, -basinDrop, 34, "Poolrooms, за углом в воде" },
			{ "Poolrooms_Column", 1, 0, 33, "Poolrooms, на центральном острове" },
			{ "Poolrooms_Deep", 11, -basinDrop, 52, "Poolrooms, в глубине за стеной" },
		},
	},
	{
		Name = "T_Canals",
		Rects = {
			{ -8, 8, 0.5, 19 },
			{ -22.5, 22.5, 19, 39 },
			{ -22.5, -8, 39, 54 },
			{ 8, 22.5, 39, 54 },
			{ -8, 8, 39, 59.5 },
		},
		Decks = {
			{ -8, 8, 0.0, 9.0 },
		},
		Steps = {
			{ -8, 8, 9.0, 17.0 },
		},
		Waters = {
			{ -8, 8, 9.0, 19 },
			{ -22.5, 22.5, 19, 39 },
			{ -22.5, -8, 39, 54 },
			{ 8, 22.5, 39, 54 },
			{ -8, 8, 39, 59.5 },
		},
		Ledges = {
			{ -22.5, -21, 39, 54 },
			{ 21, 22.5, 39, 54 },
		},
		Columns = {
			{ -16, 24 }, { 16, 24 }, { -15, 46 }, { 15, 46 },
		},
		Screens = {
			{ -11.5, 30, 7, 1 },
			{ 11.5, 30, 7, 1 },
		},
		Fixtures = {
			{ 0, 6 }, { 0, 16 },
			{ -14, 26 }, { 0, 29 }, { 14, 26 },
			{ -14, 46 }, { 0, 44 }, { 14, 46 }, { 0, 55 },
		},
		Anchors = {
			{ "Poolrooms", 0, -basinDrop, 54, "Poolrooms, дальний край бассейна" },
			{ "Poolrooms_Turn", -18, -basinDrop, 35, "Poolrooms, за углом в воде" },
			{ "Poolrooms_Column", 16, -basinDrop, 42, "Poolrooms, за колонной" },
			{ "Poolrooms_Deep", -14, -basinDrop, 50, "Poolrooms, в глубине за стеной" },
		},
	},
	{
		Name = "U_Atrium",
		Rects = {
			{ -19, 19, 0.5, 16 },
			{ -22.5, -6, 16, 40 },
			{ 6, 22.5, 16, 40 },
			{ -22.5, 22.5, 40, 59.5 },
		},
		Decks = {
			{ -19, 19, 0.0, 9.0 },
			{ -6, 6, 9.0, 16.0 },
		},
		Steps = {
			{ -19, -6, 9.0, 16.0 },
			{ 6, 19, 9.0, 16.0 },
		},
		Waters = {
			{ -19, -6, 9.0, 16 },
			{ 6, 19, 9.0, 16 },
			{ -22.5, -6, 16, 40 },
			{ 6, 22.5, 16, 40 },
			{ -22.5, 22.5, 40, 59.5 },
		},
		Ledges = {},
		Columns = {
			{ -16, 22 }, { -16, 34 }, { 16, 22 }, { 16, 34 }, { -13, 50 }, { 13, 50 },
		},
		Screens = {
			{ 0, 48, 12, 1 },
		},
		Fixtures = {
			{ -10, 6 }, { 0, 8 }, { 10, 6 },
			{ -14, 24 }, { -14, 36 },
			{ 14, 24 }, { 14, 36 },
			{ -12, 48 }, { 0, 54 }, { 12, 48 },
		},
		Anchors = {
			{ "Poolrooms", 0, -basinDrop, 55, "Poolrooms, дальний край бассейна" },
			{ "Poolrooms_Turn", -11, -basinDrop, 28, "Poolrooms, за углом в воде" },
			{ "Poolrooms_Column", 11, -basinDrop, 34, "Poolrooms, за колонной" },
			{ "Poolrooms_Deep", 14, -basinDrop, 45, "Poolrooms, в глубине за стеной" },
		},
	},
}

local function poolrooms(make, anchor, style, variant, section)
	local spec = POOLROOMS_VARIANTS[variant] or POOLROOMS_VARIANTS[1]
	section:SetAttribute("Variant", spec.Name)
	local bottom = -basinDrop
	buildShell(make, spec.Rects, style, tile, bottom, false, spec.Fixtures)
	for _, r in spec.Rects do
		local zSpan0 = if r[3] <= 0.51 then 0.0 else r[3]
		make("BasinFloor", V(r[2] - r[1], 0.7, r[4] - zSpan0), CF((r[1] + r[2]) * 0.5, bottom - 0.35, (zSpan0 + r[4]) * 0.5), style.Floor, tile)
	end
	for _, d in spec.Decks do
		make("Deck", V(d[2] - d[1], basinDrop, d[4] - d[3]), CF((d[1] + d[2]) * 0.5, bottom * 0.5, (d[3] + d[4]) * 0.5), "A2BFC2", tile)
	end
	for _, st in spec.Steps do
		buildPoolSteps(make, style, st[1], st[2], st[3], st[4])
	end
	for _, wt in spec.Waters do
		local surface = make("Water", V(wt[2] - wt[1], 0.12, wt[4] - wt[3]), CF((wt[1] + wt[2]) * 0.5, -0.16, (wt[3] + wt[4]) * 0.5), "429AA7", Enum.Material.SmoothPlastic)
		surface.Transparency, surface.Reflectance = 0.46, 0.09
		surface.CanCollide, surface.CanTouch, surface.CanQuery = false, false, false
	end
	for _, lg in spec.Ledges do
		make("PoolLedge", V(lg[2] - lg[1], 1.2, lg[4] - lg[3]), CF((lg[1] + lg[2]) * 0.5, bottom + 0.6, (lg[3] + lg[4]) * 0.5), "91B7B9", tile)
	end
	for _, col in spec.Columns do
		local x, z = col[1], col[2]
		make("PoolColumn", V(3, 10 + basinDrop, 3), CF(x, (10 + bottom) * 0.5, z), "A4BFC0", tile)
		local offsetX = if x > 0 then -1.58 else 1.58
		local lamp = make("PoolLight", V(0.15, 0.38, 1.5), CF(x + offsetX, -1.45, z), "72B6BE", Enum.Material.Glass)
		parts.Light(lamp, 15, 0.75)
	end
	for _, scr in spec.Screens do
		make("PoolScreen", V(scr[3], 10 + basinDrop, scr[4]), CF(scr[1], (10 + bottom) * 0.5, scr[2]), "709BA4", tile)
	end
	for i, a in spec.Anchors do
		local isMain = (i == 1 or a[1] == "Poolrooms_Turn")
		anchor(a[1], a[2], a[3], a[4], a[5], if isMain then "Large" else "Medium", isMain)
	end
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
			make("CeilingLeg", V(0.45,2.5,0.45), tilt*CF(x,-1.35,-1.4), "603963", Enum.Material.Wood)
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

local function variantIndex(list, seed)
	return (math.abs(math.floor(seed or 1)) % #list) + 1
end

local function variantsFor(kind)
	if kind == "Backrooms" then
		return BACKROOMS_VARIANTS
	elseif kind == "Poolrooms" then
		return POOLROOMS_VARIANTS
	end
	return nil
end

function Wing.EntrySpan(kind, seed)
	local list = variantsFor(kind)
	if list then
		local spec = list[variantIndex(list, seed)]
		local minX, maxX = math.huge, -math.huge
		for _, r in spec.Rects do
			if r[3] <= 0.51 then
				if r[1] < minX then minX = r[1] end
				if r[2] > maxX then maxX = r[2] end
			end
		end
		if minX < maxX then
			return minX - 1.0, maxX + 1.0
		end
	end
	local style = styles[kind]
	local half = style.Width / 2 + 0.5
	return -half, half
end

function Wing.Build(model, frame, kind, anchors, door, level, seed)
	local style = styles[kind]
	local width, depth = style.Width, style.Depth
	local list = variantsFor(kind)
	local variant = if list then variantIndex(list, seed) else 1
	local section = Instance.new("Model")
	section.Name = kind
	section.Parent = model
	local function make(name, size, offset, color, material)
		local p = parts.Block(section, name, size, frame*offset, color, material)
		p:SetAttribute("SegmentTag", "Wing:" .. kind)
		return p
	end
	local disguised = not Wing.ServiceLabel(kind)
	local function anchor(name, x, y, z, zone, anchorClass, allowGiant, customKind, isHidden)
		local marker = interior.Anchor(anchors, name, frame * CF(x, y + 0.1, z) * angle(0, math.pi, 0),
			zone, customKind or kind, kind, anchorClass or "Medium", allowGiant == true)
		marker:SetAttribute("Level", level)
		-- Ambush corners fit a standard pursuer but not a scaled-up model.
		if name == "Dining_Screen" or name == "Dining_Bar" or name == "Poolrooms_Deep" then
			marker:SetAttribute("AllowPursuer", true)
		end
		if isHidden then
			marker:SetAttribute("Hidden", true)
		end
		if disguised then
			marker:SetAttribute("PublicZone", "номер " .. door.Threshold.ProximityPrompt.ObjectText)
			marker:SetAttribute("RevealDoor", door.Name)
		end
		return marker
	end

	local material = wallMaterial(kind)
	if kind ~= "Backrooms" and kind ~= "Poolrooms" then
		local bottom = 0
		if kind ~= "Void" then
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
	end
	decorate[kind](make,anchor,style,variant,section)
	if kind ~= "Backrooms" and kind ~= "Poolrooms" and kind ~= "Dining" then
		local mainClass, mainAllowGiant = "Medium", false
		if kind == "Laundry" then
			mainClass, mainAllowGiant = "Medium", true
		elseif kind == "Radiation" or kind == "Rift" or kind == "Void" then
			mainClass, mainAllowGiant = "Large", true
		end
		anchor(kind, 0, 0, depth - 8, style.Zone, mainClass, mainAllowGiant)
	end
	if disguised then doors.RevealLights(door,section) end
end

return Wing
