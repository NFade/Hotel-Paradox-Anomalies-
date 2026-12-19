local interior = require(script.Parent.Interior)
local wings = require(script.Parent.WingBuilder)
local doors = require(script.Parent.Doors)
local parts = require(script.Parent.Parts)
local V, CF, angle = Vector3.new, CFrame.new, CFrame.Angles
local brass = "BD9765"
local facing = angle(0, math.pi, 0)
local pitch, hallLength, hallWidth = 11, 28, 30
local Builder = {}

local function folder(parent, name)
	local existing = parent:FindFirstChild(name)
	if existing then return existing end
	local result = Instance.new("Folder")
	result.Name = name
	result.Parent = parent
	return result
end

local function shuffle(items, rng)
	for i = #items, 2, -1 do
		local j = rng:NextInteger(1,i)
		items[i], items[j] = items[j], items[i]
	end
end

-- Pack from the lobby outward. The upper pool needs an empty bay below its basin.
local function pack(branch, reserved)
	local cursor = hallLength + 1
	local pool
	for _, spec in branch do
		local span = spec.Width + 2 -- two half-walls and a stud between rooms
		if reserved and cursor < reserved.Last and cursor + span > reserved.First then
			cursor = reserved.Last
		end
		spec.Center = cursor + span/2
		if spec.Kind == "Poolrooms" then pool = {First = cursor, Last = cursor + span} end
		cursor += span
	end
	return cursor + 2, pool
end

function Builder.Plan(location, seed)
	local rng = Random.new(seed)
	local floors = {{}, {}}
	local capacity = 2*math.floor((location.Length-hallLength)/23)
	for level, count in {location.Bedrooms, location.UpperBedrooms} do
		local rooms = floors[level]
		for _ = 1, count do table.insert(rooms, {Kind = "Bedroom"}) end
		table.insert(rooms, {Kind = "Bathroom", Id = if level == 1 then "Bathroom" else "UpperBathroom", Label = "САНУЗЕЛ"})
	end
	for _, kind in location.Wings do
		local level = rng:NextInteger(1,2)
		if #floors[level] >= capacity then level = 3-level end
		assert(#floors[level] < capacity, "No room for "..kind.." in "..location.Id)
		table.insert(floors[level], {Kind = kind, Id = kind, Label = wings.ServiceLabel(kind)})
	end

	local branches = {}
	for level, rooms in floors do
		shuffle(rooms,rng)
		local firstSide = if rng:NextInteger(1,2) == 1 then -1 else 1
		local number = level*100
		local sides = {[-1] = {}, [1] = {}}
		for index, spec in rooms do
			if not spec.Label then
				number += 1
				spec.Label = tostring(number)
				spec.Id = spec.Id or spec.Label
			end
			spec.Width = interior.Width[spec.Kind] or wings.Width(spec.Kind)
			local side = if index%2 == 1 then firstSide else -firstSide
			table.insert(sides[side],spec)
		end
		branches[level] = sides
	end
	local length = location.Length
	for _, side in {-1,1} do
		local upperLength, pool = pack(branches[2][side])
		local lowerLength = pack(branches[1][side],pool)
		length = math.max(length,lowerLength,upperLength)
	end
	return branches, length
end

local function stairs(model)
	local stair = folder(model, "Stairs")
	local function make(name, size, cf, color)
		return parts.Block(stair,name,size,cf,color,Enum.Material.Wood)
	end
	-- Flight runs towards the corridor. Six studs of landing at either end.
	local slope = math.atan2(pitch,16)
	local length = math.sqrt(pitch^2+16^2)
	local ramp = make("StairCollision", V(6.5,0.5,length), CF(-11.25,pitch/2-0.25/math.cos(slope),-14)*angle(slope,0,0), "835F50")
	ramp.Transparency = 1
	local lower = parts.Marker(stair,"Lower",CF(-11.25,0.3,-3))
	local upper = parts.Marker(stair,"Upper",CF(-11.25,pitch+0.3,-25))
	local link = Instance.new("PathfindingLink")
	link.Attachment0 = Instance.new("Attachment",lower)
	link.Attachment1 = Instance.new("Attachment",upper)
	link.IsBidirectional = true
	link.Parent = ramp
	for i = 1,22 do
		local step = make("Tread", V(6.5,i/2,16/22), CF(-11.25,i/4,-6-(i-0.5)*16/22), "835F50")
		step.CanCollide, step.CanQuery, step.CanTouch = false, false, false
	end
	make("Stringer", V(0.35,pitch,16), CF(-8,pitch/2,-14), "503341")
	make("End", V(6.5,pitch,0.3), CF(-11.25,pitch/2,-22), "503341")
	make("Rail", V(0.32,3.2,16), CF(-8,pitch+1.6,-14), "72463F")
	make("Rail", V(7,3.2,0.32), CF(-11.5,pitch+1.6,-6), "72463F")
	make("Handrail", V(0.38,0.24,length), CF(-14.18,pitch/2+3,-14)*angle(slope,0,0), brass)
	parts.Label(make("Up", V(6,1.35,0.3), CF(-7.7,6,-14)*angle(0,-math.pi/2,0), "241F30"), "←  2-Й ЭТАЖ", brass)
	parts.Label(make("Down", V(6,1.35,0.3), CF(-7.7,12.6,-14)*angle(0,-math.pi/2,0), "241F30"), "ВЫХОДЫ  •  1  →", brass)
end

local function buildLevel(model, location, level, branches)
	local anchors = model.AnomalyAnchor
	local width, length = location.Width, location.Length
	local half = width/2
	local base = CF(0,(level-1)*pitch,0)
	local function block(name, size, cf, color, mat)
		return parts.Block(model, name, size, base*cf, color, mat)
	end
	local function wall(x, from, to)
		block("Wall", V(1,10,from-to), CF(x,5,(from+to)/2), location.Wall)
		for _, y in {0.6,8.8} do
			block("Trim", V(1.04,0.2,from-to), CF(x,y,(from+to)/2), brass, Enum.Material.Metal)
		end
	end

	local run = length-hallLength
	block("CorridorFloor", V(width,0.5,run), CF(0,-0.25,-hallLength-run/2), "382B32", Enum.Material.WoodPlanks)
	block("CorridorCeiling", V(width,0.5,run), CF(0,10.25,-hallLength-run/2), "242135")
	-- Split the common slab around the 7 x 16 stairwell.
	if level == 1 then
		block("HallFloor", V(hallWidth,1,hallLength), CF(0,-0.5,-14), "67464D", Enum.Material.Marble)
		block("Landing", V(23,1,28), CF(3.5,10.5,-14), "533B44")
		for _, z in {-3,-25} do
			block("Landing", V(7,1,6), CF(-11.5,10.5,z), "533B44")
		end
		interior.Reception(model, location, anchors)
		interior.Anchor(anchors, "Far", CF(0,0.1,-length+10)*facing, "коридор у выходов", "Corridor")
		interior.Anchor(anchors, "Corridor", CF(0,0.1,-34)*facing, "коридор у ресепшна", "Corridor")
	else
		block("HallCeiling", V(hallWidth,1,hallLength), CF(0,10.5,-14), "332940")
		interior.Lounge(model, location, base)
		interior.Anchor(anchors, "UpperLevel", base*CF(2,0.1,-13)*facing, "гостиная", "UpperLevel")
		interior.Anchor(anchors, "UpperFar", base*CF(0,0.1,-length+9)*facing, "дальний коридор", "Corridor")
		parts.Label(block("Return", V(8,2,0.3), CF(0,6,-length+0.7)*facing,"241F30"), "ВЫХОДЫ  •  1-Й ЭТАЖ", brass)
	end
	interior.Corridor(model, location, base, anchors, level)
	block("Carpet", V(6.4,0.08,length-3), CF(0,0,-length/2), location.Carpet, Enum.Material.Fabric)
	for _, x in {-3,3} do
		block("CarpetSeam", V(0.1,0.1,length-3), CF(x,0,-length/2), brass)
	end
	block("BackWall", V(hallWidth,11,1), CF(0,5.5,0), location.Wall)
	block("ExitWall", V(width,10,1), CF(0,5,-length), location.Wall)
	local plaque = block("FloorPlaque", V(12,1.45,0.4), CF(0,8.9,-27.3)*facing, "242135")
	parts.Label(plaque, level.."  /  "..location.Name, "FFE5B5")

	for side, branch in branches do
		wall(side*hallWidth/2, 0, -hallLength)
		if level == 1 then
			block("Fascia", V(1,1,hallLength), CF(side*hallWidth/2,10.5,-14), location.Wall)
		end
		local shoulder = (hallWidth-width)/2
		block("HallReturn", V(shoulder,10,1), CF(side*(half+shoulder/2),5,-hallLength), location.Wall)
		local from = -hallLength
		for _, spec in branch do
			local center = -spec.Center
			local frame = CF(half*side,0,center)*angle(0,side*math.pi/2,0)
			wall(side*half, from, center+2.35)
			from = center-2.35
			block("Lintel", V(4.7,2.1,1), frame*CF(0,8.95,0), location.Wall)
			for _, edge in {-2.35,2.35} do
				block("DoorFrame", V(0.25,7.9,1.1), frame*CF(edge,3.95,0), brass, Enum.Material.Metal)
			end
			local label = block("BranchPlaque", V(5.2,1.15,0.22), frame*CF(0,8.85,-0.62), "231C31")
			parts.Label(label, spec.Label, "FFE8BB")
			local door = doors.Build(model.Doors, base*frame, spec.Id, spec.Label)
			label.Parent = door
			if spec.Kind == "Bedroom" then
				interior.Bedroom(model, base*frame, spec.Id, location, anchors)
			elseif spec.Kind == "Bathroom" then
				interior.Bathroom(model, base*frame, anchors, spec.Id)
			else
				wings.Build(model, base*frame, spec.Kind, anchors, door, level)
			end
		end
		wall(side*half, from, -length)
	end
end

function Builder.Generate(location, seed)
	local plan, length = Builder.Plan(location,seed)
	location = table.clone(location)
	location.Length = length
	local model = Instance.new("Model")
	model.Name = location.Id
	model:SetAttribute("Biome", "Hotel")
	model:SetAttribute("Tier", location.Tier)
	model:SetAttribute("LayoutSeed",seed)
	model:SetAttribute("Length",length)
	folder(model,"Doors")
	folder(model,"Wardrobes")
	local anchors = folder(model,"AnomalyAnchor")
	stairs(model)
	for level, branches in plan do buildLevel(model,location,level,branches) end
	for _, anchor in anchors:GetChildren() do
		local level = anchor:GetAttribute("Level") or (if anchor.Position.Y >= pitch then 2 else 1)
		anchor:SetAttribute("Level",level)
		local prefix = level.."-й этаж, "
		anchor:SetAttribute("Zone",prefix..anchor:GetAttribute("Zone"))
		local publicZone = anchor:GetAttribute("PublicZone")
		if publicZone then anchor:SetAttribute("PublicZone",prefix..publicZone) end
	end
	local z = -location.Length+1.25
	for _, safe in {true,false} do
		local x = if safe then -2.45 else 2.45
		local color = if safe then "47FFAB" else "FF5569"
		local door = parts.Block(model, if safe then "SafeExit" else "QuarantineExit", V(4.3,7.8,1), CF(x,3.9,z)*facing, "132236")
		parts.Label(door, if safe then "SAFE\nEXIT" else "QUARANTINE\n🔒 SCAN", color)
		for _, dx in {-2.15,2.15} do
			parts.Block(model,"ExitFrame", V(0.16,7.8,1.1), CF(x+dx,3.9,z), color, Enum.Material.Metal)
		end
		parts.Light(parts.Block(model,"ExitLintel", V(4.46,0.25,1.1), CF(x,7.9,z), color, Enum.Material.Metal), 9, 0.42)
	end
	model.PrimaryPart = parts.Marker(model, "EntryPivot", CF(0,3.5,-13))
	parts.Marker(model, "ExitPivot", CF(0,3,-location.Length+3))
	return model
end

function Builder.Place(model, slot, alternate, owner)
	model:PivotTo(CF(slot*500,35.5,if alternate then -500 else -900))
	doors.Bind(model,owner)
end

return Builder
