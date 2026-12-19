local lighting = game:GetService("Lighting")

local function effect(class, name)
	local existing = lighting:FindFirstChildOfClass(class)
	if existing then return existing end
	local instance = Instance.new(class)
	instance.Name = name
	instance.Parent = lighting
	return instance
end

return function()
	-- Renderer selection may be locked to Studio. The place also carries the setting.
	local future = pcall(function() lighting.Technology = Enum.Technology.Future end)
	local realistic = pcall(function() lighting.LightingStyle = Enum.LightingStyle.Realistic end)
	if not future and not realistic then
		pcall(function() lighting.Technology = Enum.Technology.ShadowMap end)
	end
	lighting.ClockTime = 1.5
	lighting.GlobalShadows = true
	lighting.ShadowSoftness = 0.45
	lighting.Ambient = Color3.fromRGB(36,38,47)
	lighting.OutdoorAmbient = Color3.fromRGB(52,59,76)
	lighting.Brightness = 1.15
	lighting.ExposureCompensation = -0.08
	lighting.EnvironmentDiffuseScale = 0.22
	lighting.EnvironmentSpecularScale = 0.38

	local air = effect("Atmosphere","HotelAir")
	air.Density = 0.22
	air.Offset = 0.08
	air.Color = Color3.fromRGB(163,175,191)
	air.Decay = Color3.fromRGB(94,103,127)
	air.Haze = 1.15
	air.Glare = 0

	local grade = effect("ColorCorrectionEffect","NightGrade")
	grade.Enabled = true
	grade.Contrast = 0.09
	grade.Saturation = -0.14
	grade.Brightness = 0
	grade.TintColor = Color3.fromRGB(247,249,255)

	local glow = effect("BloomEffect","LampBloom")
	glow.Enabled = true
	glow.Intensity = 0.1
	glow.Size = 14
	glow.Threshold = 1.4
end
