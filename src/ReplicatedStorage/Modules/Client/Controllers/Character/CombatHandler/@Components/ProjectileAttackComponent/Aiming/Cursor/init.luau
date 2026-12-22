local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Phase = require("@self/Phase")

local Cursor = {}

local cursorHandler = nil
local shotPoint: Vector2? = nil

local function handler()
	if not cursorHandler then
		local ok, found = pcall(function()
			return require(ReplicatedStorage:WaitForChild("JLoader")).GetHandler("CursorHandler")
		end)

		if ok then
			cursorHandler = found
		end
	end

	return cursorHandler
end

function Cursor.Update(controller, state)
	local cursor = handler()
	local view = cursor and Phase.Resolve(controller, state)

	if view then
		cursor:Present(view)
	end
end

function Cursor.Loosed(controller, _state)
	shotPoint = nil

	local cursor = handler()
	local style = Phase.StyleOf(controller)
	if not cursor or not style then return end

	shotPoint = if style.FollowHits then nil else cursor:Point()
	cursor:Kick(style.Sight)
end

function Cursor.ShotPoint(): Vector2?
	return shotPoint
end

function Cursor.Reported(weaponId: string, point: Vector2?)
	local cursor = handler()

	if cursor then
		cursor:Expect(weaponId, point)
	end
end

function Cursor.Reset()
	shotPoint = nil

	local cursor = handler()

	if cursor then
		cursor:Clear()
	end
end

return Cursor
