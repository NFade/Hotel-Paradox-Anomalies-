if not game:GetService("RunService"):IsStudio() or game.PlaceId ~= 0 then return end
local server = game.ServerScriptService.Server
local shared = game.ReplicatedStorage.Shared
local roll = require(shared.Utils.WeightedRoll)
local config = require(shared.Configs.UpgradesConfig)
local vault = require(server.OfflineVaultManager)
local prog = require(server.Progression)
local market = require(server.MarketplaceHandler)
local rng = Random.new(123)
local d = { Cash=4000, XP=0, BestStreak=0, Prestige=0, Vault={MaxSlots=3,Doors={}}, Index={Anomalies={InvertedChair={Count=1}},Locations={}},
	Upgrades={DroneUnlocked=false,DroneSpeedLevel=0,DroneLuckLevel=0,LuckLevel=3} }
local loc,first = roll.Onboarding(1)
local second,chair,normal = roll.Onboarding(2)
assert(not first and loc==second and chair.Id=="InvertedChair" and normal.Id=="Normal")
local randomClean, randomAnomaly = false, false
local rolledTiers = {}
local rarity = require(shared.Configs.RarityConfig)
for i=1,20000 do
	local location, a = roll.Next(rng, 1, false)
	rolledTiers[location.Tier] = true
	if a then assert(rarity.Anomalies[a.Tier].Rank >= rarity.Anomalies[rarity.Locations[location.Tier].Min].Rank) end
	if a then randomAnomaly=true else randomClean=true end
end
assert(randomClean and randomAnomaly)
for tier in rarity.Locations do assert(rolledTiers[tier], tier) end
assert(vault.Use(d,1,1)=="NoDrone")
assert(vault.Tick(d,rng,999999,true)==0 and not next(d.Vault.Doors))
assert(vault.Buy(d,"Drone",1000) and not vault.Buy(d,"Drone",1000))
assert(vault.Use(d,1,1000)=="Empty")
assert(vault.Tick(d,rng,1059,false)==0)
local found,income=vault.Tick(d,rng,1060,false)
assert(found==1 and income==config.DroneIncome)
assert(vault.Use(d,1,1060)=="Started" and d.Vault.Doors["1"].ReadyAt==1120)
vault.Advance(d,1061)
assert(vault.Use(d,1,1061)=="Ready")
assert(vault.Buy(d,"Speed",1061) and vault.Buy(d,"DroneLuck",1061))
d.LastLogoutUnix=1061
local later=1061+86400
local filled,cash=vault.Tick(d,rng,later,true)
assert(filled==2 and cash==(math.floor(config.DroneOfflineCap/config.SearchSeconds(1,true))-2)*config.DroneOverflowCash)
assert(vault.Tick(d,rng,later,true)==0)
local seen={InvertedChair=true}
for _, door in d.Vault.Doors do
	assert(not seen[door.AnomalyId])
	seen[door.AnomalyId] = true
end
assert(vault.Use(d,2,later)=="Started" and vault.Use(d,3,later)=="Busy")
vault.Advance(d,later)
assert(d.Vault.Doors["2"].ReadyAt==later+1080)
assert(vault.Instant(d,"2",later) and not vault.Instant(d,"2",later))
local r={Serial=4, Shots=0, OfferUntil=10}
assert(not market.Mock(d,r,"Retry",3,nil,9) and not market.Mock(d,r,"Retry",4,nil,11))
assert(market.Mock(d,r,"Retry",4,nil,9) and r.Shots==1)
r.Shots,r.OfferUntil=0,14
assert(not market.Mock(d,r,"Retry",4,nil,13))
assert(market.Mock(d,r,"Extra",4,nil,13) and market.HasPass(d))
assert(prog.Prestige(d) and d.Upgrades.DroneUnlocked and d.Upgrades.DroneSpeedLevel==0 and market.HasPass(d) and d.Vault.Doors["1"])
print("[HP32] Economy and Vault PASS")
local spawner = require(server.AnomalySpawner)
local builder = require(server.LocationBuilder)
local modules = builder.Prepare()
local tierCounts = {}
for _, location in require(shared.Configs.LocationsConfig) do
	tierCounts[location.Tier] = (tierCounts[location.Tier] or 0) + 1
	local model = modules[location.Id]
	assert(model:GetAttribute("Tier") == location.Tier)
	assert(math.abs(model.SafeExit.Position.Z - model.BackWall.Position.Z) == location.Length - 1.25)
	assert(model.AnomalyAnchor.Bathroom:GetAttribute("Zone") == "санузел")
	for index = 1, location.Bedrooms do
		local id = tostring(100+index)
		assert(model.AnomalyAnchor[id]:GetAttribute("Kind") == "Bedroom")
		assert(model.BedroomDoors[id].Approach:IsA("BasePart"))
	end
	for _, kind in location.Wings do
		assert(model[kind]:IsA("Model") and model.AnomalyAnchor[kind]:GetAttribute("Kind") == kind)
	end
end
for tier in rarity.Locations do assert(tierCounts[tier] >= 2, tier) end
print("[HP33] 14 floors, anchors and rarity roll PASS")
local hazard
for _,an in require(shared.Configs.AnomaliesConfig) do
	for _,m in require(shared.Configs.RarityConfig).Modifiers do
		local model=builder.Create(modules,loc,5,false)
		local room={Anomaly=an,Modifier=m,Model=model}
		local target,cleanup=spawner.Spawn(room,nil,rng)
		assert(#target:GetChildren()>0)
		assert(room.Zone and room.Zone ~= "")
		if an.Hazard then hazard=an end
		cleanup()
		model:Destroy()
	end
end
assert(prog.Reward(d,{Anomaly=hazard,Modifier=normal,Location=loc},0)==900)
print("[HP32] 28 combinations and hazard pay PASS")
local model=builder.Create(modules,loc,5,true)
local room={Anomaly=hazard,Modifier=normal,Model=model,Serial=77}
room.Target,room.Cleanup=spawner.Spawn(room,nil,rng)
-- The dummy target does not activate player proximity sensors.
model.BedroomDoors:Destroy()
model.Parent=workspace
local player=game.Players:GetPlayers()[1] or game.Players.PlayerAdded:Wait()
local character = player.Character or player.CharacterAdded:Wait()
character:WaitForChild("HumanoidRootPart")
local mock=Instance.new("Model")
mock.Parent=workspace
local goal=Instance.new("Part")
goal.Name="HumanoidRootPart"
goal.Size=Vector3.one
goal.Anchored=true
goal.Position=model.AnomalyAnchor["101"].Position+Vector3.new(0,3,0)
goal.Parent=mock
room.Target:PivotTo(model.AnomalyAnchor.Corridor.CFrame)
room.Triggered=os.clock()
local chase=require(server.Chase)
local stop=chase.Start({Character=mock},room,function() end)
task.wait(8)
local before=room.Target:GetPivot().Position
print("[HP32] target distance", (before-goal.Position).Magnitude)
assert((before-goal.Position).Magnitude < 9)
goal.Position=model.AnomalyAnchor["102"].Position+Vector3.new(0,3,0)
chase.Stun(room)
task.wait(3.2)
assert((room.Target:GetPivot().Position-before).Magnitude<0.1)
task.wait(10)
assert((room.Target:GetPivot().Position-goal.Position).Magnitude < 10)
stop()
model:Destroy()
mock:Destroy()
print("[HP32] chase through 101 and 102 + stun PASS")
