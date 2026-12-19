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
local rolledTiers, counts = {}, {}
local rarity = require(shared.Configs.RarityConfig)
local clean = 0
for i=1,20000 do
	local location, entries = roll.Next(rng, 2, i%2 == 0, clean)
	rolledTiers[location.Tier] = true
	counts[#entries] = true
	clean = if #entries == 0 then clean+1 else 0
	assert(clean <= 2 and #entries <= 3)
	local ids = {}
	for _, item in entries do
		local a = item.Anomaly
		assert(not ids[a.Id] and item.Modifier)
		ids[a.Id] = true
		assert(rarity.Anomalies[a.Tier].Rank >= rarity.Anomalies[rarity.Locations[location.Tier].Min].Rank)
	end
end
for i=0,3 do assert(counts[i]) end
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
	assert(model.Stairs.StairCollision and location.Width-1 == 10)
	assert(model.AnomalyAnchor.Bathroom:GetAttribute("Level") == 1)
	assert(model.AnomalyAnchor.UpperBathroom:GetAttribute("Level") == 2)
	for level,count in {location.Bedrooms,location.UpperBedrooms} do
		assert(count >= 2)
		for index = 1, count do
			local id = tostring(level*100+index)
			assert(model.AnomalyAnchor[id]:GetAttribute("Level") == level)
			assert(model.Doors[id])
		end
	end
	for _,entry in model.Doors:GetChildren() do
		local prompt = entry.Threshold.ProximityPrompt
		assert(prompt.KeyboardKeyCode == Enum.KeyCode.E and prompt.MaxActivationDistance == 8 and not prompt.RequiresLineOfSight)
		assert(math.abs(entry.Panel.Size.X-4.4)<0.01 and math.abs(entry.Panel.Size.Y-7.8)<0.01)
		assert(entry.Panel.PathfindingModifier.PassThrough and entry.Threshold.PathfindingLink.IsBidirectional)
	end
	for _, kind in location.Wings do
		assert(model[kind]:IsA("Model") and model.AnomalyAnchor[kind]:GetAttribute("Kind") == kind)
	end
end
for tier in rarity.Locations do assert(tierCounts[tier] >= 2, tier) end
print("[HP33] 14 floors, anchors and rarity roll PASS")
local catalog = require(shared.Configs.AnomaliesConfig)
local hazard
for _,an in catalog do
	for _,m in rarity.Modifiers do
		local model=builder.Create(modules,loc,5,false)
		local item={Anomaly=an,Modifier=m}
		spawner.Spawn({Encounters={item},Model=model},nil,rng)
		assert(#item.Target:GetChildren()>0 and item.Zone and item.Zone ~= "")
		if an.Hazard then hazard=an end
		item.Cleanup()
		model:Destroy()
	end
end
local sample={FirstFound={Anomaly=hazard,Modifier=normal},Location=loc}
assert(prog.Reward(d,sample,0)==900)
local bonus, xp = prog.Bonus(d,sample,0,{Anomaly=chair,Modifier=normal})
assert(bonus==200 and xp==5)
print("[HP33] 32 combinations and hazard pay PASS")

local model=builder.Create(modules,loc,5,true)
local items={{Anomaly=chair,Modifier=normal},{Anomaly=hazard,Modifier=normal},{Anomaly=catalog[2],Modifier=normal}}
local room={Encounters=items,Model=model,Serial=77,Shots=1}
spawner.Spawn(room,nil,rng)
assert(room.Hazard == items[2] and #model.Anomalies:GetChildren()==3)
assert(items[1].Level ~= items[2].Level)
assert(items[1].Zone ~= items[3].Zone and items[2].Zone ~= items[3].Zone)
items[1].Found=true
assert(string.find(market.Mock(d,room,"Hint",77,nil,0),items[2].Zone,1,true))
print("[HP33] three targets and hint PASS")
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
room.Hazard.Target:PivotTo(model.AnomalyAnchor.Corridor.CFrame)
room.Triggered=os.clock()
local chase=require(server.Chase)
local stop=chase.Start({Character=mock},room,function() end)
task.wait(8)
assert(model.Doors["101"]:GetAttribute("Open"))
local before=room.Hazard.Target:GetPivot().Position
print("[HP32] target distance", (before-goal.Position).Magnitude)
assert((before-goal.Position).Magnitude < 9)
goal.Position=model.AnomalyAnchor["102"].Position+Vector3.new(0,3,0)
chase.Stun(room)
task.wait(3.2)
assert((room.Hazard.Target:GetPivot().Position-before).Magnitude<0.1)
task.wait(10)
assert((room.Hazard.Target:GetPivot().Position-goal.Position).Magnitude < 10)
assert(model.Doors["102"]:GetAttribute("Open"))
stop()
for _, item in items do item.Cleanup() end
model:Destroy()
mock:Destroy()
print("[HP32] chase through 101 and 102 + stun PASS")
