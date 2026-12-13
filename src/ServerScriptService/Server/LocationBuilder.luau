local storage = game:GetService("ReplicatedStorage")
local locations = require(storage.Shared.Configs.LocationsConfig)
local interior = require(script.Parent.Interior)
local parts = require(script.Parent.Parts)
local V, CF, neon = Vector3.new, CFrame.new, Enum.Material.Neon
local facing = CFrame.Angles(0, math.pi, 0)
local Builder = {}

local function folder(parent, name)
	local f = parent:FindFirstChild(name) or Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function generate(location)
	local model = Instance.new("Model")
	model.Name = location.Id
	model:SetAttribute("Biome", "Hotel")
	local w, wall = location.Width/2, location.Wall
	local function block(name, size, cf, color, mat)
		return parts.Block(model, name, size, cf, color, mat)
	end
	local function lamp(x,z)
		local light = block("Lamp", V(4,0.3,1.8), CF(x,13.4,z), "FFDBA8", neon)
		parts.Light(light, 24, 1.65)
	end
	block("Floor", V(2*w,1,56), CF(0,-0.5,2), "382B32", Enum.Material.WoodPlanks)
	block("Ceiling", V(2*w,1,56), CF(0,14.5,2), "242135")
	block("Carpet", V(10,0.08,54), CF(0,0,2), location.Carpet, Enum.Material.Fabric)
	for _, x in {-4.8,4.8} do
		block("Seam", V(0.13,0.1,54), CF(x,0,2), "E4AF60")
	end
	for _, z in {-26,30} do block("Wall", V(2*w,14,1), CF(0,7,z), wall) end
	local anchors = folder(model, "AnomalyAnchor")
	parts.Marker(anchors, "Near", CF(-w+4.4,0.1,4))
	parts.Marker(anchors, "Far", CF(w-4.4,0.1,-13))
	interior.Build(model, location, anchors)
	for _, z in {-19,-5,9,23} do lamp(0,z) end
	for _, safe in {true,false} do
		local x = if safe then -4.1 else 4.1
		local color = if safe then "47FFAB" else "FF5569"
		local door = block(if safe then "SafeExit" else "QuarantineExit", V(7,10,1), CF(x,5,-24.8)*facing, "132236")
		parts.Label(door, if safe then "SAFE\nEXIT" else "QUARANTINE\n🔒 SCAN", color)
		for _, dx in {-3.5,3.5} do
			block("Frame", V(0.2,10,1.1), CF(x+dx,5,-24.8), color, neon)
		end
		parts.Light(block("Lintel", V(7.2,0.3,1.1), CF(x,10,-24.8), color, neon), 12, 0.8)
	end
	model.PrimaryPart = parts.Marker(model, "EntryPivot", CF(0,3.5,17))
	parts.Marker(model, "ExitPivot", CF(0,3,-23))
	return model
end

function Builder.Prepare()
	local modules = folder(folder(storage, "Assets"), "RoomModules")
	for _, location in locations do
		if not modules:FindFirstChild(location.Id) then generate(location).Parent = modules end
	end
	return modules
end

function Builder.Create(modules, location, slot, alternate)
	local model = modules[location.Id]:Clone()
	model.PrimaryPart = model.EntryPivot
	model:PivotTo(CF(slot*500,35.5,if alternate then -500 else -650))
	return model
end

return Builder
