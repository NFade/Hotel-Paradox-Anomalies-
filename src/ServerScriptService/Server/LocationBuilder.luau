local players = game:GetService("Players")
local tweenService = game:GetService("TweenService")
local storage = game:GetService("ReplicatedStorage")
local serverStorage = game:GetService("ServerStorage")
local locations = require(storage.Shared.Configs.LocationsConfig)
local interior = require(script.Parent.Interior)
local wings = require(script.Parent.WingBuilder)
local parts = require(script.Parent.Parts)
local V, CF, angle = Vector3.new, CFrame.new, CFrame.Angles
local neon, brass = Enum.Material.Neon, "E4AF60"
local facing = angle(0, math.pi, 0)
local Builder = {}

local function folder(parent, name)
	local existing = parent:FindFirstChild(name)
	if existing then return existing end
	local result = Instance.new("Folder")
	result.Name = name
	result.Parent = parent
	return result
end

local function planBranches(location)
	local left, right = {}, {}
	for i = 1, location.Bedrooms do
		table.insert(if i % 2 == 1 then left else right, {Kind = "Bedroom", Label = tostring(100+i)})
	end
	table.insert(left, {Kind = "Bathroom", Label = "САНУЗЕЛ"})
	for _, kind in location.Wings do
		table.insert(if #left <= #right then left else right, {Kind = kind, Label = wings.Label(kind)})
	end
	return {[-1] = left, [1] = right}
end

local function generate(location)
	local model = Instance.new("Model")
	model.Name = location.Id
	model:SetAttribute("Biome", "Hotel")
	model:SetAttribute("Tier", location.Tier)
	local width, length = location.Width, location.Length
	local hallWidth, hallLength = 42, 28
	local half = width/2
	local function block(name, size, cf, color, mat)
		return parts.Block(model, name, size, cf, color, mat)
	end
	local function wall(x, from, to)
		block("Wall", V(1,14,from-to), CF(x,7,(from+to)/2), location.Wall)
		for _, y in {0.6,10.6} do
			block("Trim", V(1.04,0.2,from-to), CF(x,y,(from+to)/2), brass, Enum.Material.Metal)
		end
	end

	local floor = Enum.Material.WoodPlanks
	block("CorridorFloor", V(width,1,length-hallLength), CF(0,-0.5,-(length+hallLength)/2), "382B32", floor)
	block("HallFloor", V(hallWidth,1,hallLength), CF(0,-0.5,-hallLength/2), "67464D", Enum.Material.Marble)
	block("CorridorCeiling", V(width,1,length-hallLength), CF(0,14.5,-(length+hallLength)/2), "242135")
	block("HallCeiling", V(hallWidth,1,hallLength), CF(0,14.5,-hallLength/2), "332940")
	block("Carpet", V(10,0.08,length-3), CF(0,0,-length/2), location.Carpet, Enum.Material.Fabric)
	for _, x in {-4.8,4.8} do
		block("CarpetSeam", V(0.13,0.1,length-3), CF(x,0,-length/2), brass)
	end
	block("BackWall", V(hallWidth,14,1), CF(0,7,0), location.Wall)
	block("ExitWall", V(width,14,1), CF(0,7,-length), location.Wall)
	local plaque = block("FloorPlaque", V(17,2,0.4), CF(0,11.4,-hallLength), "242135")
	parts.Label(plaque, location.Name, "FFE5B5")

	local anchors = folder(model, "AnomalyAnchor")
	interior.Reception(model, location, anchors)
	interior.Corridor(model, location)
	interior.Anchor(anchors, "Far", CF(half-4.2,0.1,-length+13)*facing, "коридор у выходов", "Corridor")
	interior.Anchor(anchors, "Corridor", CF(-half+4.2,0.1,-34)*facing, "коридор у ресепшна", "Corridor")
	for side, branch in planBranches(location) do
		wall(side*hallWidth/2, 0, -hallLength)
		local shoulder = (hallWidth-width)/2
		block("HallReturn", V(shoulder,14,1), CF(side*(half+shoulder/2),7,-hallLength), location.Wall)
		local from = -hallLength
		local span = (length-hallLength)/#branch
		assert(span >= 22, "Overlapping branches in "..location.Id)
		for index, spec in branch do
			local center = -hallLength - span*(index-0.5)
			local frame = CF(half*side,0,center)*angle(0,side*math.pi/2,0)
			wall(side*half, from, center+5)
			from = center-5
			block("Lintel", V(10,3,1), frame*CF(0,12.5,0), location.Wall)
			for _, edge in {-5,5} do
				block("DoorFrame", V(0.34,11,1.3), frame*CF(edge,5.5,0), brass, Enum.Material.Metal)
			end
			local label = block("BranchPlaque", V(8.7,1.55,0.35), frame*CF(0,11.85,-0.7), "231C31")
			parts.Label(label, spec.Label, "FFE8BB")
			if spec.Kind == "Bedroom" then
				interior.Bedroom(model, frame, spec.Label, location, anchors)
				local entry = folder(folder(model, "BedroomDoors"), spec.Label)
				local sensor = parts.Block(entry, "Approach", V(9,8,10), frame*CF(0,4,0), "FFFFFF")
				sensor.Transparency, sensor.CanCollide, sensor.CanQuery = 1, false, false
				for _, sign in {-1,1} do
					local panel = parts.Block(entry, if sign < 0 then "Left" else "Right",
						V(4.85,10.75,0.42), frame*CF(sign*2.45,5.375,0), "754D46", Enum.Material.WoodPlanks)
					panel:SetAttribute("OpenOffset", frame.RightVector*(sign*4.85))
				end
			elseif spec.Kind == "Bathroom" then
				interior.Bathroom(model, frame, anchors)
			else
				wings.Build(model, frame, spec.Kind, anchors)
			end
		end
		wall(side*half, from, -length)
	end

	for _, safe in {true,false} do
		local x = if safe then -4.1 else 4.1
		local color = if safe then "47FFAB" else "FF5569"
		local door = block(if safe then "SafeExit" else "QuarantineExit", V(7,10,1), CF(x,5,-length+1.25)*facing, "132236")
		parts.Label(door, if safe then "SAFE\nEXIT" else "QUARANTINE\n🔒 SCAN", color)
		for _, dx in {-3.5,3.5} do
			block("ExitFrame", V(0.2,10,1.1), CF(x+dx,5,-length+1.25), color, neon)
		end
		parts.Light(block("ExitLintel", V(7.2,0.3,1.1), CF(x,10,-length+1.25), color, neon), 12, 0.8)
	end
	model.PrimaryPart = parts.Marker(model, "EntryPivot", CF(0,3.5,-13))
	parts.Marker(model, "ExitPivot", CF(0,3,-length+3))
	return model
end

function Builder.Prepare()
	-- Procedural templates stay server-side. Clients receive only active floors.
	local modules = folder(serverStorage, "HotelFloorTemplates")
	local assets = storage:FindFirstChild("Assets")
	local authored = assets and assets:FindFirstChild("RoomModules")
	for _, location in locations do
		if modules:FindFirstChild(location.Id) then continue end
		local original = authored and authored:FindFirstChild(location.Id)
		local template = if original then original:Clone() else generate(location)
		template.Parent = modules
	end
	return modules
end

function Builder.Create(modules, location, slot, alternate)
	local model = modules[location.Id]:Clone()
	model.PrimaryPart = model.EntryPivot
	model:PivotTo(CF(slot*500,35.5,if alternate then -500 else -760))
	local doors = model:FindFirstChild("BedroomDoors")
	if doors then
		for _, entry in doors:GetChildren() do
			local opened = false
			entry.Approach.Touched:Connect(function(hit)
				if opened or not players:GetPlayerFromCharacter(hit.Parent) then return end
				opened = true
				for _, panel in {entry.Left, entry.Right} do
					panel.CanCollide = false
					tweenService:Create(panel, TweenInfo.new(0.35, Enum.EasingStyle.Quad),
						{CFrame = panel.CFrame + panel:GetAttribute("OpenOffset")}):Play()
				end
			end)
		end
	end
	return model
end

return Builder
