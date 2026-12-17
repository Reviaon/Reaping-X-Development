--[[@
	**GlassHandler**: throws the shards when a pane of glass breaks (`GlassService` breaks it on the server)
	- **Cut** (`Pattern`, Jae: rectangles laid in the glass, large and small): the broken region is split again and again, finer near the hit, some pieces cut corner to corner into two wedges for jagged edges. The seed comes from the server, so every client cuts the same pattern
	- **Thrown** (`Shards`): each piece starts exactly where it was in the pane, then carries on with some of the hit's velocity (more the nearer the hit), is pushed out of the frame and scattered, tumbles, and falls; they lie on the ground, passing through bodies, then fade out
	- **Sound:** one `GlassBreakSfx` per pane, from the piece nearest the hit so it falls with the glass, its pitch picked from the seed (Jae)
	- **Cost:** only clients whose camera is within `View` throw them; at most `Live` pieces at once, oldest first
]]
local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local GlassHandler = Jloader.CreateHandler({ Name = script.Name })

local Glass = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Glass")

local Config = require("@self/Config")
local Pattern = require("@self/Pattern")
local Shards = require("@self/Shards")

local started = false

local function shattered(region: CFrame, size: Vector3, hit: Vector3, velocity: Vector3, seed: number, look: Glass.Look)
	if typeof(region) ~= "CFrame" or typeof(size) ~= "Vector3" or typeof(hit) ~= "Vector3" or type(look) ~= "table" then return end

	local camera = workspace.CurrentCamera
	if camera and (camera.CFrame.Position - region.Position).Magnitude > Config.View then return end

	local random = Random.new(if type(seed) == "number" then seed else 0)
	local local_ = region:PointToObjectSpace(hit)
	local pieces = Pattern.Cut(Vector2.new(size.X, size.Y), Vector2.new(local_.X, local_.Y), random)

	local piece = Shards.Throw(pieces, region, size.Z, hit, if typeof(velocity) == "Vector3" then velocity else Vector3.zero, look, random)
	local sound = Config.Sound

	if piece then
		Jloader.GlobalFunctions.SoundService:TryPlay(sound.Path, {
			Parent = piece,
			PlaybackSpeed = random:NextNumber(sound.Pitch.Min, sound.Pitch.Max),
		})
	end
end

function GlassHandler:Load()
	if started then return end
	started = true

	task.spawn(function()
		local service = Jloader.GetService("GlassService")

		if service and service.Shattered then
			service.Shattered:Connect(shattered)
		end
	end)

	RunService.Heartbeat:Connect(function()
		Shards.Step(os.clock())
	end)
end

return GlassHandler
