local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PATH = { "Storage", "Particles", "MovementVFX", "Swimming", "Body" }
local LIMBS = { "Right Arm", "Left Arm", "Right Leg", "Left Leg" }
local TIMEOUT = 10

type Record = { Switches: { ParticleEmitter | Trail }, Active: boolean }

local worn: { [Model]: Record } = setmetatable({}, { __mode = "k" }) :: any
local template: Instance? = nil

local function fetch(): Instance?
	if template then return template end

	local found: Instance? = ReplicatedStorage

	for _, segment in PATH do
		found = found and found:WaitForChild(segment, TIMEOUT)
	end

	template = found

	if not found then
		warn(`[SwimBody] No {table.concat(PATH, ".")}, so bodies wear nothing under the water`)
	end

	return found
end

local function wear(character: Model): Record?
	local record = worn[character]
	if record then return record end

	local set = fetch()
	if not set then return nil end

	local switches = {}

	for _, name in LIMBS do
		local limb = character:FindFirstChild(name)
		if not limb then continue end

		local bundle = set:Clone()

		for _, piece in bundle:GetChildren() do
			piece.Parent = limb
		end

		bundle:Destroy()

		for _, descendant in limb:GetDescendants() do
			if (descendant:IsA("ParticleEmitter") or descendant:IsA("Trail")) and descendant.Enabled then
				descendant.Enabled = false
				table.insert(switches, descendant)
			end
		end
	end

	local made = { Switches = switches, Active = false }
	worn[character] = made

	return made
end

return function(info)
	local character = if type(info) == "table" then info.Character else nil
	local on = type(info) == "table" and info.On == true

	if typeof(character) ~= "Instance" or not character:IsA("Model") or not character.Parent then return end

	local record = if on then wear(character) else worn[character]
	if not record or record.Active == on then return end

	record.Active = on

	for _, switch in record.Switches do
		switch.Enabled = on
	end
end
