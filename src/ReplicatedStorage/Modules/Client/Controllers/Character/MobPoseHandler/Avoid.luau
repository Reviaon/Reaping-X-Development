--[[@
	**Avoid**: turns a mob's head aside from a wall or tree it would poke into
	- **Asks** whether the head fits where it is about to point; if not, takes the nearest way it does, up to `bend.look` either side
	- **The faster it goes**, the earlier it looks
	- **Slopes** and anything a body walks through don't count
	- **The server** keeps the body far enough back that one side is nearly always open (`MobService/Body/Movement/Snout`)
]]
local Config = require("./Config")
local Ground = require("./Ground")
local Types = require("./Types")

local Avoid = {}

local function room(from: Vector3, look: Vector3, angle: number, length: number, girth: number): number
	local hit = workspace:Spherecast(from, girth, CFrame.Angles(0, math.rad(angle), 0) * look * length, Ground.Params())

	return if hit and hit.Normal.Y < Config.Avoid.Walkable then hit.Distance else length
end

function Avoid.Angle(body: Types.Body, wanted: number, speed: number): number?
	local settings = Config.Avoid
	local neck = body.Neck
	local nose = body.Model:GetAttribute(settings.Nose)
	if not neck or type(nose) ~= "number" then return nil end

	local frame = body.Root.CFrame
	local look = Vector3.new(frame.LookVector.X, 0, frame.LookVector.Z)
	if look.Magnitude < 1e-3 then return nil end

	look = look.Unit

	local from = neck.TransformedWorldCFrame.Position
	local girth = body.Bend.girth
	local length = nose - (from - frame.Position):Dot(look) + settings.Margin + speed * settings.Early - girth
	if length <= 0 or room(from, look, wanted, length, girth) >= length then return nil end

	local most = body.Bend.look
	local best, bestRoom = wanted, -1

	for step = settings.Step, most * 2, settings.Step do
		for _, side in { body.DodgeSide, -body.DodgeSide } do
			local angle = wanted + side * step
			if math.abs(angle) > most then continue end

			local open = room(from, look, angle, length, girth)

			if open >= length then
				body.DodgeSide = side
				return angle
			end

			if open > bestRoom then
				best, bestRoom = angle, open
			end
		end
	end

	return best
end

return Avoid
