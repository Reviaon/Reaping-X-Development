--[[@
	**Rest**: lays a pickup flat on a surface (`World/Lay`)
	- It's held in place and nothing collides with it or touches it
]]
local Lay = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Lay")

local Rest = {}

local function still(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
end

function Rest.Bounds(instance: PVInstance): (CFrame, Vector3)
	if instance:IsA("Model") then return instance:GetBoundingBox() end
	if instance:IsA("BasePart") then return instance.CFrame, instance.Size end

	return instance:GetPivot(), Vector3.zero
end

function Rest.Still(instance: PVInstance)
	if instance:IsA("BasePart") then
		still(instance)
	end

	for _, part in instance:GetDescendants() do
		if part:IsA("BasePart") then
			still(part)
		end
	end
end

function Rest.Lay(instance: PVInstance, surface: CFrame)
	Rest.Still(instance)

	local bounds, size = Rest.Bounds(instance)

	instance:PivotTo(Lay.Frame(size, surface) * bounds:ToObjectSpace(instance:GetPivot()))
end

return Rest
