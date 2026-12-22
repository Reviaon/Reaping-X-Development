--[[@
	**Doors**: map doors that swing on their hinge, read the same way by the server and every client
	- **The plan** is written to attributes on the leaf (`DoorService`, server) as server times; every client works out the angle from `GetServerTimeNow`, so the swing is smooth and nothing ticks over the network
	- **Pose** turns each part from where it sits when shut, so a door never drifts however often it's used
	- **Handles:** `Handle` is where a leaf's handle is right now, or at any angle, and `Leaf` the leaf a prompt opens (`DoorPushHandler` puts a hand on it)
]]
local Config = require("@self/Config")
local Types = require("@self/Types")

local Doors = { Config = Config }

export type Plan = Types.Plan
export type Kind = Types.Kind

local function smooth(value: number): number
	local x = math.clamp(value, 0, 1)
	return x * x * (3 - 2 * x)
end

function Doors.Rest(leaf: Instance, hinge: CFrame, handle: Vector3)
	local names = Config.Attributes

	leaf:SetAttribute(names.Hinge, hinge)
	leaf:SetAttribute(names.Handle, handle)
	leaf:SetAttribute(names.From, 0)
	leaf:SetAttribute(names.To, 0)
	leaf:SetAttribute(names.Seconds, 0)
	leaf:SetAttribute(names.Start, 0)
end

function Doors.Write(leaf: Instance, plan: Plan)
	local names = Config.Attributes

	leaf:SetAttribute(names.Hinge, plan.Hinge)
	leaf:SetAttribute(names.From, plan.From)
	leaf:SetAttribute(names.To, plan.To)
	leaf:SetAttribute(names.Seconds, plan.Seconds)
	leaf:SetAttribute(names.Start, plan.Start)
	leaf:AddTag(Config.Tag)
end

function Doors.Read(leaf: Instance): Plan?
	local names = Config.Attributes
	local hinge, start, seconds = leaf:GetAttribute(names.Hinge), leaf:GetAttribute(names.Start), leaf:GetAttribute(names.Seconds)
	local from, to = leaf:GetAttribute(names.From), leaf:GetAttribute(names.To)

	if typeof(hinge) ~= "CFrame" or typeof(start) ~= "number" or typeof(seconds) ~= "number" then return nil end
	if typeof(from) ~= "number" or typeof(to) ~= "number" then return nil end

	return { Hinge = hinge, From = from, To = to, Start = start, Seconds = seconds }
end

function Doors.Angle(plan: Plan, now: number): number
	if plan.Seconds <= 0 then return plan.To end

	return math.lerp(plan.From, plan.To, smooth(math.max((now - plan.Start) / plan.Seconds, 0) ^ Config.Shove))
end

function Doors.Turn(hinge: CFrame, degrees: number): CFrame
	return hinge * CFrame.Angles(0, math.rad(degrees), 0) * hinge:Inverse()
end

function Doors.Handle(leaf: Instance, now: number, degrees: number?): Vector3?
	local plan = Doors.Read(leaf)
	local handle = leaf:GetAttribute(Config.Attributes.Handle)
	if not plan or typeof(handle) ~= "Vector3" then return nil end

	return Doors.Turn(plan.Hinge, degrees or Doors.Angle(plan, now)) * plan.Hinge * handle
end

function Doors.Leaf(prompt: ProximityPrompt): Instance?
	return prompt:FindFirstAncestorOfClass("Model")
end

function Doors.Pose(leaf: Instance, hinge: CFrame, degrees: number)
	local turn = Doors.Turn(hinge, degrees)
	local parts: { BasePart } = {}
	local frames: { CFrame } = {}

	for _, part in leaf:GetDescendants() do
		local shut = part:IsA("BasePart") and part:GetAttribute(Config.Attributes.Shut)

		if typeof(shut) == "CFrame" then
			table.insert(parts, part :: BasePart)
			table.insert(frames, turn * shut)
		end
	end

	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

return Doors
