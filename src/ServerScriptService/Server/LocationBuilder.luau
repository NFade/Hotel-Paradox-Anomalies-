local interior = require(script.Parent.Interior)
local wings = require(script.Parent.WingBuilder)
local doors = require(script.Parent.Doors)
local parts = require(script.Parent.Parts)
local graph = require(script.Parent.FloorGraphGenerator)
local themeApplier = require(script.Parent.ThemeApplier)
local stairBuilder = require(script.Parent.StairBuilder)
local corridorProps = require(script.Parent.CorridorProps)
local interactiveProps = require(script.Parent.InteractiveProps)
local archDetail = require(script.Parent.ArchDetail)
local V, CF, angle = Vector3.new, CFrame.new, CFrame.Angles
local brass = "BD9765"
local neon = Enum.Material.Neon
local CORRIDOR_HALF = 6.0
local LARGE_HALF = 11.5
local WALL_T = 1.0
local WALL_H = 10.0
local TRIM_T = 0.08
local TRIM_PROUD = 0.02
local HUB_CARPET = 5.6
local WING_WALL_COLORS = {
	Laundry = "526967",
	Dining = "5A3540",
	Storage = "494957",
	Backrooms = "837847",
	Poolrooms = "537F91",
	Radiation = "3B5042",
	Rift = "4F315A",
	Void = "06060C",
}
local BIOME_WINGS = {
	Backrooms = true,
	Poolrooms = true,
	Radiation = true,
	Rift = true,
	Void = true,
}
local Builder = {}

local function folder(parent, name)
	local existing = parent:FindFirstChild(name)
	if existing then return existing end
	local result = Instance.new("Folder")
	result.Name = name
	result.Parent = parent
	return result
end

local function dirVec(dirName)
	local d = graph.Dirs[dirName]
	return V(d.DX, 0, -d.DZ)
end

-- Local -Z points outward along dirName.
local function faceFrame(center, dirName, dist)
	local dv = dirVec(dirName)
	return center * CFrame.lookAt(dv * dist, dv * (dist + 1))
end

-- Local +Z points outward along dirName (into an attached room), local -Z points into the corridor.
local function outwardRoomFrame(center, dirName, dist)
	local dv = dirVec(dirName)
	return center * CFrame.lookAt(dv * dist, dv * (dist - 1))
end

local function block(parent, name, size, cf, color, mat, role, segmentTag)
	local p = parts.Block(parent, name, size, cf, color, mat)
	if role then p:SetAttribute("ThemeRole", role) end
	if segmentTag then p:SetAttribute("SegmentTag", segmentTag) end
	return p
end

local function tagProp(part, propType)
	part:SetAttribute("ThemeProp", propType)
	return part
end

local function addBoundaryLink(parent, frame, fromZ, toZ)
	local p = parts.Marker(parent, "CorridorLink", frame)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = V(0, 0.3, fromZ), V(0, 0.3, toZ)
	a0.Parent, a1.Parent = p, p
	local link = Instance.new("PathfindingLink")
	link.Attachment0, link.Attachment1 = a0, a1
	link.IsBidirectional = true
	link.Parent = p
end

local function buildWallOpening(model, wallFrame, wallWidth, openingWidth, wallColor, segmentTag)
	local sideW = (wallWidth - openingWidth) / 2
	if sideW > 0.05 then
		for _, s in { -1, 1 } do
			local segFrame = wallFrame * CF(s * (openingWidth / 2 + sideW / 2), 0, 0)
			local seg = block(model, "Wall", V(sideW, WALL_H, WALL_T), segFrame * CF(0, WALL_H / 2, 0), wallColor, nil, "Wall", segmentTag)
			archDetail.WallMillwork(model, segFrame * CF(-s * 0.08, 0, 0), sideW + 0.16, segmentTag)
			if openingWidth > 6.5 then
				local jambFrame = wallFrame * CF(s * (openingWidth / 2), 0, 0.08) * angle(0, -s * math.pi / 2, 0)
				archDetail.WallMillwork(model, jambFrame, WALL_T + 0.16, segmentTag, { FaceZ = 0, InwardSign = 1 })
			end
			seg.CanCollide = true
		end
	end
end

local function buildExitWall(model, center, exitDir, wallColor, segmentTag)
	-- Exit elevator front face sits flush at d = 5.5 (inside wall plane d = 5.5..6.5) facing corridor (-Z_local).
	local ef = outwardRoomFrame(center, exitDir, CORRIDOR_HALF - WALL_T / 2)
	local doorCenterZ = WALL_T / 2
	local door = parts.Block(model, "ExitElevator", V(5.2, 7.8, WALL_T), ef * CF(0, 3.9, doorCenterZ), "2A2D36", Enum.Material.Metal)
	door:SetAttribute("SegmentTag", segmentTag)
	parts.Label(door, "EXIT ELEVATOR\nLOCKED", "E8C87A")

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ExitPrompt"
	prompt.ObjectText = "Лифт"
	prompt.ActionText = "Заперто (найдите аномалию)"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 8.5
	prompt.RequiresLineOfSight = false
	prompt.ClickablePrompt = true
	prompt:SetAttribute("PromptAnim", "Quick")
	prompt.Parent = door

	-- Ornate sliding-door center seam & brushed brass jambs (non-colliding so hitbox touches ExitElevator cleanly).
	local seam = parts.Block(model, "ElevatorSeam", V(0.1, 7.6, 0.06), ef * CF(0, 3.9, -0.03), "12141A", Enum.Material.Metal)
	seam.CanCollide = false
	seam:SetAttribute("SegmentTag", segmentTag)
	for _, dx in { -2.69, 2.69 } do
		local frame = parts.Block(model, "ExitFrame", V(0.18, 7.8, 1.1), ef * CF(dx, 3.9, doorCenterZ), brass, Enum.Material.Metal)
		frame.CanCollide = false
		frame:SetAttribute("SegmentTag", segmentTag)
	end
	local lintel = parts.Block(model, "ExitLintel", V(5.56, 0.28, 1.1), ef * CF(0, 7.94, doorCenterZ), brass, Enum.Material.Metal)
	lintel:SetAttribute("SegmentTag", segmentTag)

	-- Floor indicator bar above lintel (warm amber locked state; ShiftManager flips color when unlocked).
	local indicator = parts.Block(model, "ExitIndicator", V(1.8, 0.42, 0.16), ef * CF(0, 8.42, -0.08), "D4A359", neon)
	indicator.CanCollide = false
	indicator:SetAttribute("SegmentTag", segmentTag)
	parts.Light(indicator, 9, 0.4)

	-- Call button plate on right flank.
	local callPlate = parts.Block(model, "ElevatorCallPanel", V(0.42, 0.85, 0.1), ef * CF(3.35, 4.3, -0.05), brass, Enum.Material.Metal)
	callPlate.CanCollide = false
	callPlate:SetAttribute("SegmentTag", segmentTag)
	local callBtn = parts.Block(model, "ElevatorCallButton", V(0.16, 0.16, 0.06), ef * CF(3.35, 4.3, -0.11), "D4A359", neon)
	callBtn.CanCollide = false
	callBtn:SetAttribute("SegmentTag", segmentTag)
	local targetRef = Instance.new("ObjectValue")
	targetRef.Name = "TargetPrimary"
	targetRef.Value = callBtn
	targetRef.Parent = prompt

	-- Surrounding wall segments strictly fitted between corner pillars (±5.5) with zero overlap/Z-fighting.
	for _, s in { -1, 1 } do
		local flankW = 5.5 - 2.78
		local flankX = s * (2.78 + flankW / 2)
		block(model, "Wall", V(flankW, WALL_H, WALL_T), ef * CF(flankX, WALL_H / 2, doorCenterZ), wallColor, nil, "Wall", segmentTag)
		-- ef inner face is at z_local = 0 with corridor direction along -Z_local.
		archDetail.WallMillwork(model, ef * CF(flankX, 0, 0), flankW, segmentTag, {
			SkipPilasters = true,
			SkipWainscot = true,
			FaceZ = 0,
			InwardSign = -1,
		})
	end
	block(model, "Wall", V(5.56, WALL_H - 8.08, WALL_T), ef * CF(0, 8.08 + (WALL_H - 8.08) / 2, doorCenterZ), wallColor, nil, "Wall", segmentTag)
	-- Upper brass trim on corridor face (d = 5.48, proud by 0.02, matching full 11.0 width).
	block(model, "Trim", V(11.0, 0.2, TRIM_T), ef * CF(0, 8.8, -TRIM_PROUD), brass, Enum.Material.Metal, "Trim", segmentTag)
	return ef
end

local function attachRoom(model, anchors, location, cellCenter, roomSpec, isLarge, cellTag)
	local isWing = roomSpec.Kind ~= "Bedroom" and roomSpec.Kind ~= "Bathroom"
	local roomTag = if isWing then "Wing:" .. roomSpec.Kind else "Room:" .. tostring(roomSpec.Id)
	local fOut = outwardRoomFrame(cellCenter, roomSpec.Dir, 12.5)
	-- Recessed alcove connecting standard corridor inner wall (d = 6.0) to room front wall (d = 12.0).
	if not isLarge then
		local alcCenter = outwardRoomFrame(cellCenter, roomSpec.Dir, 9.0)
		local alcWallCenter = outwardRoomFrame(cellCenter, roomSpec.Dir, 9.25)
		local alcTrimCenter = outwardRoomFrame(cellCenter, roomSpec.Dir, 8.71)
		block(model, "AlcoveFloor", V(7.0, 0.5, 6.0), alcCenter * CF(0, -0.25, 0), "382B32", Enum.Material.WoodPlanks, "Floor", cellTag)
		block(model, "AlcoveCeiling", V(7.0, 0.5, 6.0), alcCenter * CF(0, 10.25, 0), "242135", nil, "Ceiling", cellTag)
		for _, s in { -1, 1 } do
			block(model, "AlcoveWall", V(WALL_T, WALL_H, 5.5), alcWallCenter * CF(s * 3.5, WALL_H / 2, 0), location.Wall, nil, "Wall", cellTag)
			-- Inward-facing alcove millwork spanning d = 5.42..12.0 (width = 6.58) mitering cleanly with corridor wall trim.
			local alcWallFrame = alcTrimCenter * CF(s * 3.5, 0, 0) * angle(0, -s * math.pi / 2, 0)
			archDetail.WallMillwork(model, alcWallFrame, 6.58, cellTag, { FaceZ = WALL_T / 2, InwardSign = 1 })
		end
	end
	-- Continuous carpet runner spanning d = 2.8..12.0 (center d = 7.4) with zero gap/overlap against hub carpet.
	block(model, "AlcoveCarpet", V(4.4, 0.06, 9.2), outwardRoomFrame(cellCenter, roomSpec.Dir, 7.4) * CF(0, 0.03, 0), location.Carpet, Enum.Material.Fabric, "Carpet", cellTag)

	-- Seal 0.5-stud floor/ceiling threshold directly inside the doorway (d = 12.0..12.5).
	block(model, "ThresholdFloor", V(4.7, 0.5, 0.5), fOut * CF(0, -0.25, -0.25), "382B32", Enum.Material.WoodPlanks, "Floor", roomTag)
	block(model, "ThresholdCeiling", V(4.7, 0.5, 0.5), fOut * CF(0, 10.25, -0.25), "242135", nil, "Ceiling", roomTag)

	-- Full-width sealed front wall & doorway at d = 12.0..13.0 (center d = 12.5).
	local wingSeed = (model:GetAttribute("LayoutSeed") or 1) + roomSpec.GX * 31 + roomSpec.GZ * 17
	local leftOuter = -(roomSpec.Width / 2 + 0.5)
	local rightOuter = roomSpec.Width / 2 + 0.5
	if isWing and wings.EntrySpan then
		leftOuter, rightOuter = wings.EntrySpan(roomSpec.Kind, wingSeed)
	end
	local leftW = -2.35 - leftOuter
	local leftX = leftOuter + leftW / 2
	local rightW = rightOuter - 2.35
	local rightX = 2.35 + rightW / 2
	local frontSegs = {
		{ W = leftW, X = leftX },
		{ W = rightW, X = rightX },
	}

	local isBiome = BIOME_WINGS[roomSpec.Kind] == true
	local isBathroom = roomSpec.Kind == "Bathroom"
	local frontColor = if isBiome then WING_WALL_COLORS[roomSpec.Kind] else location.Wall
	local frontWalls = {}
	if isBiome then
		-- Corridor-side disguised facade (0.5 thick at z = -0.25) themed by ThemeApplier.
		block(model, "CorridorLintel", V(4.7, 2.1, 0.5), fOut * CF(0, 8.95, -0.25), location.Wall, nil, "Wall", roomTag)
		-- Interior biome wall (0.5 thick at z = +0.25) reparented into wingModel after wings.Build.
		local biomeLintel = block(model, "BiomeLintel", V(4.7, 2.1, 0.5), fOut * CF(0, 8.95, 0.25), frontColor, nil, nil, roomTag)
		table.insert(frontWalls, biomeLintel)
		for _, seg in frontSegs do
			if seg.W > 0.05 then
				block(model, "CorridorFacade", V(seg.W, WALL_H, 0.5), fOut * CF(seg.X, WALL_H / 2, -0.25), location.Wall, nil, "Wall", roomTag)
				local fw = block(model, "FrontWall", V(seg.W, WALL_H, 0.5), fOut * CF(seg.X, WALL_H / 2, 0.25), frontColor, nil, nil, roomTag)
				table.insert(frontWalls, fw)
			end
		end
	elseif isBathroom then
		-- Corridor-side facade (0.5 thick at z = -0.25) follows the hotel theme; interior (z = +0.25) matches bathroom ceramic tiles.
		local bathTileColor = if roomSpec.Variant == "VintageTile" then "4F6F6D" else "57777A"
		block(model, "CorridorLintel", V(4.7, 2.1, 0.5), fOut * CF(0, 8.95, -0.25), location.Wall, nil, "Wall", roomTag)
		block(model, "TileLintel", V(4.7, 2.1, 0.5), fOut * CF(0, 8.95, 0.25), bathTileColor, Enum.Material.CeramicTiles, "Tile", roomTag)
		for _, seg in frontSegs do
			if seg.W > 0.05 then
				block(model, "CorridorFacade", V(seg.W, WALL_H, 0.5), fOut * CF(seg.X, WALL_H / 2, -0.25), location.Wall, nil, "Wall", roomTag)
				block(model, "FrontWall", V(seg.W, WALL_H, 0.5), fOut * CF(seg.X, WALL_H / 2, 0.25), bathTileColor, Enum.Material.CeramicTiles, "Tile", roomTag)
			end
		end
	else
		block(model, "Lintel", V(4.7, 2.1, WALL_T), fOut * CF(0, 8.95, 0), location.Wall, nil, "Wall", roomTag)
		for _, seg in frontSegs do
			if seg.W > 0.05 then
				block(model, "FrontWall", V(seg.W, WALL_H, WALL_T), fOut * CF(seg.X, WALL_H / 2, 0), location.Wall, nil, "Wall", roomTag)
			end
		end
	end
	for _, s in { -1, 1 } do
		block(model, "DoorFrame", V(0.25, 7.9, 1.1), fOut * CF(s * 2.35, 3.95, 0), brass, Enum.Material.Metal, "Trim", roomTag)
	end
	archDetail.DoorCasing(model, fOut, 4.7, 7.9, roomTag, isBiome)
	local label = block(model, "BranchPlaque", V(5.2, 1.15, 0.22), fOut * CF(0, 8.85, -0.62), "231C31")
	parts.Label(label, roomSpec.Label, "FFE8BB")
	local door = doors.Build(model.Doors, fOut, roomSpec.Id, roomSpec.Label)
	door:SetAttribute("RoomKind", roomSpec.Kind)
	door:SetAttribute("RoomWidth", roomSpec.Width)
	door:SetAttribute("RoomDepth", roomSpec.Depth)
	if roomSpec.Variant then
		door:SetAttribute("RoomVariant", roomSpec.Variant)
	end
	label.Parent = door
	if roomSpec.Kind == "Bedroom" then
		interior.Bedroom(model, fOut, roomSpec.Id, location, anchors, roomTag, roomSpec.Variant)
	elseif roomSpec.Kind == "Bathroom" then
		interior.Bathroom(model, fOut, anchors, roomSpec.Id, roomTag, roomSpec.Variant)
	else
		wings.Build(model, fOut, roomSpec.Kind, anchors, door, roomSpec.Level, wingSeed)
		if isBiome then
			local wingModel = model:FindFirstChild(roomSpec.Kind)
			if wingModel then
				for _, fw in frontWalls do
					fw.Parent = wingModel
				end
			end
		end
	end
end

local function buildCell(model, anchors, location, cell, plan, corridorCount)
	local CELL, PITCH = graph.CELL, graph.PITCH
	local level = cell.Level
	local center = CF(cell.GX * CELL, (level - 1) * PITCH, -cell.GZ * CELL)
	local isLarge = cell.IsAtrium or cell.IsStair
	local half = if isLarge then LARGE_HALF else CORRIDOR_HALF
	local slabSpan = if isLarge then 24.0 else 12.0
	local innerW = if isLarge then 22.0 else 11.0
	local cellTag = "Cell:" .. level .. ":" .. cell.Key
	if isLarge then
		model:SetAttribute("LargeCell_" .. level .. "_" .. cell.GX .. "_" .. cell.GZ, true)
	end

	-- Floor & ceiling slabs (StairBuilder emits the 3 split L1-ceiling/L2-floor slabs for StairSegment).
	if not (cell.IsStair and level == 2) then
		block(model, "CorridorFloor", V(slabSpan, 0.5, slabSpan), center * CF(0, -0.25, 0), "382B32", Enum.Material.WoodPlanks, "Floor", cellTag)
	end
	if not (cell.IsStair and level == 1) then
		block(model, "CorridorCeiling", V(slabSpan, 0.5, slabSpan), center * CF(0, 10.25, 0), "242135", nil, "Ceiling", cellTag)
	end

	-- 4 Corner pillars sealing wall intersections with zero overlap.
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			block(model, "CornerPillar", V(WALL_T, WALL_H, WALL_T), center * CF(sx * half, WALL_H / 2, sz * half), location.Wall, nil, "Wall", cellTag)
		end
	end

	-- Continuous central carpet hub ([-2.8, +2.8]) & ceiling fixture.
	if not cell.IsStair then
		block(model, "Carpet", V(HUB_CARPET, 0.06, HUB_CARPET), center * CF(0, 0.03, 0), location.Carpet, Enum.Material.Fabric, "Carpet", cellTag)
	end
	if not (cell.IsStair and level == 1) then
		local lamp = parts.Block(model, "Pendant", V(if isLarge then 5 else 2.8, 0.25, if isLarge then 1.6 else 1.1), center * CF(0, 9.55, 0), "CCB595", neon)
		lamp:SetAttribute("SegmentTag", cellTag)
		tagProp(lamp, "CeilingDecor")
		parts.Light(lamp, if isLarge then 22 else 16, if isLarge then 0.95 else 0.65)
		if cell.IsAtrium then
			archDetail.CeilingBeams(model, center, innerW, innerW, cellTag, { OffsetsZ = { -5.5, 5.5 } })
		end
	else
		-- StairSegment L1 has a solid ceiling slab (SlabE) away from FlightSide; center a themed fixture there.
		local away = if cell.FlightSide then -dirVec(cell.FlightSide) * 3.0 else V(0, 0, 0)
		local lamp = parts.Block(model, "Pendant", V(4.2, 0.25, 1.5), center * CF(away.X, 9.55, away.Z), "CCB595", neon)
		lamp:SetAttribute("SegmentTag", cellTag)
		tagProp(lamp, "CeilingDecor")
		parts.Light(lamp, 24, 1.0)
	end

	-- Place compact wall-tucked corridor prop first so tall props skip overlapping wall paintings.
	local tallPropDir = nil
	if not cell.IsAtrium and not cell.IsStair and not cell.IsExit then
		local baseSeed = model:GetAttribute("LayoutSeed") or 1
		local propRng = Random.new(baseSeed + level * 10007 + cell.GX * 97 + cell.GZ * 313)
		local placedProp = corridorProps.Place(model, cell, center, anchors, cellTag, propRng)
		if placedProp and placedProp:GetAttribute("IsTall") then
			tallPropDir = placedProp:GetAttribute("WallDir")
		end
	end

	-- Map rooms by direction for fast wall-opening lookup.
	local roomByDir = {}
	for _, r in cell.Rooms do roomByDir[r.Dir] = r end

	for _, dirName in { "N", "E", "S", "W" } do
		local fFace = faceFrame(center, dirName, half)
		if cell.Edges[dirName] then
			if isLarge then
				-- Large cells already span to ±12.0; opening matches CORRIDOR_INNER (11.0) flush.
				buildWallOpening(model, fFace, innerW, 11.0, location.Wall, cellTag)
			else
				-- Open corridor arm floor/ceiling strictly spanning d = 6.0..12.0 (center d = 9.0).
				local armCenter = faceFrame(center, dirName, 9.0)
				block(model, "CorridorFloor", V(12.0, 0.5, 6.0), armCenter * CF(0, -0.25, 0), "382B32", Enum.Material.WoodPlanks, "Floor", cellTag)
				block(model, "CorridorCeiling", V(12.0, 0.5, 6.0), armCenter * CF(0, 10.25, 0), "242135", nil, "Ceiling", cellTag)
				-- Arm walls strictly spanning d = 6.5..12.0 (center d = 9.25) so zero overlap with corner pillars.
				local armWallCenter = faceFrame(center, dirName, 9.25)
				-- Millwork spans d = 5.42..12.0 (center d = 8.71) to miter cleanly at CornerPillar outer corners.
				local armTrimCenter = faceFrame(center, dirName, 8.71)
				for _, s in { -1, 1 } do
					block(model, "Wall", V(WALL_T, WALL_H, 5.5), armWallCenter * CF(s * CORRIDOR_HALF, WALL_H / 2, 0), location.Wall, nil, "Wall", cellTag)
					-- Rotate so local +Z points inward (-s, 0, 0) toward arm centerline; inner face is at FaceZ = WALL_T / 2.
					local armWallFrame = armTrimCenter * CF(s * CORRIDOR_HALF, 0, 0) * angle(0, -s * math.pi / 2, 0)
					archDetail.WallMillwork(model, armWallFrame, 6.58, cellTag, { SkipPilasters = true, FaceZ = WALL_T / 2, InwardSign = 1 })
				end
			end
			-- Continuous arm carpet spanning d = 2.8..12.0 (center d = 7.4, y = 0.03).
			if not cell.IsStair then
				block(model, "Carpet", V(HUB_CARPET, 0.06, 9.2), faceFrame(center, dirName, 7.4) * CF(0, 0.03, 0), location.Carpet, Enum.Material.Fabric, "Carpet", cellTag)
			end
			-- Place seam PathfindingLink once per undirected edge.
			if dirName == "N" or dirName == "E" then
				addBoundaryLink(model, faceFrame(center, dirName, 12), 2.5, -2.5)
			end
		elseif roomByDir[dirName] then
			buildWallOpening(model, fFace, innerW, 6.0, location.Wall, cellTag)
		elseif cell.IsExit and dirName == cell.ExitDir then
			local ef = buildExitWall(model, center, cell.ExitDir, location.Wall, cellTag)
			local far = interior.Anchor(anchors, "Far", ef * CF(0, 0.1, -3.5) * angle(0, math.pi, 0), "коридор у выходов", "Corridor", "Far", "Medium", false)
			far:SetAttribute("Level", 1)
			parts.Marker(model, "ExitPivot", ef * CF(0, 3, -3.5))
		else
			-- Closed solid wall fitting strictly between corner pillars.
			block(model, "Wall", V(innerW, WALL_H, WALL_T), fFace * CF(0, WALL_H / 2, 0), location.Wall, nil, "Wall", cellTag)
			archDetail.WallMillwork(model, fFace, innerW, cellTag)
			-- Decor slots sit INSIDE the corridor (+Z_local from fFace wall center) facing inward.
			if not (cell.IsStair and dirName == cell.FlightSide) and not (cell.IsAtrium and dirName == "E") and dirName ~= tallPropDir then
				local decorAnchor = parts.Marker(model, "WallLampSlot", fFace * CF(-3.2, 6.2, 0.55) * angle(0, math.pi, 0))
				tagProp(decorAnchor, "WallLamp")
				if not cell.IsAtrium or level == 2 then
					interior.Painting(model, fFace * CF(1.6, 6.0, 0.62) * angle(0, math.pi, 0), location.Carpet, cellTag)
				end
			end
		end
	end

	-- Special cell interiors & anchors.
	if cell.IsAtrium and level == 1 then
		interior.AtriumReception(model, location, anchors, center)
		if cell.Edges.N then
			local plaque = block(model, "FloorPlaque", V(11, 1.4, 0.35), center * CF(0, 8.9, -10.75) * angle(0, math.pi, 0), "242135", nil, nil, cellTag)
			parts.Label(plaque, "1  /  " .. location.Name, "FFE5B5")
		end
	elseif cell.IsAtrium and level == 2 then
		interior.AtriumLounge(model, location, anchors, center, cellTag)
	end

	if cell.IsStair and level == 1 then
		stairBuilder.Build(model, center, cell.FlightSide, location, "Stair:" .. cell.Key)
	end

	-- Extra corridor & corner anchors for multi-anomaly floors, Golden Key, and theme decor.
	if not cell.IsAtrium and not cell.IsStair and not cell.IsExit then
		corridorCount[level] += 1
		local idx = corridorCount[level]
		local name = if level == 1 and idx == 1 then "Corridor"
			elseif level == 2 and idx == 1 then "UpperFar"
			else "Corridor" .. level .. "_" .. idx
		local anchor = interior.Anchor(anchors, name, center * CF(0, 0.1, 0), "коридор (" .. cell.Type .. ")", "Corridor", name, "Medium", false)
		anchor:SetAttribute("Level", level)
		if idx <= 2 then
			local c1 = parts.Marker(model, "CornerDecorSlot", center * CF(-4.2, 0, -4.2))
			tagProp(c1, "CornerDecor")
			interior.HiddenAnchor(anchors, name .. "_FloorCorner", center * CF(-4.1, 0.08, -4.1),
				"коридор, угол у пола", "FloorCorner", name)
			interior.HiddenAnchor(anchors, name .. "_CeilingCorner", center * CF(4.1, 9.92, 4.1) * angle(0, 0, math.pi),
				"коридор, угол у потолка", "CeilingCorner", name)
		end
	end

	-- Build attached rooms/wings.
	for _, r in cell.Rooms do
		attachRoom(model, anchors, location, center, r, isLarge, cellTag)
	end
end

function Builder.Plan(location, seed, options)
	return graph.Plan(location, seed, options)
end

function Builder.Generate(location, seed, theme, options)
	local plan = graph.Plan(location, seed, options)
	local model = Instance.new("Model")
	model.Name = location.Id
	model:SetAttribute("Biome", "Hotel")
	model:SetAttribute("Tier", location.Tier)
	model:SetAttribute("LayoutSeed", seed)
	model:SetAttribute("RouteShape", plan.RouteShape)
	model:SetAttribute("SegmentCount", #plan.Cells[1] + #plan.Cells[2])
	folder(model, "Doors")
	folder(model, "Wardrobes")
	local anchors = folder(model, "AnomalyAnchor")

	local corridorCount = { [1] = 0, [2] = 0 }
	for level = 1, 2 do
		for _, cell in plan.Cells[level] do
			buildCell(model, anchors, location, cell, plan, corridorCount)
		end
	end

	for _, anchor in anchors:GetChildren() do
		local level = anchor:GetAttribute("Level") or (if anchor.Position.Y >= graph.PITCH then 2 else 1)
		anchor:SetAttribute("Level", level)
		local prefix = level .. "-й этаж, "
		local zone = anchor:GetAttribute("Zone") or "коридор"
		if not string.find(zone, "-й этаж,", 1, true) then
			anchor:SetAttribute("Zone", prefix .. zone)
		end
		local publicZone = anchor:GetAttribute("PublicZone")
		if publicZone and not string.find(publicZone, "-й этаж,", 1, true) then
			anchor:SetAttribute("PublicZone", prefix .. publicZone)
		end
	end

	model.PrimaryPart = parts.Marker(model, "EntryPivot", CF(0, 3.5, 4))
	if theme then
		themeApplier.Apply(model, theme)
	end
	return model
end

function Builder.Place(model, slot, alternate, owner)
	model:PivotTo(CF(slot * 700, 35.5, if alternate then -700 else -1400))
	doors.Bind(model, owner)
	interactiveProps.Bind(model, if owner then owner.UserId else nil)
end

return Builder
