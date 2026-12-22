local parts = require(script.Parent.Parts)
local graph = require(script.Parent.FloorGraphGenerator)
local interior = require(script.Parent.Interior)

local V, CF, angle = Vector3.new, CFrame.new, CFrame.Angles
local wood, metal, plastic, glass, fabric, concrete =
	Enum.Material.Wood, Enum.Material.Metal, Enum.Material.SmoothPlastic,
	Enum.Material.Glass, Enum.Material.Fabric, Enum.Material.Concrete

local walnut, brass, cream = "492830", "BD9765", "E8DBC2"
local WALL_INNER_OFFSET = 5.46 -- Corridor inner wall is at d = 5.5, clear of 0.04 baseboard trim.

local CorridorProps = {}

local PROP_KINDS = {
	"MaidCart",
	"GrandfatherClock",
	"PottedPlant",
	"LuggageCart",
	"WaterCooler",
	"VendingMachine",
	"CorridorBench",
	"FireCabinet",
}

local TALL_PROPS = {
	GrandfatherClock = true,
	VendingMachine = true,
	WaterCooler = true,
	FireCabinet = true,
}

local function dirVec(dirName)
	local d = graph.Dirs[dirName]
	return V(d.DX, 0, -d.DZ)
end

-- Local +Z points INTO the corridor from the closed inner wall face at d = 5.46.
-- Note: CFrame.lookAt(at, target) points -Z toward target, so targeting (WALL_INNER_OFFSET + 1)
-- points -Z into the wall and +Z inward into the corridor.
local function wallInnerFrame(baseCF, dirName)
	local dv = dirVec(dirName)
	return baseCF * CFrame.lookAt(dv * WALL_INNER_OFFSET, dv * (WALL_INNER_OFFSET + 1))
end

local function mk(parent, segmentTag)
	return function(name, size, cf, color, mat)
		local p = parts.Block(parent, name, size, cf, color, mat)
		if segmentTag then p:SetAttribute("SegmentTag", segmentTag) end
		return p
	end
end

-- Every prop keeps local Z within [0, 1.9] (clear corridor lane >= 7.0 studs wide)
-- and local X within [-2.3, +2.3] (clear of corners & adjacent openings).
local builders = {}

function builders.MaidCart(parent, wf, segmentTag)
	local m = mk(parent, segmentTag)
	m("CartBase", V(3.6, 0.22, 1.65), wf * CF(0, 0.35, 0.9), "4A4644", metal)
	for _, sx in { -1.55, 1.55 } do
		for _, sz in { 0.28, 1.52 } do
			local wheel = m("Wheel", V(0.18, 0.32, 0.32), wf * CF(sx, 0.16, sz), "1E1C1E", plastic)
			wheel.Shape = Enum.PartType.Cylinder
		end
		m("CartPost", V(0.16, 2.55, 0.16), wf * CF(sx, 1.65, 0.9), brass, metal)
	end
	m("CartShelf", V(3.4, 0.14, 1.55), wf * CF(0, 1.65, 0.9), "5C544E", metal)
	m("CartTop", V(3.4, 0.16, 1.55), wf * CF(0, 2.85, 0.9), walnut, wood)
	m("TowelStack", V(1.2, 0.55, 1.0), wf * CF(-0.7, 2.0, 0.9), "EFE9DD", fabric)
	m("TowelStack", V(1.2, 0.55, 1.0), wf * CF(0.75, 2.0, 0.9), "DDD6C7", fabric)
	m("LinenBag", V(0.65, 1.7, 1.25), wf * CF(-1.95, 1.65, 0.9), "6C6858", fabric)
	m("SprayBottle", V(0.28, 0.65, 0.28), wf * CF(0.6, 3.25, 0.8), "4E8995", plastic)
	m("SoapJar", V(0.32, 0.42, 0.32), wf * CF(-0.3, 3.14, 0.85), cream, plastic)
end

function builders.GrandfatherClock(parent, wf, segmentTag)
	local m = mk(parent, segmentTag)
	m("ClockBase", V(2.0, 1.6, 1.4), wf * CF(0, 0.8, 0.75), walnut, wood)
	m("ClockBody", V(1.65, 4.1, 1.2), wf * CF(0, 3.65, 0.65), walnut, wood)
	m("ClockGlass", V(1.1, 3.3, 0.1), wf * CF(0, 3.65, 1.26), "B8C8CE", glass).Transparency = 0.55
	m("PendulumRod", V(0.08, 2.2, 0.08), wf * CF(0, 3.7, 1.1), brass, metal)
	local bob = m("PendulumBob", V(0.14, 0.55, 0.55), wf * CF(0, 2.55, 1.1) * angle(0, math.pi / 2, 0), brass, metal)
	bob.Shape = Enum.PartType.Cylinder
	m("ClockCrown", V(2.15, 1.85, 1.45), wf * CF(0, 6.62, 0.75), walnut, wood)
	m("ClockCap", V(2.3, 0.35, 1.6), wf * CF(0, 7.72, 0.8), "351C22", wood)
	local face = m("ClockFace", V(0.12, 1.25, 1.25), wf * CF(0, 6.62, 1.48) * angle(0, math.pi / 2, 0), "F4EAD3", plastic)
	face.Shape = Enum.PartType.Cylinder
	m("ClockHandH", V(0.07, 0.38, 0.05), wf * CF(0, 6.76, 1.56), "23181A", metal)
	m("ClockHandM", V(0.05, 0.52, 0.05), wf * CF(0.14, 6.62, 1.56) * angle(0, 0, -math.pi / 2), "23181A", metal)
end

function builders.PottedPlant(parent, wf, segmentTag)
	local m = mk(parent, segmentTag)
	local pot = m("Planter", V(1.65, 1.55, 1.55), wf * CF(0, 0.775, 0.9), "8D5C3E", Enum.Material.CeramicTiles)
	pot:SetAttribute("ThemeRole", "Wood")
	m("PlanterRim", V(1.85, 0.22, 1.75), wf * CF(0, 1.55, 0.9), brass, metal)
	m("Soil", V(1.5, 0.14, 1.4), wf * CF(0, 1.52, 0.9), "35281F", Enum.Material.Ground)
	m("Trunk", V(0.28, 1.8, 0.28), wf * CF(0, 2.4, 0.9), "5C402C", wood)
	local main = m("Leaves", V(2.0, 2.2, 1.65), wf * CF(0, 3.65, 0.9), "3A6949", Enum.Material.Grass)
	main.Shape = Enum.PartType.Ball
	local top = m("LeavesTop", V(1.3, 1.2, 1.25), wf * CF(0.25, 4.45, 0.85), "477D55", Enum.Material.Grass)
	top.Shape = Enum.PartType.Ball
end

function builders.LuggageCart(parent, wf, segmentTag)
	local m = mk(parent, segmentTag)
	m("LuggageDeck", V(3.4, 0.28, 1.65), wf * CF(0, 0.36, 0.9), "6E2D36", fabric)
	for _, sx in { -1.45, 1.45 } do
		local w = m("Wheel", V(0.2, 0.28, 0.28), wf * CF(sx, 0.14, 0.9), "1D1B1D", plastic)
		w.Shape = Enum.PartType.Cylinder
		m("RailPost", V(0.14, 3.55, 0.14), wf * CF(sx, 2.15, 0.9), brass, metal)
	end
	m("RailArch", V(3.04, 0.16, 0.16), wf * CF(0, 3.92, 0.9), brass, metal)
	m("SuitcaseLarge", V(2.0, 0.82, 1.3), wf * CF(-0.35, 0.91, 0.9), "5D3C2E", fabric)
	m("SuitcaseSmall", V(1.35, 0.62, 1.05), wf * CF(-0.2, 1.63, 0.88), "3F4C5A", fabric)
	m("Strap", V(0.12, 0.84, 1.34), wf * CF(-0.35, 0.91, 0.9), brass, metal)
	m("Bag", V(0.82, 0.68, 0.82), wf * CF(0.95, 0.84, 0.9), "7A563B", fabric)
end

function builders.WaterCooler(parent, wf, segmentTag)
	local m = mk(parent, segmentTag)
	m("CoolerBase", V(1.4, 3.0, 1.35), wf * CF(0, 1.5, 0.72), "C7CFD1", metal)
	m("CoolerRecess", V(0.92, 0.85, 0.22), wf * CF(0, 2.45, 1.32), "2C3A40", plastic)
	m("SpigotCold", V(0.12, 0.16, 0.22), wf * CF(-0.22, 2.75, 1.42), "4E8EC8", plastic)
	m("SpigotHot", V(0.12, 0.16, 0.22), wf * CF(0.22, 2.75, 1.42), "C45448", plastic)
	local jug = m("WaterJug", V(1.5, 1.15, 1.15), wf * CF(0, 3.75, 0.72) * angle(0, 0, math.pi / 2), "6AB3C9", glass)
	jug.Shape = Enum.PartType.Cylinder
	jug.Transparency = 0.35
	m("CupTube", V(0.28, 1.25, 0.28), wf * CF(0.84, 2.35, 0.72), "D6DADC", plastic)
end

function builders.VendingMachine(parent, wf, segmentTag, anchors, cellName)
	local m = mk(parent, segmentTag)
	m("VendingBody", V(3.4, 6.4, 1.65), wf * CF(0, 3.2, 0.86), "3D3642", metal)
	m("VendingTrim", V(3.52, 0.25, 1.75), wf * CF(0, 6.5, 0.88), brass, metal)
	local window = m("VendingWindow", V(2.2, 3.6, 0.12), wf * CF(-0.42, 4.1, 1.68), "C7DBE2", glass)
	window.Transparency = 0.45
	local glow = m("VendingLight", V(2.0, 0.18, 0.16), wf * CF(-0.42, 5.72, 1.56), "E4D2AE", Enum.Material.Neon)
	parts.Light(glow, 8, 0.35)
	for row = 1, 3 do
		for col = 1, 3 do
			local c = if (row + col) % 2 == 0 then "A64E46" else "52838A"
			m("Snack", V(0.45, 0.55, 0.35), wf * CF(-1.12 + col * 0.55, 2.75 + row * 0.95, 1.42), c, plastic)
		end
	end
	local coinPanel = m("CoinPanel", V(0.68, 2.2, 0.14), wf * CF(1.18, 4.0, 1.68), "242129", metal)
	coinPanel:SetAttribute("InteractiveKind", "VendingButton")
	coinPanel:SetAttribute("RoomKey", cellName)
	m("PickupBin", V(2.2, 0.85, 0.22), wf * CF(-0.42, 1.05, 1.66), "1B191F", metal)
	if typeof(anchors) == "Instance" then
		local vName = (cellName or "Cell") .. "_Vending"
		local vAnchor = interior.TinyAnchor(anchors, vName, wf * CF(-0.42, 1.15, 1.45), "торговый автомат", "Vending", cellName)
		vAnchor:SetAttribute("SegmentTag", segmentTag)
	end
end

function builders.CorridorBench(parent, wf, segmentTag)
	local m = mk(parent, segmentTag)
	for _, sx in { -1.85, 1.85 } do
		m("BenchLeg", V(0.28, 1.35, 1.25), wf * CF(sx, 0.675, 0.82), walnut, wood)
	end
	m("BenchSeat", V(4.2, 0.28, 1.45), wf * CF(0, 1.48, 0.85), walnut, wood)
	local cushion = m("BenchCushion", V(4.0, 0.28, 1.35), wf * CF(0, 1.76, 0.85), "6C333B", fabric)
	cushion:SetAttribute("ThemeRole", "Carpet")
	m("BenchBack", V(4.2, 1.2, 0.26), wf * CF(0, 2.38, 0.2), walnut, wood)
end

function builders.FireCabinet(parent, wf, segmentTag)
	local m = mk(parent, segmentTag)
	-- Dark recessed interior & open-front crimson cabinet box (z = 0.14..0.76, outer 1.75 x 2.70).
	m("CabinetBack", V(1.55, 2.5, 0.14), wf * CF(0, 3.85, 0.14), "1B1A1E", metal)
	m("CabinetSideL", V(0.10, 2.70, 0.62), wf * CF(-0.825, 3.85, 0.45), "8B2A2B", metal)
	m("CabinetSideR", V(0.10, 2.70, 0.62), wf * CF(0.825, 3.85, 0.45), "8B2A2B", metal)
	m("CabinetTop", V(1.55, 0.10, 0.62), wf * CF(0, 5.15, 0.45), "8B2A2B", metal)
	m("CabinetBottom", V(1.55, 0.10, 0.62), wf * CF(0, 2.55, 0.45), "8B2A2B", metal)
	-- Thin brass perimeter frame strips (no solid front slab).
	m("CabinetFrameTop", V(1.75, 0.12, 0.08), wf * CF(0, 5.14, 0.78), brass, metal)
	m("CabinetFrameBottom", V(1.75, 0.12, 0.08), wf * CF(0, 2.56, 0.78), brass, metal)
	m("CabinetFrameLeft", V(0.12, 2.46, 0.08), wf * CF(-0.815, 3.85, 0.78), brass, metal)
	m("CabinetFrameRight", V(0.12, 2.46, 0.08), wf * CF(0.815, 3.85, 0.78), brass, metal)
	-- Extinguisher assembly clearly visible inside.
	local ext = m("Extinguisher", V(1.5, 0.62, 0.62), wf * CF(0, 3.55, 0.44) * angle(0, 0, math.pi / 2), "C92424", plastic)
	ext.Shape = Enum.PartType.Cylinder
	m("Valve", V(0.26, 0.34, 0.26), wf * CF(0, 4.42, 0.44), "232328", metal)
	m("Hose", V(0.10, 0.95, 0.10), wf * CF(0.36, 3.92, 0.44), "18181C", plastic)
	m("Gauge", V(0.18, 0.18, 0.08), wf * CF(0, 4.25, 0.66), "F0ECE2", plastic)
	-- Clear glass front pane.
	local glassPane = m("CabinetGlass", V(1.42, 2.34, 0.04), wf * CF(0, 3.85, 0.79), "DAE6EA", glass)
	glassPane.Transparency = 0.68
	glassPane.CanCollide = false
end

function CorridorProps.Place(model: Model, cell: any, center: Vector3, anchors: { any }, segmentTag: string, rng: Random?): Model?
	if not cell or cell.IsStair or cell.IsExit or cell.IsAtrium then return nil end
	local r = rng or Random.new(1)
	local roomByDir = {}
	if cell.Rooms then
		for _, rm in cell.Rooms do
			roomByDir[rm.Dir] = true
		end
	end
	local eligible = {}
	for _, dirName in { "N", "E", "S", "W" } do
		if not (cell.Edges and cell.Edges[dirName]) and not roomByDir[dirName] then
			table.insert(eligible, dirName)
		end
	end
	if #eligible == 0 then return nil end

	local chosenDir = eligible[r:NextInteger(1, #eligible)]
	local kind = PROP_KINDS[r:NextInteger(1, #PROP_KINDS)]
	local baseCF = if typeof(center) == "CFrame" then center else CF(center)
	local wf = wallInnerFrame(baseCF, chosenDir)

	local propModel = Instance.new("Model")
	propModel.Name = "CorridorProp_" .. kind
	propModel:SetAttribute("PropKind", kind)
	propModel:SetAttribute("WallDir", chosenDir)
	propModel:SetAttribute("IsTall", TALL_PROPS[kind] == true)
	propModel:SetAttribute("SegmentTag", segmentTag)
	local folder = model:FindFirstChild("CorridorProps")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "CorridorProps"
		folder.Parent = model
	end
	propModel.Parent = folder

	local cellName = "Cell" .. tostring(cell.Level or 1) .. "_" .. tostring(cell.GX or 0) .. "_" .. tostring(cell.GZ or 0)
	builders[kind](propModel, wf, segmentTag, anchors, cellName)
	return propModel
end

return CorridorProps
