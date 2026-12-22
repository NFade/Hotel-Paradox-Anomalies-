if not game:GetService("RunService"):IsStudio() or game.PlaceId ~= 0 then return end
local pathfinding = game:GetService("PathfindingService")
local server = game.ServerScriptService.Server
local builder = require(server.LocationBuilder)
local wings = require(server.WingBuilder)
local spawnAnomaly = require(server.AnomalySpawner)
local chase = require(server.Chase)
local configs = game.ReplicatedStorage.Shared.Configs
local normal = require(configs.RarityConfig).Modifiers[1]
local locationsConfig = require(configs.LocationsConfig)

local EPS = 0.15
local AUDIT_LOCATION_IDS = {
	"Hotel_Corridor_A",
	"Hotel_Corridor_B",
	"Hotel_Expanded_Promenade",
	"Hotel_Rare_Aquatic",
	"Hotel_Epic_Drowned",
	"Hotel_Epic_Threshold",
	"Hotel_Mythic_Paradox",
}
local AUDIT_SEEDS = {
	1, 7, 17, 41,
	48271, 96542, 144813, 193084,
	241355, 289626, 337897, 386168,
	110159319,
}
local SKIP_CONTAINERS = {
	ThemeDecor = true,
	Anomalies = true,
	GoldenKey13 = true,
	AnomalyAnchor = true,
	Doors = true,
	Wardrobes = true,
}
local SKIP_NAMES = {
	Carpet = true,
	Trim = true,
	WallLampSlot = true,
	CornerDecorSlot = true,
	PaintingAnchor = true,
}
local MILLWORK_NAMES = {
	Baseboard = true,
	BaseboardCap = true,
	Wainscot = true,
	WainscotStile = true,
	ChairRail = true,
	Cornice = true,
	CorniceFillet = true,
	Pilaster = true,
	PilasterBase = true,
	PilasterCap = true,
	CeilingBeam = true,
	BeamBracket = true,
	DoorCasing = true,
	PlinthBlock = true,
	CasingRosette = true,
	PedimentBar = true,
}
for name in MILLWORK_NAMES do
	SKIP_NAMES[name] = true
end

local pursuer, wanderingGhost
for _, entry in require(configs.AnomaliesConfig) do
	if entry.Id == "Pursuer" then pursuer = entry end
	if entry.Id == "WanderingGhost" then wanderingGhost = entry end
end
local locationsById = {}
for _, entry in locationsConfig do
	locationsById[entry.Id] = entry
end
local location = locationsById["Hotel_Expanded_Promenade"]

-- Exact world-space AABB from all 8 corners of an oriented BasePart.
local function boxAABB(cf, size)
	local sx, sy, sz = size.X * 0.5, size.Y * 0.5, size.Z * 0.5
	local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
	local ex = math.abs(r.X) * sx + math.abs(u.X) * sy + math.abs(l.X) * sz
	local ey = math.abs(r.Y) * sx + math.abs(u.Y) * sy + math.abs(l.Y) * sz
	local ez = math.abs(r.Z) * sx + math.abs(u.Z) * sy + math.abs(l.Z) * sz
	local p = cf.Position
	return p.X - ex, p.X + ex, p.Y - ey, p.Y + ey, p.Z - ez, p.Z + ez
end

local function worldAABB(part)
	return boxAABB(part.CFrame, part.Size)
end

local function localAABB(frame, part)
	return boxAABB(frame:ToObjectSpace(part.CFrame), part.Size)
end

local function fmtBounds(e)
	return string.format("[(%.2f,%.2f,%.2f)..(%.2f,%.2f,%.2f)]", e.minX, e.minY, e.minZ, e.maxX, e.maxY, e.maxZ)
end

local function isSkipped(model, part)
	if not part:IsA("BasePart") then return true end
	if part.Transparency >= 0.99 then return true end
	if SKIP_NAMES[part.Name] then return true end
	local sz = part.Size
	if sz.Y <= EPS or math.min(sz.X, sz.Z) <= EPS then return true end
	local cur = part.Parent
	while cur and cur ~= model do
		if SKIP_CONTAINERS[cur.Name] then return true end
		cur = cur.Parent
	end
	return false
end

local function isInCorridorProps(model, part)
	local cur = part.Parent
	while cur and cur ~= model do
		if cur.Name == "CorridorProps" then return true end
		cur = cur.Parent
	end
	return false
end

local function getSegmentTag(model, part)
	local tag = part:GetAttribute("SegmentTag")
	if typeof(tag) == "string" and tag ~= "" then return tag, true end
	if isInCorridorProps(model, part) then
		local propParent = part.Parent
		local propName = if propParent and propParent.Name ~= "CorridorProps" then propParent.Name else part.Name
		return "CorridorProp:" .. tostring(propName), false
	end
	local cur = part.Parent
	while cur and cur ~= model do
		if cur:IsA("Model") then
			return "Wing:" .. cur.Name, false
		elseif cur:IsA("Folder") and cur.Name == "Stairs" then
			return "Stair:untagged", false
		end
		cur = cur.Parent
	end
	return "Untagged", false
end

local function roomTag(roomSpec)
	if roomSpec.Kind == "Bedroom" or roomSpec.Kind == "Bathroom" then
		return "Room:" .. tostring(roomSpec.Id)
	end
	return "Wing:" .. tostring(roomSpec.Kind)
end

local function tagKind(tag)
	if string.sub(tag, 1, 5) == "Room:" then return "Room"
	elseif string.sub(tag, 1, 5) == "Wing:" then return "Wing"
	elseif string.sub(tag, 1, 5) == "Cell:" then return "Cell"
	elseif string.sub(tag, 1, 6) == "Stair:" then return "Stair"
	elseif string.sub(tag, 1, 13) == "CorridorProp:" then return "CorridorProp"
	end
	return "Other"
end

local function coversInterval(intervals, targetMin, targetMax, tol)
	if #intervals == 0 then return false end
	table.sort(intervals, function(a, b) return a[1] < b[1] end)
	local coveredTo
	for _, iv in intervals do
		if iv[2] < targetMin - tol then continue end
		if coveredTo == nil then
			if iv[1] > targetMin + tol then return false end
			coveredTo = iv[2]
		else
			if iv[1] > coveredTo + tol then return false end
			if iv[2] > coveredTo then coveredTo = iv[2] end
		end
		if coveredTo >= targetMax - tol then return true end
	end
	return false
end

local EXPECTED_VARIANTS = {
	Backrooms = { "L_Maze", "T_Cross", "U_Loop", "Alcove_Hall" },
	Poolrooms = { "L_Basin", "Island_Bridge", "T_Canals", "U_Atrium" },
}
local VARIANT_BOUNDS = {
	Backrooms = { minX = -25.5, maxX = 25.5, minZ = -0.5, maxZ = 62.5 },
	Poolrooms = { minX = -23.5, maxX = 23.5, minZ = -0.5, maxZ = 60.5 },
}

local function isInsideCorridor(plan, relPos)
	local CELL, PITCH = plan.CellSize, plan.Pitch
	for level = 1, 2 do
		local baseY = (level - 1) * PITCH
		if relPos.Y < baseY - 0.6 or relPos.Y > baseY + 10.6 then continue end
		for _, cell in plan.Cells[level] do
			local cx = cell.GX * CELL
			local cz = -cell.GZ * CELL
			local half = if cell.IsAtrium or cell.IsStair then 12.0 else 6.0
			local dx = relPos.X - cx
			local dz = relPos.Z - cz
			if math.abs(dx) <= half + 0.5 and math.abs(dz) <= half + 0.5 then
				return true
			end
			if not (cell.IsAtrium or cell.IsStair) and cell.Edges then
				for dirName, connected in cell.Edges do
					if not connected then continue end
					local d = plan.Dirs[dirName]
					local dvX, dvZ = d.DX, -d.DZ
					local along = dx * dvX + dz * dvZ
					local across = math.abs(dx * dvZ - dz * dvX)
					if along >= 5.5 and along <= 12.5 and across <= 6.5 then
						return true
					end
				end
			end
		end
	end
	return false
end

local function auditModelGeometry(loc, seed, seenVariants, seenRoomVariants, seenCorridorProps)
	local plan = builder.Plan(loc, seed)
	local model = builder.Generate(loc, seed)
	local origin = model.EntryPivot.CFrame * CFrame.new(0, -3.5, -4)

	-- Record all room variants seen across seeds.
	for _, rm in plan.Rooms do
		local key = if rm.Variant then rm.Kind .. ":" .. tostring(rm.Variant) else tostring(rm.Kind)
		seenRoomVariants[key] = (seenRoomVariants[key] or 0) + 1
	end

	-- 0. Single ExitElevator check (no legacy SafeExit / QuarantineExit).
	local exitFails = 0
	local exitElevator = model:FindFirstChild("ExitElevator", true)
	local legacySafe = model:FindFirstChild("SafeExit", true)
	local legacyQuar = model:FindFirstChild("QuarantineExit", true)
	if not exitElevator or legacySafe or legacyQuar then
		exitFails += 1
		warn(string.format(
			"[HP34.5] EXIT VIOLATION %s seed=%d | ExitElevator=%s SafeExit=%s QuarantineExit=%s",
			loc.Id, seed, tostring(exitElevator ~= nil), tostring(legacySafe ~= nil), tostring(legacyQuar ~= nil)
		))
	end

	-- 0b. CorridorProps strict inward containment & observation check.
	-- Every prop part must sit INSIDE the corridor inner wall face (<= 5.55 from cell center), never buried behind wallpaper.
	local corridorPropFails = 0
	local cpFolder = model:FindFirstChild("CorridorProps")
	if cpFolder then
		local cellsByTag = {}
		for level = 1, 2 do
			for _, cell in plan.Cells[level] do
				cellsByTag["Cell:" .. level .. ":" .. cell.Key] = cell
			end
		end
		for _, prop in cpFolder:GetChildren() do
			local propLabel = prop:GetAttribute("PropKind") or prop:GetAttribute("PropType") or prop.Name
			seenCorridorProps[propLabel] = (seenCorridorProps[propLabel] or 0) + 1
		end
		for _, desc in cpFolder:GetDescendants() do
			if not desc:IsA("BasePart") or desc.Transparency >= 0.99 then continue end
			local relPos = origin:PointToObjectSpace(desc.Position)
			local segTag = desc:GetAttribute("SegmentTag")
			local cell = segTag and cellsByTag[segTag]
			local ok = false
			if cell and not (cell.IsAtrium or cell.IsStair) then
				local baseY = (cell.Level - 1) * plan.Pitch
				local cx = cell.GX * plan.CellSize
				local cz = -cell.GZ * plan.CellSize
				local dx = math.abs(relPos.X - cx)
				local dz = math.abs(relPos.Z - cz)
				ok = (relPos.Y >= baseY - 0.1 and relPos.Y <= baseY + 10.2 and dx <= 5.55 and dz <= 5.55)
			else
				ok = isInsideCorridor(plan, relPos)
			end
			if not ok then
				corridorPropFails += 1
				warn(string.format(
					"[HP34.6] CORRIDOR PROP OUT OF BOUNDS %s seed=%d | %s (%s) at rel=(%.2f,%.2f,%.2f)",
					loc.Id, seed, desc:GetFullName(), tostring(segTag), relPos.X, relPos.Y, relPos.Z
				))
			end
		end
	end

	local tagLevel = {}
	local roomParentCell = {}
	for level = 1, 2 do
		for _, cell in plan.Cells[level] do
			tagLevel["Cell:" .. level .. ":" .. cell.Key] = level
		end
	end
	for _, rm in plan.Rooms do
		local tag = roomTag(rm)
		tagLevel[tag] = rm.Level
		roomParentCell[tag] = "Cell:" .. rm.Level .. ":" .. rm.GX .. "," .. rm.GZ
	end

	local entries = {}
	local frontWallsByTag = {}
	local stairParts = {}
	local untaggedCount = 0
	local millworkCount, millworkFails = 0, 0

	for _, desc in model:GetDescendants() do
		if not desc:IsA("BasePart") then continue end
		local tag, explicit = getSegmentTag(model, desc)

		if desc.Name == "FrontWall" and desc.Transparency < 0.99 then
			local list = frontWallsByTag[tag]
			if not list then
				list = {}
				frontWallsByTag[tag] = list
			end
			table.insert(list, desc)
		end

		if MILLWORK_NAMES[desc.Name] then
			millworkCount += 1
			if desc.CanCollide or not explicit then
				millworkFails += 1
				warn(string.format(
					"[HP35.1] MILLWORK HYGIENE %s seed=%d | %s (%s) CanCollide=%s explicitTag=%s",
					loc.Id, seed, desc:GetFullName(), tostring(tag), tostring(desc.CanCollide), tostring(explicit)
				))
			end
		end

		if not isSkipped(model, desc) then
			if not explicit then untaggedCount += 1 end
			local minX, maxX, minY, maxY, minZ, maxZ = worldAABB(desc)
			table.insert(entries, {
				name = desc.Name,
				tag = tag,
				kind = if isInCorridorProps(model, desc) then "CorridorProp" else tagKind(tag),
				minX = minX, maxX = maxX,
				minY = minY, maxY = maxY,
				minZ = minZ, maxZ = maxZ,
			})
		end
	end

	local stairsFolder = model:FindFirstChild("Stairs")
	if stairsFolder then
		for _, desc in stairsFolder:GetDescendants() do
			if desc:IsA("BasePart") and (desc.Name == "StairCollision" or (desc.CanCollide and desc.Transparency < 0.99)) then
				local tag = getSegmentTag(model, desc)
				table.insert(stairParts, { part = desc, tag = tag })
			end
		end
	end

	-- 1. Real 3D AABB Overlap Check (sort-and-sweep on X axis, exact for all pairs)
	table.sort(entries, function(a, b) return a.minX < b.minX end)
	local overlapFails = 0
	local printed = 0
	local floor1Y = origin.Position.Y
	local function isL2Pool(tag)
		return tag == "Wing:Poolrooms" and tagLevel[tag] == 2
	end
	local function isL1(e)
		if tagLevel[e.tag] == 1 then return true end
		if e.kind == "Stair" and (e.minY - floor1Y) < plan.Pitch - EPS then return true end
		return false
	end

	for i = 1, #entries do
		local a = entries[i]
		local aMaxX = a.maxX
		for j = i + 1, #entries do
			local b = entries[j]
			if b.minX >= aMaxX - EPS then break end
			local oy = math.min(a.maxY, b.maxY) - math.max(a.minY, b.minY)
			if oy <= EPS then continue end
			local oz = math.min(a.maxZ, b.maxZ) - math.max(a.minZ, b.minZ)
			if oz <= EPS then continue end
			local ox = math.min(a.maxX, b.maxX) - math.max(a.minX, b.minX)
			if ox <= EPS then continue end
			if a.tag == b.tag then continue end

			local kA, kB = a.kind, b.kind
			local reason
			if (isL2Pool(a.tag) and isL1(b)) or (isL2Pool(b.tag) and isL1(a)) then
				reason = "L2PoolroomsVsL1"
			elseif (kA == "Room" or kA == "Wing") and (kB == "Room" or kB == "Wing") then
				reason = "RoomVsRoom"
			elseif (kA == "Room" or kA == "Wing") and (kB == "Cell" or kB == "Stair") then
				reason = if roomParentCell[a.tag] == b.tag then "RoomVsParentCellJoint" else "RoomVsNonParentCell"
			elseif (kB == "Room" or kB == "Wing") and (kA == "Cell" or kA == "Stair") then
				reason = if roomParentCell[b.tag] == a.tag then "RoomVsParentCellJoint" else "RoomVsNonParentCell"
			elseif (kA == "Stair" and kB == "Cell") or (kB == "Stair" and kA == "Cell") then
				reason = "StairVsCellJoint"
			elseif (kA == "CorridorProp" and (kB == "Room" or kB == "Wing")) or (kB == "CorridorProp" and (kA == "Room" or kA == "Wing")) then
				reason = "CorridorPropVsRoom"
			elseif (kA == "CorridorProp" and kB == "Stair") or (kB == "CorridorProp" and kA == "Stair") then
				reason = "CorridorPropVsStair"
			end

			if reason then
				overlapFails += 1
				if printed < 10 then
					printed += 1
					warn(string.format(
						"[HP34.2] OVERLAP [%s] %s seed=%d | %s (%s) %s vs %s (%s) %s | overlap=(%.2f, %.2f, %.2f)",
						reason, loc.Id, seed,
						a.name, a.tag, fmtBounds(a),
						b.name, b.tag, fmtBounds(b),
						ox, oy, oz
					))
				end
			end
		end
	end

	-- 2. Front-Wall Sealing Check
	local sealFails = 0
	for _, rm in plan.Rooms do
		local expectedTag = roomTag(rm)
		local d = plan.Dirs[rm.Dir]
		local dv = Vector3.new(d.DX, 0, -d.DZ)
		local cellCenter = origin * CFrame.new(rm.GX * plan.CellSize, (rm.Level - 1) * plan.Pitch, -rm.GZ * plan.CellSize)
		local fOut = cellCenter * CFrame.lookAt(dv * 12, dv * 11)
		local halfW = rm.Width * 0.5
		local leftOuter, rightOuter = -halfW, halfW
		if rm.Kind ~= "Bedroom" and rm.Kind ~= "Bathroom" and wings.EntrySpan then
			local wingSeed = (model:GetAttribute("LayoutSeed") or seed) + rm.GX * 31 + rm.GZ * 17
			leftOuter, rightOuter = wings.EntrySpan(rm.Kind, wingSeed)
		end
		local intervals = {}
		local fwParts = frontWallsByTag[expectedTag]
		if fwParts then
			for _, part in fwParts do
				local minX, maxX, minY, maxY, minZ, maxZ = localAABB(fOut, part)
				if minZ <= 1.5 and maxZ >= -1.5 and minY <= EPS and maxY >= 10 - EPS then
					table.insert(intervals, { minX, maxX })
				end
			end
		end
		local leftOk = coversInterval(intervals, leftOuter, -2.35, EPS)
		local rightOk = coversInterval(intervals, 2.35, rightOuter, EPS)
		if not leftOk or not rightOk then
			sealFails += 1
			local ivText = {}
			for _, iv in intervals do
				table.insert(ivText, string.format("[%.2f..%.2f]", iv[1], iv[2]))
			end
			warn(string.format(
				"[HP34.2] FRONTWALL GAP %s seed=%d | %s (%s) span=[%.2f..%.2f] left=%s right=%s found=%s",
				loc.Id, seed, rm.Id, expectedTag, leftOuter, rightOuter, tostring(leftOk), tostring(rightOk), table.concat(ivText, ",")
			))
		end
	end

	-- 3. Stairwell Clearance Check
	local stairFails = 0
	for _, s in plan.Stairs do
		local expectedTag = "Stair:" .. s.GX .. "," .. s.GZ
		local d = plan.Dirs[s.FlightSide]
		local dv = Vector3.new(d.DX, 0, -d.DZ)
		local cellCenter = origin * CFrame.new(s.GX * plan.CellSize, 0, -s.GZ * plan.CellSize)
		-- Local -X faces FlightSide; local +X opens into the corridor; corridor sits in [-5.5, +5.5].
		local stairFrame = cellCenter * CFrame.lookAt(Vector3.zero, -dv) * CFrame.Angles(0, math.pi / 2, 0)
		local foundCollision = false
		for _, entry in stairParts do
			local matches = (entry.tag == expectedTag)
			if not matches and entry.tag == "Stair:untagged" then
				local relPos = cellCenter:PointToObjectSpace(entry.part.Position)
				matches = math.abs(relPos.X) <= 13 and math.abs(relPos.Z) <= 13
			end
			if not matches then continue end
			if entry.part.Name == "StairCollision" then foundCollision = true end
			local minX, maxX, minY, maxY, minZ, maxZ = localAABB(stairFrame, entry.part)
			if maxX > -5.4 and minX < 5.4 and maxZ > -11.5 and minZ < 11.5 and maxY > EPS then
				stairFails += 1
				warn(string.format(
					"[HP34.2] STAIR CLEARANCE %s seed=%d | %s (%s) localX=[%.2f..%.2f] localY=[%.2f..%.2f] localZ=[%.2f..%.2f] penetrates [-5.4, +5.4]",
					loc.Id, seed, entry.part.Name, entry.tag, minX, maxX, minY, maxY, minZ, maxZ
				))
			end
		end
		if not foundCollision then
			stairFails += 1
			warn(string.format("[HP34.2] STAIR MISSING COLLISION %s seed=%d | %s", loc.Id, seed, expectedTag))
		end
	end

	-- 4. Variant Coverage, Footprint Bounds & Poolrooms Water Separation Check
	local variantFails = 0
	for _, rm in plan.Rooms do
		local bounds = VARIANT_BOUNDS[rm.Kind]
		if not bounds then continue end
		local wingModel = model:FindFirstChild(rm.Kind)
		if not wingModel then
			variantFails += 1
			warn(string.format("[HP34.2] MISSING WING MODEL %s seed=%d | %s", loc.Id, seed, rm.Kind))
			continue
		end
		local vName = wingModel:GetAttribute("Variant")
		if typeof(vName) ~= "string" or vName == "" then
			variantFails += 1
			warn(string.format("[HP34.2] MISSING VARIANT ATTR %s seed=%d | %s", loc.Id, seed, rm.Kind))
		elseif seenVariants and seenVariants[rm.Kind] then
			seenVariants[rm.Kind][vName] = true
		end

		local d = plan.Dirs[rm.Dir]
		local dv = Vector3.new(d.DX, 0, -d.DZ)
		local cellCenter = origin * CFrame.new(rm.GX * plan.CellSize, (rm.Level - 1) * plan.Pitch, -rm.GZ * plan.CellSize)
		local fOut = cellCenter * CFrame.lookAt(dv * 12.5, dv * 11.5)
		local basinTops, waterTops = {}, {}
		for _, desc in wingModel:GetDescendants() do
			if not desc:IsA("BasePart") then continue end
			local minX, maxX, minY, maxY, minZ, maxZ = localAABB(fOut, desc)
			if minX < bounds.minX - EPS or maxX > bounds.maxX + EPS or minZ < bounds.minZ - EPS or maxZ > bounds.maxZ + EPS then
				variantFails += 1
				warn(string.format(
					"[HP34.2] VARIANT BOUNDS %s seed=%d | %s (%s) %s localX=[%.2f..%.2f] localZ=[%.2f..%.2f]",
					loc.Id, seed, rm.Kind, tostring(vName), desc.Name, minX, maxX, minZ, maxZ
				))
			end
			if rm.Kind == "Poolrooms" then
				if desc.Name == "BasinFloor" then
					table.insert(basinTops, maxY)
				elseif desc.Name == "Water" then
					table.insert(waterTops, maxY)
				end
			end
		end
		if rm.Kind == "Backrooms" then
			local radius = 1.6
			local backroomsParts = {}
			for _, desc in wingModel:GetDescendants() do
				if desc:IsA("BasePart") and desc.CanCollide and desc.Name ~= "Floor" and desc.Name ~= "Ceiling" and desc.Name ~= "Fixture" then
					table.insert(backroomsParts, desc)
				end
			end
			for _, marker in model.AnomalyAnchor:GetChildren() do
				if string.sub(marker.Name, 1, 9) == "Backrooms" then
					local ap = marker.CFrame.Position
					for _, part in backroomsParts do
						local lp = part.CFrame:PointToObjectSpace(ap)
						local hs = part.Size * 0.5
						local py = part.Position.Y
						if py + hs.Y >= 0.5 and py - hs.Y <= 6.0 then
							if math.abs(lp.X) <= hs.X + radius and math.abs(lp.Z) <= hs.Z + radius then
								variantFails += 1
								warn(string.format(
									"[HP34.6] BACKROOMS ANCHOR BLOCKED %s seed=%d | (%s) anchor=%s overlaps %s",
									loc.Id, seed, tostring(vName), marker.Name, part.Name
								))
							end
						end
					end
				end
			end
		end
		if rm.Kind == "Poolrooms" then
			if #basinTops == 0 or #waterTops == 0 then
				variantFails += 1
				warn(string.format("[HP34.2] POOLROOMS MISSING BASIN/WATER %s seed=%d | %s", loc.Id, seed, tostring(vName)))
			else
				for _, bt in basinTops do
					for _, wt in waterTops do
						local sep = wt - bt
						if math.abs(sep - 2.6) > 0.05 then
							variantFails += 1
							warn(string.format("[HP34.2] POOLROOMS WATER SEP %s seed=%d | %s sep=%.3f", loc.Id, seed, tostring(vName), sep))
						end
					end
				end
			end
		end
	end

	model:Destroy()
	return overlapFails, sealFails, stairFails, untaggedCount, variantFails, exitFails, corridorPropFails, millworkCount, millworkFails
end

local function sortedCountSummary(counts)
	local keys = {}
	for k in counts do table.insert(keys, k) end
	table.sort(keys)
	local out = {}
	for _, k in keys do
		table.insert(out, k .. "=" .. tostring(counts[k]))
	end
	return if #out > 0 then table.concat(out, ", ") else "none"
end

local function runGeometryAudit()
	local totalModels = 0
	local totalOverlaps, totalSeal, totalStairs, totalUntagged, totalVariants = 0, 0, 0, 0, 0
	local totalExits, totalCorridorProps = 0, 0
	local totalMillwork, totalMillworkFails = 0, 0
	local seenVariants = { Backrooms = {}, Poolrooms = {} }
	local seenRoomVariants = {}
	local seenCorridorProps = {}
	for _, locId in AUDIT_LOCATION_IDS do
		local loc = assert(locationsById[locId], "Missing location " .. locId)
		for _, seed in AUDIT_SEEDS do
			local ov, sl, st, ut, vf, ex, cp, mw, mwf = auditModelGeometry(loc, seed, seenVariants, seenRoomVariants, seenCorridorProps)
			totalModels += 1
			totalOverlaps += ov
			totalSeal += sl
			totalStairs += st
			totalUntagged += ut
			totalVariants += vf
			totalExits += ex
			totalCorridorProps += cp
			totalMillwork += mw
			totalMillworkFails += mwf
			if totalModels % 4 == 0 then task.wait() end
		end
	end
	local variantList = {}
	for kind, expected in EXPECTED_VARIANTS do
		local names = {}
		for _, name in expected do
			assert(seenVariants[kind][name], "[HP34.5] Missing audited " .. kind .. " variant: " .. name)
			table.insert(names, name)
		end
		table.insert(variantList, kind .. "=" .. table.concat(names, "/"))
	end
	print(string.format(
		"[HP34.5] Geometry Audit: %d models | overlaps=%d frontWallGaps=%d stairClearance=%d variantFails=%d exitFails=%d corridorPropFails=%d millwork=%d millworkFails=%d untaggedParts=%d | wings: %s",
		totalModels, totalOverlaps, totalSeal, totalStairs, totalVariants, totalExits, totalCorridorProps, totalMillwork, totalMillworkFails, totalUntagged, table.concat(variantList, "; ")
	))
	print("[HP34.5] Observed room variants: " .. sortedCountSummary(seenRoomVariants))
	print("[HP34.5] Observed corridor props: " .. sortedCountSummary(seenCorridorProps))
	assert(totalModels >= 60, "[HP34.5] Expected 60+ audited models, got " .. totalModels)
	assert(totalOverlaps == 0, "[HP34.5] AABB overlap violations detected: " .. totalOverlaps)
	assert(totalSeal == 0, "[HP34.5] FrontWall sealing gaps detected: " .. totalSeal)
	assert(totalStairs == 0, "[HP34.5] Stairwell clearance violations detected: " .. totalStairs)
	assert(totalVariants == 0, "[HP34.5] Variant bounds/Poolrooms violations detected: " .. totalVariants)
	assert(totalExits == 0, "[HP34.5] ExitElevator / legacy exit violations detected: " .. totalExits)
	assert(totalCorridorProps == 0, "[HP34.5] CorridorProps bounds violations detected: " .. totalCorridorProps)
	assert(totalMillworkFails == 0, "[HP35.1] Millwork hygiene violations detected: " .. totalMillworkFails)
	print("[HP34.5] 3D Geometry Audit PASS (" .. totalModels .. " models)")
end

local stairRoute = require(game.ServerScriptService.Server.StairRoute)
local function findPath(model, from, goal)
	local lastStatus = "Error"
	for attempt = 1, 4 do
		local path = pathfinding:CreatePath({
			AgentRadius = 1.5,
			AgentHeight = 6,
			AgentCanJump = false,
			WaypointSpacing = 4,
		})
		local ok, points = pcall(stairRoute, model, path, from, goal)
		if ok and points and #points > 0 then
			path:Destroy()
			return true, "Success"
		end
		lastStatus = if ok then tostring(path.Status) else tostring(points)
		path:Destroy()
		if attempt < 4 then task.wait(0.5) end
	end
	return false, lastStatus
end

local function getExitPos(model)
	local exitPivot = model:FindFirstChild("ExitPivot")
	if exitPivot and exitPivot:IsA("BasePart") then
		return exitPivot.Position - Vector3.new(0, 1.5, 0)
	end
	local elevator = model:FindFirstChild("ExitElevator", true)
	if elevator then
		local p = if elevator:IsA("BasePart") then elevator.Position else elevator:GetPivot().Position
		return p - Vector3.new(0, 1.5, 0)
	end
	return nil
end

local function runConnectivityChecks()
	for idx, seed in { 1, 17, 41 } do
		local plan = builder.Plan(location, seed)
		local model = builder.Generate(location, seed)
		builder.Place(model, 19 + idx, false)
		model.Parent = workspace
		task.wait(0.25)

		local exitElevator = assert(model:FindFirstChild("ExitElevator", true), "[HP34.5] Missing ExitElevator seed=" .. seed)
		assert(not model:FindFirstChild("SafeExit", true) and not model:FindFirstChild("QuarantineExit", true), "[HP34.5] Legacy exit found seed=" .. seed)

		local start = model.EntryPivot.Position - Vector3.new(0, 2.0, 0)
		local floor1Y = model.EntryPivot.Position.Y - 3.5
		local exitPos = assert(getExitPos(model), "[HP34.5] Missing ExitElevator/ExitPivot position seed=" .. seed)
		local upperPos = model.AnomalyAnchor.UpperLevel.Position + Vector3.new(0, 1.5, 0)
		local targets = {
			{ name = "ExitElevator", pos = exitPos },
			{ name = "UpperLevel", pos = upperPos },
		}

		local gotDoor = { [1] = false, [2] = false }
		for _, door in model.Doors:GetChildren() do
			local threshold = door:FindFirstChild("Threshold")
			if not threshold then continue end
			local lvl = if threshold.Position.Y - floor1Y >= plan.Pitch * 0.5 then 2 else 1
			if not gotDoor[lvl] then
				gotDoor[lvl] = true
				table.insert(targets, {
					name = "DoorL" .. lvl .. ":" .. door.Name,
					pos = (threshold.CFrame * CFrame.new(0, -2.0, -3.5)).Position,
				})
			end
		end

		local failures = {}
		for _, tgt in targets do
			local ok, status = findPath(model, start, tgt.pos)
			if not ok then
				table.insert(failures, tgt.name .. " (" .. status .. ")")
			end
		end
		-- Verify return route across L2 -> stairs -> L1 -> ExitElevator (mirrors WanderingGhost patrol).
		local ghostOk, ghostStatus = findPath(model, upperPos, exitPos)
		if not ghostOk then
			table.insert(failures, "UpperLevel->ExitElevator (" .. ghostStatus .. ")")
		end
		-- Verify WanderingGhost spawns cleanly and can navigate L1 -> stairs -> L2 -> ExitElevator if available.
		if wanderingGhost then
			local ghostAnchorName = nil
			for _, candidateName in { "Near", "Far", "UpperLevel", "Corridor" } do
				local a = model.AnomalyAnchor:FindFirstChild(candidateName)
				if a and spawnAnomaly.SupportsAnchor(wanderingGhost, a) then
					ghostAnchorName = candidateName
					break
				end
			end
			local ghostItem = {
				Anomaly = wanderingGhost,
				Modifier = normal,
				AnchorName = ghostAnchorName,
			}
			local ghostRoom = { Model = model, Encounters = { ghostItem }, Triggered = os.clock() }
			local spawnOk, spawnErr = pcall(spawnAnomaly.Spawn, ghostRoom, nil, Random.new(seed + 77))
			if spawnOk and ghostItem.Target then
				local gStart = ghostItem.Target:GetPivot().Position
				local gOk1, gSt1 = findPath(model, gStart, upperPos)
				local gOk2, gSt2 = findPath(model, gStart, exitPos)
				if not gOk1 then table.insert(failures, "WanderingGhost->UpperLevel (" .. gSt1 .. ")") end
				if not gOk2 then table.insert(failures, "WanderingGhost->ExitElevator (" .. gSt2 .. ")") end
				if ghostItem.Cleanup then ghostItem.Cleanup() end
			elseif not spawnOk then
				table.insert(failures, "WanderingGhost spawn (" .. tostring(spawnErr) .. ")")
			end
		end
		assert(exitElevator.Parent ~= nil)
		model:Destroy()
		assert(gotDoor[1] and gotDoor[2], "[HP34.5] Missing door on L1 or L2 for seed " .. seed)
		assert(#failures == 0, "[HP34.5] Pathfinding failed on seed " .. seed .. ": " .. table.concat(failures, ", "))
		print("[HP34.5] Pathfinding Connectivity (incl. ExitElevator, L1/L2 & WanderingGhost) seed=" .. seed .. " PASS (" .. #targets .. " targets)")
	end
end

local function checkRoute(slot, name, stairs)
	local model = builder.Generate(location, 41)
	builder.Place(model, slot, true)
	model.Parent = workspace
	if not model.AnomalyAnchor:FindFirstChild(name) then
		model:Destroy()
		print("[HP34.5] Skipping Pursuer anchor not present in seed 41:", name)
		return
	end
	local item = { Anomaly = pursuer, Modifier = normal, AnchorName = name }
	local room = { Model = model, Encounters = { item }, Triggered = os.clock() }
	spawnAnomaly.Spawn(room, nil, Random.new(10))
	local mock = Instance.new("Model")
	local goal = Instance.new("Part")
	goal.Name = "HumanoidRootPart"
	goal.Anchored, goal.CanCollide = true, false
	goal.Parent = mock
	mock.Parent = workspace
	local start = item.Anchor
	local last = if stairs then model.AnomalyAnchor.UpperLevel else nil
	local destination = last or model.Doors[item.Anchor:GetAttribute("Kind")].Threshold
	local inside = destination.CFrame * CFrame.new(0, 0, -5.5)
	local finish = if last then last.Position else inside.Position - Vector3.new(0, 3.8, 0)
	goal.Position = finish + Vector3.new(0, 3, 0)
	item.Target:PivotTo(start.CFrame)
	task.wait(1)
	local stop = chase.Start({ Character = mock }, room, function() end)
	local deadline = os.clock() + 35
	repeat task.wait(0.25) until (item.Target:GetPivot().Position - finish).Magnitude < 4 or os.clock() > deadline
	stop()
	local distance = (item.Target:GetPivot().Position - finish).Magnitude
	print("[HP34.5]", name, "distance", distance, "at", model.EntryPivot.CFrame:PointToObjectSpace(item.Target:GetPivot().Position))
	item.Cleanup()
	mock:Destroy()
	model:Destroy()
	assert(distance < 4, "[HP34.5] Pursuer stuck: " .. name)
	print("[HP34.5]", name, "PASS")
end

local wingBuilder = require(server.WingBuilder)

local function runBackroomsLOSCheck()
	local fOut = CFrame.new(0, 500, 0)
	local origin = fOut * Vector3.new(0, 4, 1)
	local eyeY = (fOut * Vector3.new(0, 4, 0)).Y
	local seenVariants = {}
	local totalAnchors = 0

	for _, seed in { 1, 2, 3, 4 } do
		local lx, rx = wingBuilder.EntrySpan("Backrooms", seed)
		assert(typeof(lx) == "number" and typeof(rx) == "number" and lx < -2.35 and rx > 2.35,
			string.format("[CheckRoutes] Backrooms EntrySpan invalid for seed=%d: lx=%s rx=%s", seed, tostring(lx), tostring(rx)))

		local tempModel = Instance.new("Model")
		tempModel.Name = "BackroomsLOS_" .. tostring(seed)
		local anchors = Instance.new("Folder")
		anchors.Name = "AnomalyAnchor"
		anchors.Parent = tempModel
		local mockDoor = Instance.new("Model")
		mockDoor.Name = "Door_Test"
		local threshold = Instance.new("Part")
		threshold.Name = "Threshold"
		threshold.Anchored = true
		threshold.CanCollide = false
		threshold.Transparency = 1
		threshold.CFrame = fOut
		threshold.Parent = mockDoor
		local prompt = Instance.new("ProximityPrompt")
		prompt.ObjectText = "999"
		prompt.Parent = threshold
		mockDoor.Parent = tempModel
		tempModel.Parent = workspace

		wingBuilder.Build(tempModel, fOut, "Backrooms", anchors, mockDoor, 1, seed)
		local wingModel = assert(tempModel:FindFirstChild("Backrooms"),
			"[CheckRoutes] Missing Backrooms wing model for seed=" .. tostring(seed))
		local variantName = wingModel:GetAttribute("Variant")
		assert(typeof(variantName) == "string" and variantName ~= "",
			"[CheckRoutes] Missing Backrooms Variant attribute for seed=" .. tostring(seed))
		assert(not seenVariants[variantName],
			"[CheckRoutes] Duplicate Backrooms Variant across seeds 1..4: " .. variantName)
		seenVariants[variantName] = true

		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { wingModel }

		local variantAnchors = 0
		for _, anchor in anchors:GetChildren() do
			if string.sub(anchor.Name, 1, 9) ~= "Backrooms" then continue end
			variantAnchors += 1
			totalAnchors += 1
			local targetPos = Vector3.new(anchor.Position.X, eyeY, anchor.Position.Z)
			local delta = targetPos - origin
			local hit = workspace:Raycast(origin, delta, params)
			assert(hit ~= nil and hit.Distance < delta.Magnitude - 0.5,
				string.format("[CheckRoutes] Backrooms (%s, seed=%d) anchor %s has clear LOS from entry! hit=%s dist=%s total=%s",
					variantName, seed, anchor.Name,
					if hit then hit.Instance.Name else "nil",
					if hit then string.format("%.2f", hit.Distance) else "n/a",
					string.format("%.2f", delta.Magnitude)))
		end
		assert(variantAnchors > 0, "[CheckRoutes] Backrooms (" .. variantName .. ") emitted zero Backrooms* anchors")
		tempModel:Destroy()
	end

	assert(totalAnchors >= 16, "[CheckRoutes] Expected >= 16 Backrooms anchors across 4 variants, got " .. tostring(totalAnchors))
	print("[CheckRoutes] Backrooms hidden-spawn LOS check (4 variants x 4 anchors) PASS")
end

task.spawn(runGeometryAudit)
task.spawn(runConnectivityChecks)
task.spawn(runBackroomsLOSCheck)
for index, name in { "Dining_Screen", "Dining_Bar", "Backrooms", "Poolrooms_Deep" } do
	task.spawn(checkRoute, index + 5, name)
end
task.spawn(checkRoute, 10, "Near", true)
