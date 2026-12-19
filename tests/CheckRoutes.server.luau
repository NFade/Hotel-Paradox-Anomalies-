if not game:GetService("RunService"):IsStudio() or game.PlaceId ~= 0 then return end
local server = game.ServerScriptService.Server
local builder = require(server.LocationBuilder)
local spawnAnomaly = require(server.AnomalySpawner)
local chase = require(server.Chase)
local configs = game.ReplicatedStorage.Shared.Configs
local normal = require(configs.RarityConfig).Modifiers[1]
local pursuer, location
for _, entry in require(configs.AnomaliesConfig) do
	if entry.Id == "Pursuer" then pursuer = entry end
end
for _, entry in require(configs.LocationsConfig) do
	if entry.Id == "Hotel_Expanded_Promenade" then location = entry end
end

local function checkRoute(slot, name, stairs)
	local model = builder.Generate(location,41)
	builder.Place(model,slot,true)
	model.Parent = workspace
	local item = {Anomaly=pursuer, Modifier=normal, AnchorName=name}
	local room = {Model=model, Encounters={item}, Triggered=os.clock()}
	spawnAnomaly.Spawn(room,nil,Random.new(10))
	local mock = Instance.new("Model")
	local goal = Instance.new("Part")
	goal.Name = "HumanoidRootPart"
	goal.Anchored, goal.CanCollide = true,false
	goal.Parent = mock
	mock.Parent = workspace
	local start = item.Anchor
	local last = if stairs then model.AnomalyAnchor.UpperLevel else nil
	local destination = last or model.Doors[item.Anchor:GetAttribute("Kind")].Threshold
	local inside = destination.CFrame*CFrame.new(0,0,-5.5)
	local finish = if last then last.Position else inside.Position-Vector3.new(0,3.8,0)
	goal.Position = finish + Vector3.new(0,3,0)
	item.Target:PivotTo(start.CFrame)
	task.wait(1)
	local stop = chase.Start({Character=mock},room,function() end)
	local deadline = os.clock()+35
	repeat task.wait(0.25) until (item.Target:GetPivot().Position-finish).Magnitude < 4 or os.clock() > deadline
	stop()
	local distance = (item.Target:GetPivot().Position-finish).Magnitude
	print("[HP36]",name,"distance",distance,"at",model.EntryPivot.CFrame:PointToObjectSpace(item.Target:GetPivot().Position))
	item.Cleanup()
	mock:Destroy()
	model:Destroy()
	assert(distance < 4,"Pursuer stuck: "..name)
	print("[HP36]",name,"PASS")
end

for index, name in {"Dining_Screen","Dining_Bar","Backrooms","Poolrooms_Deep"} do
	task.spawn(checkRoute,index+5,name)
end
task.spawn(checkRoute,10,"Near",true)
