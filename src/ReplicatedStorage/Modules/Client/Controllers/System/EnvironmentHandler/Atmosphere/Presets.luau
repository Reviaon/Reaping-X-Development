local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require("../Config")

local Presets = {}

local tweens: { Tween } = {}
local added: { [Instance]: { [string]: Instance } } = {}
local warned: { [string]: boolean } = {}

local function warnOnce(message: string)
	if warned[message] then return end

	warned[message] = true
	warn(`[EnvironmentHandler] {message}`)
end

local function root(): Instance?
	local found: Instance? = ReplicatedStorage

	for _, segment in Config.Presets do
		found = found and found:WaitForChild(segment, 5)
	end

	return found
end

local fade = Config.Fade

local function light(instance: Instance, name: string, value: any)
	if type(value) == "number" or typeof(value) == "Color3" then
		local ok, tween = pcall(TweenService.Create, TweenService, instance, fade, { [name] = value })

		if ok then
			table.insert(tweens, tween)
			tween:Play()
			return
		end
	elseif pcall(function() (instance :: any)[name] = value end) then
		return
	end

	warnOnce(`{instance.ClassName} has no property "{name}" to light`)
end

local function merge(presets: { Instance }, child: string): { [string]: Instance }
	local merged = {}

	for _, preset in presets do
		local folder = preset:FindFirstChild(child)

		for _, source in if folder then folder:GetChildren() else {} do
			merged[source.Name] = source
		end
	end

	return merged
end

local function cross(sources: { [string]: Instance }, target: Instance)
	local ours = added[target] or {}
	added[target] = ours

	for name, source in sources do
		local live = target:FindFirstChild(name)
		local properties = Config.Properties[source.ClassName]

		if not live or ours[name] and live.ClassName ~= source.ClassName then
			if live then live:Destroy() end

			local clone = source:Clone()
			clone.Parent = target
			ours[name] = clone
		elseif live.ClassName ~= source.ClassName then
			warnOnce(`{live:GetFullName()} is a {live.ClassName}, the preset's is a {source.ClassName}; left alone`)
		elseif not properties then
			warnOnce(`No Config.Properties for {source.ClassName}; "{name}" skipped`)
		else
			for _, property in properties do
				local ok, value = pcall(function() return (source :: any)[property] end)

				if ok then
					light(live, property, value)
				end
			end
		end
	end

	for name, clone in ours do
		if not sources[name] then
			clone:Destroy()
			ours[name] = nil
		end
	end
end

function Presets.Apply(sets: { string }, time: string, over: number?)
	fade = if over then TweenInfo.new(over, Config.Fade.EasingStyle, Config.Fade.EasingDirection) else Config.Fade

	local folder = root()
	local presets: { Instance } = {}

	for _, set in sets do
		local preset = folder and folder:FindFirstChild(set)
		preset = preset and preset:FindFirstChild(time)

		if preset then
			table.insert(presets, preset)
		else
			warnOnce(`No lighting preset Storage.Lighting.{set}.{time}`)
		end
	end

	if #presets == 0 then return end

	for _, tween in tweens do
		tween:Cancel()
	end

	table.clear(tweens)

	for name, value in merge(presets, "Lighting") do
		if value:IsA("ValueBase") and not Config.ClockOwned[name] then
			light(Lighting, name, (value :: any).Value)
		end
	end

	cross(merge(presets, "InLighting"), Lighting)

	local camera = workspace.CurrentCamera

	if camera then
		cross(merge(presets, "InCamera"), camera)
	end
end

return Presets
