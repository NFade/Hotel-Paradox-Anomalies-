-- The navmesh sometimes drops the link across a narrow stairwell. Compute
-- the two corridor legs separately and traverse the actual ramp centerline.
local function direct(path, from, goal)
	path:ComputeAsync(from, goal)
	if path.Status == Enum.PathStatus.Success then return path:GetWaypoints() end
	return nil
end

local function leg(model, path, from, goal)
	local points = direct(path, from, goal)
	if points or not model then return points end
	-- A room doorway and a stair link in a single request can fail at a
	-- navmesh seam. Try a short intermediate leg via the floor's atrium.
	local entry = model:FindFirstChild("EntryPivot")
	local anchors = model:FindFirstChild("AnomalyAnchor")
	if not entry or not anchors then return nil end
	local hub = if from.Y > entry.Position.Y + 3 then anchors:FindFirstChild("UpperLevel") else entry
	if not hub then return nil end
	local mid = hub.Position + Vector3.yAxis * (if hub == entry then -2 else 1.5)
	if (from-mid).Magnitude < 3 or (goal-mid).Magnitude < 3 then return nil end
	local first = direct(path, from, mid)
	if not first then return nil end
	local last = direct(path, mid, goal)
	if not last then return nil end
	local result = table.clone(first)
	for _, wp in last do table.insert(result, wp) end
	return result
end

return function(model, path, from, goal)
	local stairs = model and model:FindFirstChild("Stairs")
	if not stairs or math.abs(goal.Y - from.Y) < 6 then return leg(model, path, from, goal) end
	local ascending = goal.Y > from.Y
	local links = {}
	for _, ramp in stairs:GetChildren() do
		local link = ramp:FindFirstChildOfClass("PathfindingLink")
		if link and link.Label == "HotelStair" then
			local a, b = link.Attachment0.WorldCFrame, link.Attachment1.WorldCFrame
			local lower, upper = a * Vector3.new(-6, 0, 1.5), b * Vector3.new(-6, 0, -1.5)
			if not ascending then a, b, lower, upper = b, a, upper, lower end
			table.insert(links, {
				Entry = a.Position + Vector3.yAxis * 1.6, Exit = b.Position + Vector3.yAxis * 1.6,
				Start = lower, Finish = upper,
				Distance = (from-a.Position).Magnitude + (goal-b.Position).Magnitude,
			})
		end
	end
	table.sort(links, function(a,b) return a.Distance < b.Distance end)
	for _, flight in links do
		local first = leg(model, path, from, flight.Entry)
		if not first then continue end
		local last = leg(model, path, flight.Exit, goal)
		if not last then continue end
		local result = table.clone(first)
		table.insert(result, { Position = flight.Start })
		table.insert(result, { Position = flight.Finish })
		for _, point in last do table.insert(result, point) end
		return result
	end
	return leg(model, path, from, goal)
end
