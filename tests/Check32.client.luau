if not game:GetService("RunService"):IsStudio() or game.PlaceId ~= 0 then return end
local player = game.Players.LocalPlayer
local hud = require(script.Parent:WaitForChild("Client"):WaitForChild("UI"):WaitForChild("HUDController"))
local remotes = require(game.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local function check(what, f)
	local endTime=os.clock()+45
	repeat
		task.wait(0.1)
		if f() then
			print("[HP32]",what)
			return
		end
	until os.clock()>endTime
	error("[HP32] timeout "..what)
end
check("profile",function() return hud.State.Index end)
check("3.5 profile",function()
	return hud.State.Quests and #hud.State.Quests == 3 and hud.State.Daily and player:FindFirstChild("leaderstats")
		and player.leaderstats:FindFirstChild("Best") and player.Character and player.Character:FindFirstChild("HotelBadge",true)
end)
check("scanner",function() return player.Character and player.Character:FindFirstChild("Scanner") end)
local world=workspace:WaitForChild("HotelParadox")
local function walk(door)
	local target = if door:IsA("BasePart") then door else door.PrimaryPart or door:FindFirstChildWhichIsA("BasePart", true)
	assert(target, "[HP32] Missing walkable door target")
	local humanoid = player.Character.Humanoid
	local startRoom = hud.State.Serial
	humanoid:MoveTo(target.Position)
	-- MoveTo expires after 8 s, including on slower emulated clients.
	task.spawn(function()
		while task.wait(3) and target.Parent and hud.State.Serial == startRoom do
			humanoid:MoveTo(target.Position)
		end
	end)
end
local function room()
	return world:FindFirstChild("Run_"..player.UserId)
end
local function exitElevator(r)
	return r and r:FindFirstChild("ExitElevator", true)
end
task.wait(1)
walk(world.Lobby.Main)
check("onboarding anomaly floor",function()
	local r = room()
	return hud.State.Onboarding==1 and hud.State.MaxShots==1 and r and r.Anomalies:FindFirstChild("InvertedChair")
		and exitElevator(r) ~= nil and not r:FindFirstChild("SafeExit", true) and not r:FindFirstChild("QuarantineExit", true)
end)
task.wait(0.6)
remotes.Action:FireServer("Scan",hud.State.Serial,nil,Vector3.zero,Vector3.yAxis)
check("one miss",function() return hud.State.Shots==0 and hud.State.Retry end)
task.wait(0.55)
remotes.Action:FireServer("Mock","Retry",hud.State.Serial)
check("retry",function() return hud.State.Shots==1 and not hud.State.Retry end)
task.wait(0.4)
local camera=workspace.CurrentCamera
local origin=camera.CFrame.Position
local params=RaycastParams.new()
params.FilterDescendantsInstances={player.Character}
local chair=room().Anomalies.InvertedChair
local aimPart=chair:FindFirstChild("Seat") or chair.PrimaryPart or chair:FindFirstChildWhichIsA("BasePart", true)
local dir=(aimPart.Position-origin).Unit
local ray=assert(workspace:Raycast(origin,dir*75,params), "Chair outside camera ray")
remotes.Action:FireServer("Scan",hud.State.Serial,ray.Instance,origin,dir)
check("scanned",function()
	local exitDoor = exitElevator(room())
	return hud.State.Scanned and hud.State.Index.BestFind and hud.State.Index.BestFind.TotalMult == 1 and hud.State.Found==1 and hud.State.Shots==0 and exitDoor and exitDoor:FindFirstChild("ExitBeacon")
end)
walk(exitElevator(room()))
check("awaiting exit choice",function() return hud.State.AwaitingChoice and hud.State.Streak==1 and hud.State.Cash==100 end)
check("3.5 payout", function()
	return hud.PayoutOpen and hud.State.Index.BestFind.Cash == 100
end)
remotes.Action:FireServer("ToLobby",hud.State.Serial)
check("return to lobby keeping streak",function() return hud.State.Streak==1 and hud.State.Cash==100 and not room() end)
task.wait(0.8)
walk(world.Lobby.Main)
check("random floor after Extract",function() return hud.State.Number==1 and not hud.State.Onboarding and hud.State.Streak==1 and room() end)
task.wait(0.6)
remotes.Action:FireServer("Scan",hud.State.Serial,nil,Vector3.zero,Vector3.yAxis)
check("retry timeout",function() return not hud.State.Location and not room() and hud.State.Streak==0 end)
task.wait(0.8)
walk(world.Lobby.Main)
check("no onboarding at zero streak after completion",function()
	return hud.State.Number==1 and not hud.State.Onboarding and hud.State.Streak==0 and room()
end)
print("[HP32] run PASS")
