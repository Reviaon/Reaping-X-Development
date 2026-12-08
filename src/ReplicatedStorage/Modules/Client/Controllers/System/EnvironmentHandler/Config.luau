local Types = require("./Types")

return {
	Presets = { "Storage", "Lighting" }, --@ Under ReplicatedStorage; one folder per lighting set, one preset per time of day
	Fade = TweenInfo.new(4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), --@ Crossfade between presets
	ClockOwned = { ClockTime = true }, --@ Lighting values a preset never sets; the clock writes them every frame

	Properties = { --@ What a preset's effect hands its live twin, per class (Luau can't list an instance's properties)
		Atmosphere = { "Color", "Decay", "Density", "Glare", "Haze", "Offset" },
		BloomEffect = { "Enabled", "Intensity", "Size", "Threshold" },
		BlurEffect = { "Enabled", "Size" },
		ColorCorrectionEffect = { "Brightness", "Contrast", "Enabled", "Saturation", "TintColor" },
		ColorGradingEffect = { "Enabled", "TonemapperPreset" },
		DepthOfFieldEffect = { "Enabled", "FarIntensity", "FocusDistance", "InFocusRadius", "NearIntensity" },
		SunRaysEffect = { "Enabled", "Intensity", "Spread" },
		Sky = { "CelestialBodiesShown", "MoonAngularSize", "MoonTextureId", "SkyboxBk", "SkyboxDn",
			"SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp", "StarCount", "SunAngularSize", "SunTextureId" },
	},
} :: Types.Config
