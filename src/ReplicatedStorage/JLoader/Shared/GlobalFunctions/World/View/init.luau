local Config = require("@self/Config")
local Types = require("@self/Types")

local View = {}

function View.Frame(): Types.Frame?
	local camera = workspace.CurrentCamera
	if not Config.Enabled or not camera then return nil end

	local cframe = camera.CFrame
	local look = cframe.LookVector
	local flat = math.sqrt(look.X * look.X + look.Z * look.Z)
	if flat < Config.DownLook then return nil end

	local cos = math.cos(math.rad(Config.HalfAngle))

	return {
		X = cframe.X,
		Z = cframe.Z,
		LookX = look.X / flat,
		LookZ = look.Z / flat,
		Cos = cos,
		CosSq = cos * cos,
	}
end

function View.Sees(frame: Types.Frame?, x: number, z: number): boolean
	if not frame then return true end

	local offsetX, offsetZ = x - frame.X, z - frame.Z
	local along = offsetX * frame.LookX + offsetZ * frame.LookZ

	if frame.Cos >= 0 then
		return along > 0 and along * along >= frame.CosSq * (offsetX * offsetX + offsetZ * offsetZ)
	end

	return along > 0 or along * along <= frame.CosSq * (offsetX * offsetX + offsetZ * offsetZ)
end

return View
