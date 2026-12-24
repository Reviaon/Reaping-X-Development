--[[@
	**Feet**: running, and coming down hard
	- **Measured by the server** from where each player is, so a client can't run in silence
	- **Walking, crouching and an ordinary jump are silent;** so is swimming. Falling into water is a splash
]]
local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")

local Config = require("../Config")
local Maker = require("../Maker")

type Step = { Position: Vector3, At: number, Falling: number }

local LEVEL = Vector3.new(1, 0, 1)
local LIMP = "IsRagdolled"

local steps: { [Player]: Step } = {}

local function share(value: number, range: { From: number, Full: number }): number
	return math.clamp((value - range.From) / (range.Full - range.From), 0, 1)
end

local function listen(noises, player: Player, now: number)
	local character = player.Character
	local root = Maker.Root(character)

	if not root then
		steps[player] = nil
		return
	end

	local position = root.Position
	local last = steps[player]

	steps[player] = { Position = position, At = now, Falling = 0 }

	if not last or now <= last.At then return end

	local moved = (position - last.Position) / (now - last.At)
	local along, down = (moved * LEVEL).Magnitude, -moved.Y
	local run, fall = Config.Feet.Run, Config.Feet.Fall

	if down > fall.Most or along > run.Most then return end

	local water = Jloader.GlobalFunctions.Water

	if last.Falling >= fall.From and down < last.Falling * fall.Caught then
		local kind = if water.Submerged(position - Config.Feet.Soles) then "Splash" else "Fall"

		noises:Make(kind, character, position, math.max(share(last.Falling, fall), 0.2))
		return
	end

	steps[player].Falling = if down >= last.Falling * fall.Caught then math.max(down, last.Falling) else 0

	if along <= run.From or down >= fall.From or character:GetAttribute(LIMP) then return end
	if water.Submerged(position) then return end

	noises:Make("Running", character, position, math.max(share(along, run), 0.2))
end

return function(noises)
	Players.PlayerRemoving:Connect(function(player)
		steps[player] = nil
	end)

	task.spawn(function()
		while true do
			local now = os.clock()

			for _, player in Players:GetPlayers() do
				listen(noises, player, now)
			end

			task.wait(Config.Feet.Poll)
		end
	end)
end
