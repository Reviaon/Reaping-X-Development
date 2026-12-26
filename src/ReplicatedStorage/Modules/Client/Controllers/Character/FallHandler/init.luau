--[[@
	**FallHandler**: a limp body hitting the ground, on every client
	- **Seen, not told:** every ragdolled body in `World.Live` is followed here by the rule the server hurts by (`FallLibrary.Follow`), so it is heard on the frame this client sees it stop, whoever is moving it
	- **Sounds** like the ground it lands on, as a landing on the feet does (`FootstepHandler/Sounds.Land`), with a short heavy thud and its clothes over that (`Config.Body`). Fallen, thrown by a wolf, tackled or knocked down: any drop from `Light.Speed` on, quieter the lighter, and one hit to a bounce (`Again`)
	- **From `FallLibrary.Safe` studs** there is dust off the floor too, in the floor's own colour (`Dust`). A body that came down in water is `WaterHandler`'s
	- **The one who fell** feels it in the camera too, and their body folds up where it lands (`RagdollService.Soak`): their own client is what moves it
	- **Through the air,** limp or not, the clothes tear at the wind (`Rush`)
	- **A fall landed on the feet** is `LandComponent`'s
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local FallLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/FallLibrary")
local Ground = require("./FootstepHandler/Surface/Ground")
local Sounds = require("./FootstepHandler/Sounds")

local Config = require("@self/Config")
local Dust = require("@self/Dust")
local Rush = require("@self/Rush")
local Types = require("@self/Types")

local FallHandler = Jloader.CreateHandler({ Name = script.Name })

local limp: { [Instance]: Types.Limp } = {}
local started = false

local function by(range: NumberRange, harm: number): number
	return range.Min + (range.Max - range.Min) * harm
end

--@ How near a drop is to one that counts as a fall, by the speed it ends at
local function light(fallen: number): number
	local range = Config.Light.Speed

	return math.clamp((math.sqrt(2 * workspace.Gravity * fallen) - range.Min) / (range.Max - range.Min), 0, 1)
end

local function jolt(harm: number)
	local camera = Jloader.GetHandler("CameraHandler")
	if not camera then return end

	camera:Shake(Config.Shake, by(Config.Shaken, harm))
	camera:Dip(Config.Dip)
end

local function landed(character: Instance, root: BasePart, fallen: number)
	local GlobalFunctions = Jloader.GlobalFunctions
	if GlobalFunctions.Water.Submerged(root.Position) then return end

	local harm = FallLibrary.Harm(fallen)
	local floor = Ground.Under(root.Position)
	local gain = by(Config.Gain, harm) * by(Config.Light.Gain, light(fallen))

	if floor then
		Sounds.Land(root, floor, fallen, gain)
	end

	for _, path in Config.Body do
		GlobalFunctions.SoundService:TryPlay(path, { Parent = root, Gain = gain })
	end

	if fallen <= FallLibrary.Safe then return end

	if floor and not floor.Wet then
		Dust.Burst(floor, harm)
	end

	if character == Players.LocalPlayer.Character then
		GlobalFunctions.RagdollService.Soak(character)
		jolt(harm)
	end
end

--@ Another player's limp body is anchored and posed here, so it has no speed of its own. The steps it takes are uneven, and a stop must still show at once.
local function posed(body: Types.Limp, height: number, delta: number): number
	local down = (body.Height - height) / delta

	body.Down += (down - body.Down) * math.min(delta / Config.Smooth, 1)

	return math.min(down, body.Down)
end

local function step(delta: number)
	local now = os.clock()

	for character, body in limp do
		local root = body.Root
		local height = root.Position.Y
		local down = if root.Anchored then posed(body, height, delta) else -root.AssemblyLinearVelocity.Y

		body.Height = height

		if character:GetAttribute("InPairScene") then
			body.Fall = FallLibrary.New() --@ Held: whatever moves it is the scene
			continue
		end

		local fallen = FallLibrary.Follow(body.Fall, down, height, now, Config.Light.Speed.Min)

		if fallen > 0 and now >= body.Again then
			body.Again = now + Config.Again
			landed(character, root, fallen)
		end
	end
end

local function track(character: Instance)
	local enabled = Jloader.GlobalFunctions.RagdollService.Settings.EnabledAttribute

	local function follow()
		if character:GetAttribute(enabled) ~= true then
			limp[character] = nil
			return
		end

		local root = character:FindFirstChild("HumanoidRootPart")

		if not limp[character] and root and root:IsA("BasePart") then
			limp[character] = { Root = root, Height = root.Position.Y, Down = 0, Fall = FallLibrary.New(), Again = 0 }
		end
	end

	character:GetAttributeChangedSignal(enabled):Connect(follow)
	follow()
end

function FallHandler:Load()
	if started then return end
	started = true

	local live = workspace:WaitForChild("World"):WaitForChild("Live")

	live.ChildAdded:Connect(track)
	live.ChildRemoved:Connect(function(character)
		limp[character] = nil
	end)

	for _, character in live:GetChildren() do
		track(character)
	end

	Players.PlayerRemoving:Connect(Rush.Forget)

	RunService.Heartbeat:Connect(function(delta: number)
		step(delta)
		Rush.Step(delta)
	end)
end

return FallHandler
