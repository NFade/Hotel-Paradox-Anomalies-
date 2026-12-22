local Rewards = {}
local daily = { 100, 150, 200, 250, 300, 400, 750 }
local codes = { HOTEL500 = 500 }

function Rewards.Daily(data, now)
	local today = math.floor(now / 86400)
	local last = data.LastDailyDay or -1
	local available = today > last
	local day = data.DailyStep or 0
	if available then day = if today == last + 1 then day % #daily + 1 else 1 end
	return { Day = day, Available = available, Amounts = daily, Date = today }
end

function Rewards.ClaimDaily(data, now)
	local reward = Rewards.Daily(data, now)
	if not reward.Available then return 0 end
	data.LastDailyDay, data.DailyStep = reward.Date, reward.Day
	local cash = daily[reward.Day]
	data.Cash += cash
	return cash
end

function Rewards.Code(data, input)
	if type(input) ~= "string" or #input > 32 then return 0 end
	local key = string.upper(string.match(input, "^%s*(.-)%s*$"))
	if not codes[key] or data.RedeemedCodes[key] then return 0 end
	data.RedeemedCodes[key] = true
	data.Cash += codes[key]
	return codes[key]
end

function Rewards.Group(data, member)
	if not member or data.GroupPaid then return 0 end
	data.GroupPaid = true
	data.Cash += 500
	return 500
end

return Rewards
