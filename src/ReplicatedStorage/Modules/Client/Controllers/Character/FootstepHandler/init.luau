--[[@
	**FootstepHandler**: footprint puffs under every planted foot, and pebbles kicked up when sprinting
	- **Who:** every player body with R6 legs (`Config.Legs`) within `Config.Range` of the camera; drawn on each client, nothing is networked
	- **When** (`Stride`): a foot plants the moment it touches down, when the lowest edge of a leg that lifted `Lift` off the floor comes back to `Contact`
	  - Low swings (`Swing`, the crouched bow walks): only while crouched (`Swing.When`), a foot near the floor and `Gap` above the other plants once it falls `Drop` from its peak
	  - Works for any clip at any speed, walking backwards or strafing too; one swing is one step
	  - Measured against the body too, not just the floor: the leg must really lift (`Rise`) before it can step again and be back down (`Land`) to touch down, and no foot steps twice within `Rest`. A floor changing under a foot (slats, ledges, props) used to fake swings and spam steps (Jae)
	  - The old trigger (the end of the leg's forward swing) fired ~0.11 s after touchdown, and the step sounded off-beat
	  - Only while moving faster than `MinSpeed` on the ground
	- **Ground** (`Ground`): the floor under the foot picks the kind (grass, sand, or ground for anything else) and gives its colour
	  - The colour is what the floor looks like: its part colour times its texture's measured colour (`Textures`), since most floors here take their colour from a MaterialVariant or SurfaceAppearance
	  - Pebbles copy the floor's material and texture, so they take the bare part colour (`Paint`) instead
	- **Prints** (`Prints`): the kind's part under `MovementVFX.Footstep` is recoloured to the floor's colour and emitted through ForgeVFX
	  - Authored in grey: each emitter keeps its shade relative to the brightest in its part
	  - Pooled copies are used in turn, so recolouring one never repaints prints still fading
	- **Footprints** (`Marks`): on soft ground (`Config.Marks.Materials`: sand and its gravel, pebble, dirt, mud, snow, salt) each plant leaves a faint, rounded print the size of the leg's sole, facing the way the foot points
	  - Always dark black (`Config.Marks.Color`), held a few seconds then faded; pooled, the oldest reused once `Pool` are out
	- **`Planted`** fires with the character, the leg and its speed on every plant, so anything else can move in time with the feet (`GearHandler`)
	- **Sounds** (`Sounds`): each plant plays a random take of the floor's surface (`Surface/Surfaces`) from `Storage.Sounds.Movement.FootstepsSfx` (Studio Sound instances) from the leg, louder the faster the body moves
	- **Landings** (`Landing`): a body coming back down plays its surface's landing from `LandSfx`, or one footstep of that surface where there is none, louder the further it dropped
	  - A body has weight: the surface plays deeper, with a soft thud and its clothes over it (`Landing.Layers`), all of it lighter for a hop
	  - Rolled out of (`Landing.Roll`): the landing, then clothes, a shoulder and the back over the ground, timed to the clip. A dodge plays the same clip with no landing before it, so it stays silent
	- **Up a wall** (`Walls`): the climb's run is told by its clip, and each foot sounds the wall it lands on; the first is the whole body landing on it
	- **Pebbles** (`Pebbles`): at sprint speed each plant flicks a few tiny blocks of the floor's material and colour back behind the runner
	- **Under water** (`Config.Wet`) a foot raises no puff, leaves no print and kicks no pebbles; `WaterHandler/Wade` draws its crest instead
	- **A new ground** is a new part under `Footstep` and lines in `Config.Kinds` / `Config.Materials`
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))
local FootstepHandler = Jloader.CreateHandler({ Name = script.Name })

FootstepHandler.Planted = Jloader.GlobalFunctions.Signal.new()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Clips = require("@self/Clips")
local Config = require("@self/Config")
local Ground = require("@self/Surface/Ground")
local Landing = require("@self/Landing")
local Marks = require("@self/Visuals/Marks")
local Pebbles = require("@self/Visuals/Pebbles")
local Prints = require("@self/Visuals/Prints")
local Sounds = require("@self/Sounds")
local Stride = require("@self/Stride")
local Types = require("@self/Types")
local Walls = require("@self/Walls")

local FLAT = Vector3.new(1, 0, 1)
local RESCAN = 0.5

local watched: { [Model]: Types.Watch } = {}
local rescanAt = 0
local started = false

local function find(root: Instance, path: { string }): Instance?
	local found: Instance? = root

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function watchOf(character: Model): Types.Watch?
	local existing = watched[character]
	if existing then return existing end

	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid then return nil end

	local feet: { Types.Foot } = {}

	for _, name in Config.Legs do
		local leg = character:FindFirstChild(name)
		if not leg or not leg:IsA("BasePart") then return nil end

		table.insert(feet, Stride.Foot(leg))
	end

	local watch: Types.Watch = {
		Character = character,
		Root = root,
		Humanoid = humanoid,
		Feet = feet,
		Own = Players.LocalPlayer.Character == character,
		Height = root.Position.Y,
	}
	watched[character] = watch

	return watch
end

local function rescan()
	local camera = workspace.CurrentCamera
	local origin = if camera then camera.CFrame.Position else Vector3.zero
	local ignore: { Instance } = {}
	local keep: { [Model]: boolean } = {}

	for _, path in { Config.Visuals, { "World", "Live" } } do
		local folder = find(workspace, path)

		if folder then
			table.insert(ignore, folder)
		end
	end

	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")

		if not character or not root or not root:IsA("BasePart") then continue end

		table.insert(ignore, character)

		if (root.Position - origin).Magnitude <= Config.Range and watchOf(character) then
			keep[character] = true
			Sounds.MuteDefaults(root)
		end
	end

	for character in watched do
		if not keep[character] then
			watched[character] = nil
		end
	end

	Ground.Ignore(ignore)
end

local function reset(watch: Types.Watch)
	for _, foot in watch.Feet do
		Stride.Reset(foot)
	end
end

local function grounded(watch: Types.Watch, heights: { [number]: number }): boolean
	if watch.Own then
		return watch.Humanoid.FloorMaterial ~= Enum.Material.Air
	end

	local lowest = math.huge

	for _, height in heights do
		lowest = math.min(lowest, height)
	end

	return lowest <= Config.Airborne
end

local function still(watch: Types.Watch): boolean
	local now = os.clock()

	if Stride.Still(watch.Character) then
		watch.Stilled = now
		return true
	end

	return watch.Stilled ~= nil and now - watch.Stilled < Config.StillGrace
end

local function land(watch: Types.Watch)
	local now = os.clock()
	local foot, drop = Landing.Of(watch, now)
	if not foot then return end

	local ground = Ground.Under(Stride.Tip(foot.Leg)) or Ground.Under(watch.Root.Position)
	if not ground then return end

	for _, other in watch.Feet do
		other.PlantedAt = now
	end

	Sounds.Feet(foot.Leg, ground, drop)
	watch.RollBy = now + Config.Landing.Roll.Within
end

local function roll(watch: Types.Watch)
	if not watch.RollBy then return end

	if os.clock() > watch.RollBy then
		watch.RollBy = nil
		return
	end

	local settings = Config.Landing.Roll
	local track = Clips.Playing(watch.Humanoid, { [settings.Clip] = true })
	if not track or track.TimePosition > settings.Early then return end

	watch.RollBy = nil
	Sounds.Roll(watch.Root, track.TimePosition, track.Speed)
end

local function step(watch: Types.Watch)
	local root = watch.Root
	local velocity = root.AssemblyLinearVelocity * FLAT
	local speed = velocity.Magnitude

	if not root.Parent or watch.Humanoid.Health <= 0 or speed < Config.MinSpeed
		or watch.Humanoid:GetState() == Enum.HumanoidStateType.PlatformStanding or watch.Character:GetAttribute(Config.SwimStatus)
		or still(watch)
	then
		reset(watch)
		return
	end

	local heading = velocity.Unit
	local tips: { Vector3 } = {}
	local heights: { [number]: number } = {}

	for index, foot in watch.Feet do
		local tip = Stride.Tip(foot.Leg)
		local floor = Ground.Height(tip)

		tips[index] = tip

		if floor then
			heights[index] = Stride.Bottom(foot.Leg) - floor
		end
	end

	if not grounded(watch, heights) then
		reset(watch)
		return
	end

	local low = Stride.Low(watch.Character)

	for index, foot in watch.Feet do
		local tip = tips[index]
		local height = heights[index]

		if not height then
			Stride.Reset(foot)
			continue
		end

		local other = math.huge

		for otherIndex, otherHeight in heights do
			if otherIndex ~= index then
				other = math.min(other, otherHeight)
			end
		end

		local body = Stride.Bottom(foot.Leg) - root.Position.Y

		if not Stride.Planted(foot, height, if other == math.huge then height else other, body, os.clock(), low) then continue end

		local ground = Ground.Under(tip)
		if not ground then continue end

		Sounds.Step(foot.Leg, ground, speed)

		if not ground.Wet then
			Prints.Step(ground, heading)
			Marks.Leave(foot.Leg, ground, heading)

			if speed >= Config.Pebbles.Speed then
				Pebbles.Kick(ground, heading)
			end
		end

		FootstepHandler.Planted:Fire(watch.Character, foot.Leg, speed)
	end
end

function FootstepHandler:Load()
	if started then return end
	started = true

	RunService.Heartbeat:Connect(function(dt: number)
		local now = os.clock()

		if now >= rescanAt then
			rescanAt = now + RESCAN
			rescan()
		end

		for _, watch in watched do
			land(watch)
			roll(watch)
			step(watch)
			Walls.Step(watch)
		end

		Pebbles.Step(dt)
	end)
end

return FootstepHandler
