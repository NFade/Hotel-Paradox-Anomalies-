local config = require(game:GetService("ReplicatedStorage").Shared.Configs.UpgradesConfig)

return function(hud)
	local lobby = workspace:WaitForChild("HotelParadox"):WaitForChild("Lobby")
	while task.wait(0.5) do
		local state = hud.State
		if not state.Timers or state.Location then continue end
		local now = math.floor(workspace:GetServerTimeNow())
		local station = lobby:FindFirstChild("Drone")
		if station and state.Drone then
			local left = math.max(0,state.SearchAt-now)
			station.Sign.Title.Text = string.format("ПОИСК\n%02d:%02d", math.floor(left/60), left%60)
			station.ProximityPrompt.ActionText = "Проверить дрон"
		end
		for name, level in {Speed=state.Speed, DroneLuck=state.DroneLuck} do
			local pad = lobby:FindFirstChild(name)
			if pad then
				local title = if name=="Speed" then "Скорость" else "Удача"
				pad.Sign.Title.Text = title.." "..level.."\n↑ $"..config.DroneCost(level)
				pad.ProximityPrompt.ActionText = title.." ↑ $"..config.DroneCost(level)
			end
		end
		local film = lobby:FindFirstChild("Film")
		if film then
			local level = state.FilmLevel or 0
			local maxFilm = config.MaxFilm(level, state.Pass == true)
			film.Sign.Title.Text = "FILM "..level.." ("..maxFilm..")\n↑ $"..config.FilmCost(level)
			film.ProximityPrompt.ActionText = "Плёнка ↑ $"..config.FilmCost(level)
		end
		local hard = lobby:FindFirstChild("Hard")
		if hard and state.Prestige >= 1 then
			hard.Sign.Title.Text = "ENTER\nRare rooms + mods"
		end
		for i, required in config.VaultRequirements do
			local door = lobby:FindFirstChild("Vault"..i)
			if not door or state.Prestige < required then continue end
			local finish = state.Timers[tostring(i)]
			local remaining = if finish then math.max(0,finish-now) else 0
			local title = if state.Drone then "Пусто" else "Купите дрон"
			local color = "617692"
			if finish == 0 then
				title, color = "Начать взлом","FFBC65"
			elseif remaining > 0 then
				title = string.format("%02d:%02d", math.floor(remaining/60),remaining%60)
				color = "FFBC65"
			elseif finish then
				title, color = "READY • ENTER","54FFE0"
			end
			door.Sign.Title.Text = "0"..i.."\n"..title
			door.ProximityPrompt.ActionText = title
			local strip = lobby["Lock"..i]
			strip.Color = Color3.fromHex(color)
			strip.PointLight.Color = strip.Color
		end
	end
end
