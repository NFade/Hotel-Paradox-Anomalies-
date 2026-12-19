local storage = game:GetService("ReplicatedStorage")
local serverStorage = game:GetService("ServerStorage")
local locations = require(storage.Shared.Configs.LocationsConfig)
local interior = require(script.Parent.Interior)
local wings = require(script.Parent.WingBuilder)
local doors = require(script.Parent.Doors)
local parts = require(script.Parent.Parts)
local V, CF, angle = Vector3.new, CFrame.new, CFrame.Angles
local neon, brass = Enum.Material.Neon, "E4AF60"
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

local function planBranches(location, level)
	local left, right = {}, {}
	local function add(kind, id, label)
		table.insert(if #left <= #right then left else right, {Kind = kind, Id = id, Label = label})
	end
	local count = if level == 1 then location.Bedrooms else location.UpperBedrooms
	for i = 1, count do
		local id = tostring(level*100+i)
		add("Bedroom", id, id)
	end
	add("Bathroom", if level == 1 then "Bathroom" else "UpperBathroom", "САНУЗЕЛ")
	for i, kind in location.Wings do
		if i%2 == level-1 then add(kind, kind, wings.Label(kind)) end
	end
	return {[-1] = left, [1] = right}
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

local function buildLevel(model, location, level)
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
	interior.Corridor(model, location, base)
	block("Carpet", V(6.4,0.08,length-3), CF(0,0,-length/2), location.Carpet, Enum.Material.Fabric)
	for _, x in {-3,3} do
		block("CarpetSeam", V(0.1,0.1,length-3), CF(x,0,-length/2), brass)
	end
	block("BackWall", V(hallWidth,11,1), CF(0,5.5,0), location.Wall)
	block("ExitWall", V(width,10,1), CF(0,5,-length), location.Wall)
	local plaque = block("FloorPlaque", V(12,1.45,0.4), CF(0,8.9,-27.3)*facing, "242135")
	parts.Label(plaque, level.."  /  "..location.Name, "FFE5B5")

	for side, branch in planBranches(location, level) do
		wall(side*hallWidth/2, 0, -hallLength)
		if level == 1 then
			block("Fascia", V(1,1,hallLength), CF(side*hallWidth/2,10.5,-14), location.Wall)
		end
		local shoulder = (hallWidth-width)/2
		block("HallReturn", V(shoulder,10,1), CF(side*(half+shoulder/2),5,-hallLength), location.Wall)
		local from = -hallLength
		local span = run/#branch
		assert(span >= 23, "Overlapping branches in "..location.Id)
		for index, spec in branch do
			local center = -hallLength - span*(index-0.5)
			local frame = CF(half*side,0,center)*angle(0,side*math.pi/2,0)
			wall(side*half, from, center+2.35)
			from = center-2.35
			block("Lintel", V(4.7,2.1,1), frame*CF(0,8.95,0), location.Wall)
			for _, edge in {-2.35,2.35} do
				block("DoorFrame", V(0.25,7.9,1.1), frame*CF(edge,3.95,0), brass, Enum.Material.Metal)
			end
			local label = block("BranchPlaque", V(5.2,1.15,0.22), frame*CF(0,8.85,-0.62), "231C31")
			parts.Label(label, spec.Label, "FFE8BB")
			doors.Build(model.Doors, base*frame, spec.Id, spec.Label)
			if spec.Kind == "Bedroom" then
				interior.Bedroom(model, base*frame, spec.Id, location, anchors)
			elseif spec.Kind == "Bathroom" then
				interior.Bathroom(model, base*frame, anchors, spec.Id)
			else
				wings.Build(model, base*frame, spec.Kind, anchors)
			end
		end
		wall(side*half, from, -length)
	end
end

local function generate(location)
	local model = Instance.new("Model")
	model.Name = location.Id
	model:SetAttribute("Biome", "Hotel")
	model:SetAttribute("Tier", location.Tier)
	folder(model,"Doors")
	local anchors = folder(model,"AnomalyAnchor")
	stairs(model)
	for level = 1,2 do buildLevel(model,location,level) end
	for _, anchor in anchors:GetChildren() do
		local level = if anchor.Position.Y >= pitch then 2 else 1
		anchor:SetAttribute("Level",level)
		anchor:SetAttribute("Zone",level.."-й этаж, "..anchor:GetAttribute("Zone"))
	end
	local z = -location.Length+1.25
	for _, safe in {true,false} do
		local x = if safe then -2.45 else 2.45
		local color = if safe then "47FFAB" else "FF5569"
		local door = parts.Block(model, if safe then "SafeExit" else "QuarantineExit", V(4.3,7.8,1), CF(x,3.9,z)*facing, "132236")
		parts.Label(door, if safe then "SAFE\nEXIT" else "QUARANTINE\n🔒 SCAN", color)
		for _, dx in {-2.15,2.15} do
			parts.Block(model,"ExitFrame", V(0.16,7.8,1.1), CF(x+dx,3.9,z), color, neon)
		end
		parts.Light(parts.Block(model,"ExitLintel", V(4.46,0.25,1.1), CF(x,7.9,z), color, neon), 10, 0.8)
	end
	model.PrimaryPart = parts.Marker(model, "EntryPivot", CF(0,3.5,-13))
	parts.Marker(model, "ExitPivot", CF(0,3,-location.Length+3))
	return model
end

function Builder.Prepare()
	local modules = folder(serverStorage, "HotelFloorTemplates")
	local assets = storage:FindFirstChild("Assets")
	local authored = assets and assets:FindFirstChild("RoomModules")
	for _, location in locations do
		if modules:FindFirstChild(location.Id) then continue end
		local original = authored and authored:FindFirstChild(location.Id)
		local template = if original and original:FindFirstChild("Stairs") and original:FindFirstChild("Doors")
			then original:Clone() else generate(location)
		template.Parent = modules
	end
	return modules
end

function Builder.Create(modules, location, slot, alternate, owner)
	local model = modules[location.Id]:Clone()
	model.PrimaryPart = model.EntryPivot
	model:PivotTo(CF(slot*500,35.5,if alternate then -500 else -760))
	doors.Bind(model,owner)
	return model
end

return Builder
