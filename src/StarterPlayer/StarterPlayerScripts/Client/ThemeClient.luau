local lighting = game:GetService("Lighting")
local themes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Configs.HotelThemesConfig)

local function effect(class, name)
	local existing = lighting:FindFirstChildOfClass(class)
	if existing then return existing end
	local instance = Instance.new(class)
	instance.Name = name
	instance.Parent = lighting
	return instance
end

local function rgb(list)
	return Color3.fromRGB(list[1], list[2], list[3])
end

local function applyLighting(cfg)
	lighting.ClockTime = cfg.ClockTime
	lighting.Ambient = rgb(cfg.Ambient)
	lighting.OutdoorAmbient = rgb(cfg.OutdoorAmbient)
	lighting.Brightness = cfg.Brightness
	lighting.ExposureCompensation = cfg.Exposure

	local air = effect("Atmosphere", "HotelAir")
	air.Density = cfg.Atmosphere.Density
	air.Offset = cfg.Atmosphere.Offset
	air.Color = rgb(cfg.Atmosphere.Color)
	air.Decay = rgb(cfg.Atmosphere.Decay)
	air.Haze = cfg.Atmosphere.Haze

	local grade = effect("ColorCorrectionEffect", "NightGrade")
	grade.Enabled = true
	grade.Contrast = cfg.ColorCorrection.Contrast
	grade.Saturation = cfg.ColorCorrection.Saturation
	grade.Brightness = cfg.ColorCorrection.Brightness
	grade.TintColor = rgb(cfg.ColorCorrection.TintColor)

	local glow = effect("BloomEffect", "LampBloom")
	glow.Enabled = true
	glow.Intensity = cfg.Bloom.Intensity
	glow.Size = cfg.Bloom.Size
	glow.Threshold = cfg.Bloom.Threshold
end

return function(hud)
	local sound = Instance.new("Sound")
	sound.Name = "HotelThemeAmbience"
	sound.Looped = true
	sound.Parent = game:GetService("SoundService")

	local currentKey = "Lobby"
	task.spawn(function()
		while task.wait(0.2) do
			local state = hud.State
			local key = if state.Location then (state.ThemeId or "Classic") else "Lobby"
			if key == currentKey then continue end
			currentKey = key
			if key == "Lobby" then
				applyLighting(themes.LobbyLighting)
				sound:Stop()
				sound.SoundId = ""
			else
				local theme = themes.ById[key] or themes.ById.Classic
				applyLighting(theme.Lighting)
				sound:Stop()
				sound.SoundId = theme.AmbienceSoundId or ""
				sound.Volume = theme.AmbienceVolume or 0.3
				if sound.SoundId ~= "" then
					sound:Play()
				end
			end
		end
	end)
end
