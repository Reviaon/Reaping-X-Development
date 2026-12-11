local Config = require("./Config")
local Bodies = require("@self/Bodies")
local Dodge = require("@self/Dodge")
local Entry = require("@self/Water")

local Ray = {}

Ray.Dodging = Dodge.Dodging
Ray.Owner = Bodies.Owner
Ray.Entry = Entry.Find

local function world(a: Vector3, delta: Vector3, params: RaycastParams): RaycastResult?
	local result = workspace:Raycast(a, delta, params)
	local passes = 0

	while result and passes < Config.MaxPasses do
		local through = if Config.PassThrough[result.Instance.Name] then result.Instance else Dodge.Of(result.Instance) or Bodies.Immune(result.Instance)
		if not through then break end

		params:AddToFilter(through)
		result = workspace:Raycast(a, delta, params)
		passes += 1
	end

	return result
end

function Ray.Cast(a: Vector3, delta: Vector3, params: RaycastParams, radius: number?): RaycastResult?
	local solid = world(a, delta, params)
	local body = Bodies.Cast(a, delta, params, radius)

	if solid and body then
		return if (body.Position - a).Magnitude < (solid.Position - a).Magnitude then body else solid
	end

	return solid or body
end

return Ray
