local Spring = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Utility/Spring")

local Config = require("./Config")
local Types = require("./Types")

local Sway = {}

local random = Random.new()

local function spring(profile: Types.Profile): Types.Spring
	local made = Spring.new(Vector3.zero) :: any
	made.Speed = profile.Speed
	made.Damper = profile.Damper

	return made
end

local function capped(value: Vector3, limit: number): Vector3
	return if value.Magnitude > limit then value.Unit * limit else value
end

local function scatter(amount: number): Vector3
	return Vector3.new(random:NextNumber(-1, 1), random:NextNumber(-1, 1), random:NextNumber(-1, 1)) * amount
end

function Sway.Piece(joint: Motor6D, profile: Types.Profile): Types.Piece
	return { Joint = joint, Profile = profile, Move = spring(profile), Turn = spring(profile), Resting = true }
end

function Sway.Step(piece: Types.Piece, side: number, strength: number)
	local profile = piece.Profile
	local rock = profile.Rock

	piece.Move:Impulse(Vector3.new(0, -profile.Bounce * strength, 0))
	piece.Turn:Impulse((Vector3.new(rock.X, rock.Y * side, rock.Z * side) + scatter(profile.Scatter)) * strength)
	piece.Resting = false
end

function Sway.Lag(piece: Types.Piece, change: Vector3)
	local part = piece.Joint.Part0
	local inertia = piece.Profile.Inertia
	if not part or inertia == 0 then return end

	local frame = part.CFrame * piece.Joint.C0

	piece.Move:Impulse(frame:VectorToObjectSpace(-change) * inertia)
	piece.Resting = false
end

function Sway.Pose(piece: Types.Piece)
	if piece.Resting then return end

	local move, turn = piece.Move.Position, piece.Turn.Position
	local moving = math.max(move.Magnitude, piece.Move.Velocity.Magnitude)
	local turning = math.max(turn.Magnitude, piece.Turn.Velocity.Magnitude)

	if moving < Config.StillMove and turning < Config.StillTurn then
		Sway.Rest(piece)
		return
	end

	local shift = capped(move, piece.Profile.MaxMove)
	local angles = capped(turn, piece.Profile.MaxTurn)

	piece.Joint.Transform = CFrame.new(shift) * CFrame.fromEulerAnglesXYZ(angles.X, angles.Y, angles.Z)
end

function Sway.Rest(piece: Types.Piece)
	piece.Move.Position, piece.Move.Velocity = Vector3.zero, Vector3.zero
	piece.Turn.Position, piece.Turn.Velocity = Vector3.zero, Vector3.zero
	piece.Joint.Transform = CFrame.identity
	piece.Resting = true
end

return Sway
