local Shot = require("../Shooting/Shot")
local Stance = require("../Pose/Stance")
local ProjectileService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/ProjectileService")
local AimLineService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/AimLineService")

local Line = {}

local function lineFor(state, style: string)
	if state.line and state.lineStyle == style then return state.line end

	Line.Destroy(state)

	state.line = AimLineService.new(style)
	state.lineStyle = style

	if AimLineService.Style(style).Straight then
		state.lineOptions = {
			alpha = 1,
			prepare = function()
				state.lineOptions.params = ProjectileService.Params(state.lineShot)
			end,
		}

		return state.line
	end

	state.lineOptions = {
		alpha = 1,
		path = {
			At = function(t: number): Vector3
				return ProjectileService.PathAt(state.lineShot, t)
			end,
			VelocityAt = function(t: number): Vector3
				return ProjectileService.VelocityAt(state.lineShot, t)
			end,
		},
		prepare = function()
			state.lineParams = ProjectileService.Params(state.lineShot)
		end,
		cast = function(from: number, to: number)
			local result, at = ProjectileService.Cast(state.lineShot, from, to, state.lineParams)
			local entry, entered = ProjectileService.Entry(state.lineShot, from, at)

			if entry then return entry, entered end

			return result, at
		end,
	}

	return state.line
end

local function alphaOf(state): number
	if state.phase == "Holding" then return 1 end
	if state.phase ~= "Drawing" or not state.clipLength or state.clipLength <= 0 then return 0 end

	return math.clamp((os.clock() - state.phaseStart) / state.clipLength, 0, 1)
end

local function styleOf(controller, projectile): string?
	if not projectile then return nil end

	local stance = Stance.Of(controller, projectile)
	local style = if stance and stance.aim_line then stance.aim_line else projectile.aim_line

	return if typeof(style) == "string" then style else nil
end

function Line.Update(controller, state, projectile)
	local style = styleOf(controller, projectile)
	local alpha = if typeof(style) == "string" then alphaOf(state) else 0
	if alpha <= 0 then return Line.Hide(state) end

	local shot = Shot.Build(controller, state, projectile)
	if not shot then return Line.Hide(state) end

	local line = lineFor(state, style)

	state.lineShot = shot
	state.lineOptions.alpha = alpha

	line:Draw(shot.Origin, shot.Direction * shot.Speed, shot.Gravity, ProjectileService.Lifetime(shot), state.lineOptions)
end

function Line.Hide(state)
	if state.line then
		state.line:Hide()
	end
end

function Line.Destroy(state)
	if state.line then
		state.line:Destroy()
	end

	state.line = nil
	state.lineStyle = nil
	state.lineOptions = nil
	state.lineShot = nil
	state.lineParams = nil
end

return Line
