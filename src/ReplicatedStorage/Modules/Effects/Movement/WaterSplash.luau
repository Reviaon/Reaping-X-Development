local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PATH = { "Storage", "Particles", "MovementVFX", "Swimming", "Splash" }
local TIMEOUT = 10
local LIFE = 3
local EMIT_ATTRIBUTE = "EmitCount"
local EMIT_COUNT = 1

local template: Attachment? = nil

local function fetch(): Attachment?
	if template then return template end

	local found: Instance? = ReplicatedStorage

	for _, segment in PATH do
		found = found and found:WaitForChild(segment, TIMEOUT)
	end

	if found and found:IsA("Attachment") then
		template = found
	else
		warn(`[WaterSplash] No {table.concat(PATH, ".")} attachment, so nobody splashes`)
	end

	return template
end

return function(info)
	local position = if type(info) == "table" then info.Position else nil
	if typeof(position) ~= "Vector3" then return end

	local set = fetch()
	if not set then return end

	local attachment = set:Clone()
	attachment.Parent = workspace.Terrain
	attachment.WorldPosition = position

	for _, descendant in attachment:GetDescendants() do
		if descendant:IsA("ParticleEmitter") then
			descendant:Emit(tonumber(descendant:GetAttribute(EMIT_ATTRIBUTE)) or EMIT_COUNT)
		elseif descendant:IsA("Sound") then
			descendant:Play()
		end
	end

	Debris:AddItem(attachment, LIFE)
end
