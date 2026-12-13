local run = game:GetService("RunService")
local pathfinding = game:GetService("PathfindingService")
local shared = game:GetService("ReplicatedStorage").Shared
local config = require(shared.Configs.UpgradesConfig)
local remotes = require(shared.Remotes)
local Chase = {}

local function flat(position, height)
	return Vector3.new(position.X,height,position.Z)
end

function Chase.Start(player, room, caught)
	local target = room.Target
	local floor = target:GetPivot().Position.Y
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {target,player.Character}
	local route, index, busy, closed = {}, 1, false, false
	local nextPath, elapsed = 0, 0
	local startTime = os.clock()
	local function compute(from, goal)
		if busy or os.clock() < nextPath then return end
		nextPath, busy = os.clock()+0.55, true
		task.spawn(function()
			local path = pathfinding:CreatePath({AgentRadius=2, AgentHeight=7, AgentCanJump=false, WaypointSpacing=3})
			local ok = pcall(function() path:ComputeAsync(from,goal) end)
			if not closed and ok and path.Status == Enum.PathStatus.Success then
				route, index = path:GetWaypoints(), 2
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
		local pos = target:GetPivot().Position
		local goal = flat(root.Position, floor)
		local offset = goal-pos
		local visible = not workspace:Raycast(pos+Vector3.new(0,2,0),offset,params)
		if not room.Triggered then
			if room.Scanned or (now-startTime < 4 and (offset.Magnitude > 15 or not visible)) then return end
			room.Triggered = now
			remotes.Scare:FireClient(player,room.Serial)
		end
		if room.OfferUntil or now < (room.StunnedUntil or 0) then return end
		if visible and offset.Magnitude < 3.2 and now-room.Triggered >= config.ReactionSeconds then
			caught()
			return
		end
		local destination = goal
		if not visible then
			local lift = Vector3.new(0,2,0)
			compute(pos+lift,goal+lift)
			while route[index] and (flat(route[index].Position,floor)-pos).Magnitude < 0.8 do index += 1 end
			if not route[index] then return end
			destination = flat(route[index].Position,floor)
		else
			route = {}
		end
		local step = destination-pos
		if step.Magnitude < 0.01 then return end
		local travel = math.min(step.Magnitude,delta*8.5)
		if visible then travel = math.min(travel,math.max(0,offset.Magnitude-2.6)) end
		local nextPos = pos + step.Unit*travel
		if workspace:Raycast(pos+Vector3.new(0,2,0),nextPos-pos,params) then return end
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
