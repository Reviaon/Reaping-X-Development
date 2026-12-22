local Types = require("./Types")

local Held = {}

function Held.new(parent: Instance?, name: string): Types.Held?
	local joint = parent and parent:FindFirstChild(name)
	if not joint or not joint:IsA("Motor6D") then return nil end

	return { Joint = joint, Base = joint.Transform, Written = nil }
end

function Held.Read(held: Types.Held): CFrame
	local current = held.Joint.Transform

	if current ~= held.Written then
		held.Base = current
	end

	return held.Base
end

function Held.Write(held: Types.Held, transform: CFrame)
	held.Joint.Transform = transform
	held.Written = held.Joint.Transform
end

function Held.Drop(held: Types.Held)
	held.Joint.Transform = Held.Read(held)
end

return Held
