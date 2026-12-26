local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local Config = require("@self/Config")

local random = Random.new()
local template: Attachment? = nil

local function fetch(): Attachment?
	if template then return template end

	local found: Instance? = ReplicatedStorage

	for _, segment in Config.Path do
		found = found and found:WaitForChild(segment, Config.Timeout)
	end

	if found and found:IsA("Attachment") then
		template = found
	else
		warn(`[WaterSplash] No {table.concat(Config.Path, ".")} attachment, so nobody splashes`)
	end

	return template
end

local function ripple(position: Vector3, scale: number?, kind: string?)
	local chosen = kind or Config.Ripple
	if chosen == "" then return end

	local size = math.clamp(scale or 1, Config.RippleScale.Min, Config.RippleScale.Max)
	local Splashes = Jloader.GlobalFunctions.Splashes

	Jloader.GlobalFunctions.Ripples.Emit(chosen, position, nil, { Scale = size })

	if Splashes.Has(chosen) then
		Splashes.Emit(chosen, position, size)
	end
end

local function shrink(emitter: ParticleEmitter, size: number)
	local keys = {}

	for _, key in emitter.Size.Keypoints do
		table.insert(keys, NumberSequenceKeypoint.new(key.Time, key.Value * size, key.Envelope * size))
	end

	emitter.Size = NumberSequence.new(keys)
	emitter.Speed = NumberRange.new(emitter.Speed.Min * size, emitter.Speed.Max * size)
	emitter.Acceleration *= size
end

return function(info)
	local position = if type(info) == "table" then info.Position else nil
	if typeof(position) ~= "Vector3" then return end

	ripple(position, if type(info.Scale) == "number" then info.Scale else nil, if type(info.Ripple) == "string" then info.Ripple else nil)

	local volume = if type(info.Volume) == "number" then info.Volume else 1
	local pitch = if type(info.Pitch) == "number" then info.Pitch else 1
	local size = math.clamp(if type(info.Size) == "number" then info.Size else 1, Config.Size.Min, Config.Size.Max)

	if type(info.Splash) == "string" then
		Jloader.GlobalFunctions.Splashes.Emit(info.Splash, position)
	end

	local set = fetch()
	if not set then return end

	local attachment = set:Clone()
	attachment.Parent = workspace.Terrain
	attachment.WorldPosition = position

	for _, descendant in attachment:GetDescendants() do
		if descendant:IsA("ParticleEmitter") then
			if not Config.Skip[descendant.Name] then
				local count = tonumber(descendant:GetAttribute(Config.EmitAttribute)) or Config.EmitCount

				if size ~= 1 then
					shrink(descendant, size)
				end

				descendant:Emit(math.max(math.round(count * size), 1))
			end
		elseif descendant:IsA("Sound") then
			descendant.Volume *= volume
			descendant.PlaybackSpeed *= pitch * random:NextNumber(Config.Stray.Min, Config.Stray.Max)
			descendant:Play()
		end
	end

	Debris:AddItem(attachment, Config.Life)
end
