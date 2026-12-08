local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require("./Config")

local Presets = {}

local tweens: { Tween } = {}
local added: { [Instance]: { [string]: Instance } } = {}
local warned: { [string]: boolean } = {}

local function warnOnce(message: string)
	if warned[message] then return end

	warned[message] = true
	warn(`[EnvironmentHandler] {message}`)
end

local function find(path: { string }): Instance?
	local found: Instance? = ReplicatedStorage

	for _, segment in path do
		found = found and found:WaitForChild(segment, 5)
	end

	return found
end

local function light(instance: Instance, name: string, value: any)
	if type(value) == "number" or typeof(value) == "Color3" then
		local ok, tween = pcall(TweenService.Create, TweenService, instance, Config.Fade, { [name] = value })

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

local function cross(folder: Instance?, target: Instance)
	local ours = added[target] or {}
	local wanted: { [string]: boolean } = {}

	added[target] = ours

	for _, source in if folder then folder:GetChildren() else {} do
		local live = target:FindFirstChild(source.Name)
		local properties = Config.Properties[source.ClassName]

		wanted[source.Name] = true

		if not live then
			local clone = source:Clone()
			clone.Parent = target
			ours[source.Name] = clone
		elseif live.ClassName ~= source.ClassName then
			warnOnce(`{live:GetFullName()} is a {live.ClassName}, the preset's is a {source.ClassName}; left alone`)
		elseif not properties then
			warnOnce(`No Config.Properties for {source.ClassName}; "{source.Name}" skipped`)
		else
			for _, name in properties do
				local ok, value = pcall(function() return (source :: any)[name] end)

				if ok then
					light(live, name, value)
				end
			end
		end
	end

	for name, clone in ours do
		if not wanted[name] then
			clone:Destroy()
			ours[name] = nil
		end
	end
end

function Presets.Apply(group: string, time: string)
	local path = table.clone(Config.Presets)
	table.insert(path, group)
	table.insert(path, time)

	local preset = find(path)

	if not preset then
		warnOnce(`No lighting preset {table.concat(path, ".")}`)
		return
	end

	for _, tween in tweens do
		tween:Cancel()
	end

	table.clear(tweens)

	local values = preset:FindFirstChild("Lighting")

	for _, value in if values then values:GetChildren() else {} do
		if value:IsA("ValueBase") and not Config.ClockOwned[value.Name] then
			light(Lighting, value.Name, (value :: any).Value)
		end
	end

	cross(preset:FindFirstChild("InLighting"), Lighting)

	local camera = workspace.CurrentCamera

	if camera then
		cross(preset:FindFirstChild("InCamera"), camera)
	end
end

return Presets
