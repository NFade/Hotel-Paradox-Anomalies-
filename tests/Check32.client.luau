if not game:GetService("RunService"):IsStudio() or game.PlaceId ~= 0 then return end
local player = game.Players.LocalPlayer
local hud = require(script.Parent:WaitForChild("Client"):WaitForChild("UI"):WaitForChild("HUDController"))
local remotes = require(game.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local function check(what, f)
	local endTime=os.clock()+14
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
check("scanner",function() return player.Character and player.Character:FindFirstChild("Scanner") end)
local world=workspace:WaitForChild("HotelParadox")
local function walk(door)
	local humanoid = player.Character.Humanoid
	local startRoom = hud.State.Serial
	humanoid:MoveTo(door.Position)
	-- MoveTo expires after 8 s, including on slower emulated clients.
	task.spawn(function()
		while task.wait(3) and door.Parent and hud.State.Serial == startRoom do
			humanoid:MoveTo(door.Position)
		end
	end)
end
local function room()
	return world:FindFirstChild("Run_"..player.UserId)
end
task.wait(1)
walk(world.Lobby.Main)
check("clean room",function() return hud.State.Onboarding==1 and room() and #room().Anomalies:GetChildren()==0 end)
task.wait(0.7)
remotes.Action:FireServer("Mock","Hint",hud.State.Serial)
check("hint",function() return hud.State.Hint and string.find(hud.State.Hint,"SAFE") end)
walk(room().SafeExit)
check("chair",function() return hud.State.Onboarding==2 and hud.State.MaxShots==1 and room() and room().Anomalies:FindFirstChild("InvertedChair") end)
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
local dir=(room().Anomalies.InvertedChair.Seat.Position-origin).Unit
local ray=assert(workspace:Raycast(origin,dir*75,params), "Chair outside camera ray")
remotes.Action:FireServer("Scan",hud.State.Serial,ray.Instance,origin,dir)
check("scanned",function() return hud.State.Scanned and hud.State.Found==1 and hud.State.Shots==0 and room().QuarantineExit:FindFirstChild("ExitBeacon") end)
remotes.Action:FireServer("Extract",hud.State.Serial)
check("extract toggle",function() return hud.State.Extract end)
walk(room().QuarantineExit)
check("extract",function() return hud.State.Streak==2 and hud.State.Cash==208 and not room() end)
task.wait(0.8)
walk(world.Lobby.Main)
check("random floor after Extract",function() return hud.State.Number==1 and not hud.State.Onboarding and hud.State.Streak==2 and room() end)
task.wait(0.6)
remotes.Action:FireServer("Scan",hud.State.Serial,nil,Vector3.zero,Vector3.yAxis)
check("retry timeout",function() return not hud.State.Location and not room() and hud.State.Streak==0 end)
task.wait(0.8)
walk(world.Lobby.Main)
check("no onboarding at zero streak after completion",function()
	return hud.State.Number==1 and not hud.State.Onboarding and hud.State.Streak==0 and room()
end)
print("[HP32] run PASS")
