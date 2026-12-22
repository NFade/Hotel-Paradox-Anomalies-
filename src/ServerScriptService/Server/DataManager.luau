local Players = game:GetService("Players")
local studio = game:GetService("RunService"):IsStudio()
local ProfileStore = require(game:GetService("ServerScriptService").ServerPackages.ProfileStore)
local config = require(game:GetService("ReplicatedStorage").Shared.Configs.UpgradesConfig)
local progression = require(script.Parent.Progression)
local quests = require(script.Parent.QuestsManager)
local rewards = require(script.Parent.Rewards)
local store = ProfileStore.New(if studio then "HotelParadox_Studio_v1" else "HotelParadox_v1", {
	Cash = 0, XP = 0, Prestige = 0, BestStreak = 0,
	Upgrades = { LuckLevel = 0, FilmLevel = 0, DroneUnlocked = false, DroneSpeedLevel = 0, DroneLuckLevel = 0 },
	Index = { Anomalies = {}, Locations = {}, Themes = {}, Rooms = {}, Modifiers = {}, EquippedTitle = "", EquippedShowcaseId = "" },
	Vault = { MaxSlots = 3, Doors = {}, FirstStarted = false },
	RedeemedCodes = {}, LastDailyDay = -1, DailyStep = 0, GroupPaid = false,
	LastLogoutUnix = 0, MockExtraScan = false, CompletedFirstOnboarding = false, CleanRooms = 0, SeenCleanIntro = false,
})
local sessions = {}
local DataManager = {}

function DataManager.Get(player)
	local session = sessions[player]
	if session and session.Profile:IsActive() then return session end
	return nil
end

function DataManager.HasAccess()
	return ProfileStore.DataStoreState == "Access"
end

function DataManager.CheckGroup(player, session)
	if config.GroupId <= 0 or session.CheckingGroup then return nil end
	session.CheckingGroup = true
	local ok, member = pcall(function() return player:IsInGroupAsync(config.GroupId) end)
	session.CheckingGroup = false
	if not ok or DataManager.Get(player) ~= session then return nil end
	session.Member = member
	return rewards.Group(session.Data, member)
end

function DataManager.Load(player, onLoaded)
	local ok, profile = pcall(function()
		return store:StartSessionAsync("Player_" .. player.UserId, {
			Cancel = function() return player.Parent ~= Players end,
		})
	end)
	if not ok or not profile then
		if not ok then warn("[Hotel Paradox] Profile load failed", profile) end
		if player.Parent == Players then player:Kick("Could not load profile. Please rejoin.") end
		return
	end
	if player.Parent ~= Players then
		profile:EndSession()
		return
	end
	if player.UserId > 0 then profile:AddUserId(player.UserId) end
	-- Players who already cleared the opening rooms in 3.2 keep that progress.
	if profile.Data.CompletedFirstOnboarding == nil and (profile.Data.BestStreak or 0) >= 2 then
		profile.Data.CompletedFirstOnboarding = true
	end
	profile:Reconcile()
	local data = profile.Data
	progression.Reconcile(data.Index)
	quests.Init(data)
	data.Vault.MaxSlots = progression.Slots(data.Prestige)
	-- Old MVP doors were complimentary samples, never real drone finds.
	if not data.Upgrades.DroneUnlocked then
		data.Vault.Doors = {}
		data.Vault.FirstStarted = false
	end
	local session = { Profile = profile, Data = data, Member = false, Streak = 0 }
	sessions[player] = session
	profile.OnSessionEnd:Connect(function()
		if sessions[player] ~= session then return end
		sessions[player] = nil
		if player.Parent == Players then player:Kick("Profile closed. Please rejoin.") end
	end)
	print("[Hotel Paradox] Profile loaded", player.Name, ProfileStore.DataStoreState)
	onLoaded(player)
	if DataManager.CheckGroup(player, session) then onLoaded(player) end
end

function DataManager.Close(player)
	local session = sessions[player]
	sessions[player] = nil
	if session and session.Profile:IsActive() then
		session.Data.LastLogoutUnix = os.time()
		session.Profile:EndSession()
	end
end

return DataManager
