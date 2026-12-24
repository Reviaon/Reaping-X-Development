local SoundService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/SoundService")

local Config = require("./Config")

local Roar = {}

local host: BasePart? = nil
local sounds: { Sound } = {}

local function build(at: Vector3): BasePart
	local part = Instance.new("Part")
	part.Name = "Wildfire"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.Position = at
	part.Parent = workspace.Terrain

	return part
end

function Roar.Step(at: Vector3?, elapsed: number, since: number)
	if not at then
		Roar.End()
		return
	end

	if not host then
		local made = build(at)
		host = made

		local fresh = since < Config.Roar.Fresh

		if fresh then
			SoundService:TryPlay(Config.Roar.Start, { Parent = made })
		end

		for _, path in Config.Roar.Sounds do
			local sound = SoundService:TryPlay(path, { Parent = made, FadeIn = if fresh then Config.Roar.Into else Config.Roar.FadeIn })

			if sound then
				table.insert(sounds, sound)
			end
		end
	end

	local part = host :: BasePart
	part.Position = part.Position:Lerp(at, 1 - math.exp(-elapsed * Config.Roar.Follow))
end

function Roar.End()
	local part = host
	if not part then return end

	SoundService:Stop(sounds, Config.Roar.FadeOut)
	host, sounds = nil, {}

	task.delay(Config.Roar.FadeOut + 0.5, part.Destroy, part)
end

return Roar
