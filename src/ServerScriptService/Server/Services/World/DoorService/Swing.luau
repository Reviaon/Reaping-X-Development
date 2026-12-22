local Doors = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Doors")

local Clearance = require("./Clearance")
local Config = require("./Config")
local Leaf = require("./Leaf")
local Types = require("./Types")

local Swing = {}

local function settle(leaf: Types.Leaf)
	local back = Doors.Turn(leaf.Hinge, leaf.Angle):Inverse()
	local name = Doors.Config.Attributes.Shut

	for _, part in leaf.Model:GetDescendants() do
		if part:IsA("BasePart") and part.Name ~= Config.Prompt.Name and part:GetAttribute(name) == nil then
			part:SetAttribute(name, back * part.CFrame)
		end
	end
end

local function yield(leaf: Types.Leaf)
	for _, part in Leaf.Parts(leaf) do
		if not leaf.Groups[part] then
			leaf.Groups[part] = part.CollisionGroup
		end

		part.CollisionGroup = Config.Group
	end
end

local function harden(leaf: Types.Leaf)
	for part, group in leaf.Groups do
		part.CollisionGroup = group
	end

	table.clear(leaf.Groups)
end

local function plan(leaf: Types.Leaf, angle: number, seconds: number)
	settle(leaf)

	Doors.Write(leaf.Model, {
		Hinge = leaf.Hinge,
		From = if seconds > 0 then leaf.Angle else angle,
		To = angle,
		Start = workspace:GetServerTimeNow() + if seconds > 0 then Config.Lead else 0,
		Seconds = seconds,
	})

	leaf.Angle = angle
	leaf.Swings += 1
end

function Swing.To(leaf: Types.Leaf, angle: number)
	local seconds = leaf.Kind.Seconds

	plan(leaf, angle, seconds)
	yield(leaf)

	local mine = leaf.Swings

	task.delay(Config.Lead + seconds, function()
		if leaf.Swings ~= mine or not leaf.Model.Parent then return end

		Doors.Pose(leaf.Model, leaf.Hinge, angle)

		while leaf.Swings == mine and leaf.Model.Parent and Clearance.Bodies(Leaf.Parts(leaf)) do
			task.wait(Config.Recheck)
		end

		if leaf.Swings == mine then
			harden(leaf)
		end
	end)
end

function Swing.Shut(leaf: Types.Leaf)
	if leaf.Swings == 0 then return end

	plan(leaf, 0, 0)
	Doors.Pose(leaf.Model, leaf.Hinge, 0)
	harden(leaf)
end

return Swing
