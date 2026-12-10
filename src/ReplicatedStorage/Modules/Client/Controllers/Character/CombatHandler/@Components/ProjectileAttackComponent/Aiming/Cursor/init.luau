local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Phase = require("@self/Phase")

local Cursor = {}

local cursorHandler = nil
local releasing = nil
local releaseCount = 0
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

local function finishRelease()
	releasing = nil
end

function Cursor.Update(controller, state)
	local cursor = handler()
	if not cursor then return end

	local view = releasing or Phase.Resolve(controller, state)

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

	if not style.Released then return end

	releaseCount += 1
	releasing = { Sheet = style.Released, Token = releaseCount, OnDone = finishRelease }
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

function Cursor.Surface(point: Vector2?)
	local cursor = handler()

	if cursor then
		cursor:Flash("Surface", point)
	end
end

function Cursor.Reset()
	releasing = nil
	shotPoint = nil

	local cursor = handler()

	if cursor then
		cursor:Clear()
	end
end

return Cursor
