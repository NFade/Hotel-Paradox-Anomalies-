local run = game:GetService("RunService")
local pathfinding = game:GetService("PathfindingService")
local shared = game:GetService("ReplicatedStorage").Shared
local config = require(shared.Configs.UpgradesConfig)
local remotes = require(shared.Remotes)
local doors = require(script.Parent.Doors)
local stairRoute = require(script.Parent.StairRoute)
local Chase = {}

local function horizontal(offset)
	return Vector3.new(offset.X,0,offset.Z)
end

function Chase.Start(player, room, caught)
	local target = room.Hazard.Target
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {target, player.Character}
	params.RespectCanCollide = true
	local route, index, busy, closed = {}, 1, false, false
	local nextPath, elapsed = 0, 0
	local lastGoal
	local lift = Vector3.new(0,2.4,0)

	local function ground(position, up, down)
		local above = position + Vector3.new(0,up,0)
		local result = workspace:Raycast(above, Vector3.new(0,-down,0), params)
		return result and result.Normal.Y > 0.6 and result.Position + Vector3.new(0,0.12,0)
	end

	local function compute(from, goal)
		if busy or os.clock() < nextPath then return end
		if route[index] and lastGoal and (lastGoal-goal).Magnitude < 5 then return end
		nextPath, busy = os.clock()+0.65, true
		lastGoal = goal
		task.spawn(function()
			local path = pathfinding:CreatePath({
				AgentRadius = 1.5,
				AgentHeight = 6,
				AgentCanJump = false,
				WaypointSpacing = 4,
			})
			local ok, points = pcall(stairRoute, room.Model, path, from+lift, goal+lift)
			if not closed then
				route = if ok and points then points else {}
				index = 2
			end
			path:Destroy()
			busy = false
		end)
	end

	local connection = run.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.05 or closed then return end
		local delta = math.min(elapsed,0.15)
		elapsed = 0
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root then return end
		local now = os.clock()
		if room.OfferUntil or now < (room.StunnedUntil or 0) or player:GetAttribute("AdminGod") == true then return end
		local pos = target:GetPivot().Position
		local goal = ground(root.Position,0,9)
		if not goal then return end
		local offset = goal-pos
		local visible = not workspace:Raycast(pos+lift,offset,params)
		if not room.Triggered then
			if room.Hazard.Found or not visible or offset.Magnitude > 22 then return end
			room.Triggered = now
			remotes.Scare:FireClient(player,room.Serial)
		end
		if visible and offset.Magnitude < 3.2 and now-room.Triggered >= config.ReactionSeconds then
			caught()
			return
		end

		doors.OpenNearby(room.Model,pos+lift)
		local direct = visible and math.abs(offset.Y) < 1.5
		local destination = goal
		if direct then
			route = {}
		else
			while route[index] and horizontal(route[index].Position-pos).Magnitude < 0.85 do index += 1 end
			compute(pos,goal)
			if not route[index] then return end
			destination = route[index].Position
		end
		local step = horizontal(destination-pos)
		if step.Magnitude < 0.01 then return end
		local travel = math.min(step.Magnitude,delta*config.PursuerSpeed)
		if direct then travel = math.min(travel,math.max(0,offset.Magnitude-2.6)) end
		local nextPos = ground(pos+step.Unit*travel,1.6,3.3)
		if not nextPos or workspace:Raycast(pos+lift,nextPos-pos,params) then
			route = {}
			return
		end
		target:PivotTo(CFrame.lookAt(nextPos,nextPos-step.Unit))
	end)
	return function()
		closed = true
		connection:Disconnect()
	end
end

function Chase.Stun(room)
	local now = os.clock()
	room.Triggered = room.Triggered or now
	room.StunnedUntil = now + config.StunSeconds
end

return Chase
