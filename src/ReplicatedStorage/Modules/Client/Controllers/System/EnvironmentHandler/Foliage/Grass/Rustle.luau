local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local Config = require("../../Config")
local Types = require("../../Types")
local Field = require("./Field")

local Rustle = {}

local states: { [Model]: { Travel: number, Next: number } } = setmetatable({}, { __mode = "k" }) :: any

function Rustle.Step(walkers: { Types.Walker }, delta: number, camera: Vector3)
	local settings = Config.Grass.Rustle
	local now = os.clock()

	for _, walker in walkers do
		local state = states[walker.Character]

		if not state then
			state = { Travel = settings.Stride, Next = 0 }
			states[walker.Character] = state
		end

		if not walker.Grounded or walker.Speed < settings.MinSpeed or (walker.Feet - camera).Magnitude > settings.Reach then
			state.Travel = settings.Stride
			continue
		end

		local over, brushed = Field.Touch(walker.Feet)

		if not over and not brushed then
			state.Travel = settings.Stride
			continue
		end

		state.Travel += walker.Speed * delta

		if state.Travel < settings.Stride or now < state.Next then continue end

		state.Travel = 0
		state.Next = now + settings.Gap

		local pace = math.clamp(walker.Speed / settings.FullSpeed, settings.Least, 1)
		local gain = pace * (if over then 1 else settings.Brush)

		Jloader.GlobalFunctions.SoundService:TryPlay(settings.Sound, { Parent = walker.Root, Gain = gain })
	end
end

return Rustle
