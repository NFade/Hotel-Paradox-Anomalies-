local catalog = require(game:GetService("ReplicatedStorage").Shared.Configs.IndexCatalog)
local Quests = {}
local definitions = {
	{ Kind = "Floor", Title = "Пройти 3 этажа", Goal = 3, Cash = 300 },
	{ Kind = "Entry", Title = "Открыть запись Index", Goal = 1, Cash = 150 },
	{ Kind = "Combo", Title = "Снять 2 аномалии за этаж", Goal = 1, Cash = 250 },
	{ Kind = "Key", Title = "Подобрать золотой ключ", Goal = 1, Cash = 400 },
	{ Kind = "Special", Title = "Снимок в особой комнате или санузле", Goal = 1, Cash = 350 },
}

local function replace(data, slot)
	local state = data.Quests
	local active = {}
	for _, quest in state.Slots do active[quest.Kind] = true end
	if catalog.Progress(data.Index) == catalog.Total then active.Entry = true end
	for _ = 1, #definitions do
		state.Cursor = state.Cursor % #definitions + 1
		local def = definitions[state.Cursor]
		if not active[def.Kind] then
			state.Sequence += 1
			local quest = table.clone(def)
			quest.Id, quest.Progress = state.Sequence, 0
			state.Slots[slot] = quest
			return
		end
	end
end

function Quests.Init(data)
	data.Quests = data.Quests or { Cursor = 0, Sequence = 0, Slots = {} }
	for slot = 1, 3 do
		if not data.Quests.Slots[slot] then replace(data, slot) end
	end
end

function Quests.Advance(data, kind)
	if not data.Quests then return end
	for _, quest in data.Quests.Slots do
		if quest.Kind == kind then quest.Progress = math.min(quest.Goal, quest.Progress + 1) end
	end
end

function Quests.Claim(data, id)
	for slot, quest in data.Quests.Slots do
		if quest.Id == id and quest.Progress >= quest.Goal then
			data.Cash += quest.Cash
			replace(data, slot)
			return quest.Cash
		end
	end
	return 0
end

return Quests
