--[[@
	**Drop**: sends a shot so it comes down straight under the mouse, for a weapon with `drop_aim`
	- **The curve** leaves the camera through the mouse, and by every distance has sagged as far as this weapon's shot falls on the way there
	- **`Point`** is where to send the shot so it comes down on the first thing the curve meets. The camera sits beside the archer, so a shot sent at whatever lies far behind a target would pass it by
	- **Straight:** off the middle of the screen, or with the view rolled, a fall leans to one side. The shot is sent that much to the other side, so it comes down straight under the mouse
	- **`Marks`** are how far under the mouse the curve passes each of the weapon's `drop_marks` distances, in pixels, for a sight that shows them; no weapon does now
]]
local Config = require("../Config")
local Types = require("../Types")

local Drop = {}

function Drop.Curve(controller, projectile, muzzle: Vector3, ray: Ray, stance: string?): Types.Curve
	local shot = controller.ProjectileService.NewShot(muzzle, ray.Direction, projectile, controller.Character, nil, stance)

	local view = workspace.CurrentCamera.CFrame
	local ahead = view:VectorToObjectSpace(ray.Direction)

	return {
		Service = controller.ProjectileService,
		Shot = shot,
		Ray = ray,
		Muzzle = muzzle,
		View = view,
		Slope = ahead.X / ahead.Z,
	}
end

local function at(curve: Types.Curve, depth: number): (Vector3, Vector3)
	local point = curve.Ray.Origin + curve.Ray.Direction * depth
	local sag = curve.Service.Sag(curve.Shot, curve.Service.Reach(curve.Shot, (point - curve.Muzzle).Magnitude))
	local low = curve.View:PointToObjectSpace(point + sag)
	local aim = point + curve.View.RightVector * (curve.Slope * low.Z - low.X)

	return aim, aim + sag
end

local function depthAt(curve: Types.Curve, distance: number): number?
	local offset = curve.Ray.Origin - curve.Muzzle
	local ahead = offset:Dot(curve.Ray.Direction)
	local inside = ahead * ahead - offset:Dot(offset) + distance * distance

	return if inside > 0 then math.sqrt(inside) - ahead else nil
end

local function meets(curve: Types.Curve, from: Vector3, to: Vector3, params: RaycastParams): number?
	local reach = to - from
	local result = curve.Service.Ray(from, reach, params, curve.Shot.Radius)
	local struck = if result then math.min((result.Position - from).Magnitude / reach.Magnitude, 1) else nil
	local surface, entered = curve.Service.Surface(from, to)

	if surface and (not struck or entered < struck) then return entered end

	return struck
end

function Drop.Point(curve: Types.Curve): Vector3
	local params = curve.Service.Params(curve.Shot)
	local depth = math.max((curve.Muzzle - curve.Ray.Origin):Dot(curve.Ray.Direction), 0)
	local last = math.max(depthAt(curve, curve.Shot.MaxRange) or depth, depth + 1)
	local aim, from = at(curve, depth)

	while depth < last do
		local ahead = math.min(depth + Config.Drop.Step, last)
		local goal, to = at(curve, ahead)
		local share = meets(curve, from, to, params)

		if share then return aim:Lerp(goal, share) end

		depth, aim, from = ahead, goal, to
	end

	return aim
end

function Drop.Marks(curve: Types.Curve, distances: { number }, mouse: Vector2): { number }?
	local marks: { number } = {}

	for index, distance in distances do
		local depth = depthAt(curve, distance)
		if not depth then return nil end

		local _, low = at(curve, depth)
		local seen = workspace.CurrentCamera:WorldToViewportPoint(low)
		if seen.Z <= 0 then return nil end

		marks[index] = seen.Y - mouse.Y
	end

	return marks
end

return Drop
