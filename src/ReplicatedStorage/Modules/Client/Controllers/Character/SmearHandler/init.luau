--[[@
	SmearHandler (client): drawn-style smear frames. A fast limb's edge tears, then for one held moment slashes along its path replace it.
	- **Moves** (`Config.Moves`): the clips that smear, in groups with an `On` switch. Nothing is timed by hand; a limb's own speed decides
	- **Swing**: how fast each limb is going, how far it has swept, and when it has earned a drawing
	- **Teeth**: the torn trailing edge of a fast limb, stiff and short
	- **Slash**: the drawing itself, ragged slashes along the path the limb took, made once and held
	- **Hide**: takes the limb away while its drawing is held
	- **Poses**: each limb's last few poses, so a drawing follows the real arc
	- **Sheet**: the live mesh a character's strips are written to, from a small pool
	- **Rig**: the joints and the clothing on each limb
	- **Tint**: the colour of the very spot a strip is torn from, out of `Colours`
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local SmearHandler = Jloader.CreateHandler({ Name = script.Name })

local Config = require("@self/Config")
local Hide = require("@self/Hide")
local Poses = require("@self/Poses")
local Rig = require("@self/Rig")
local Sheet = require("@self/Sheet")
local Slash = require("@self/Slash")
local Swing = require("@self/Swing")
local Teeth = require("@self/Teeth")
local Types = require("@self/Types")

local moves: { [string]: Types.Move } = {}
local runners: { [Model]: Types.Runner } = {}
local sheets: { Types.Sheet } = {}
local watched: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function find(root: Instance, path: { string }): Instance?
	local found: Instance? = root

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function idOf(animationId: string): string?
	return string.match(animationId, "(%d+)%D*$")
end

local function index()
	local library = find(ReplicatedStorage, Config.Animations)
	if not library then return end

	for _, group in Config.Moves do
		if not group.On then continue end

		for name, move in group.Clips do
			local animation = library:FindFirstChild(name, true)
			local id = animation and animation:IsA("Animation") and idOf(animation.AnimationId)

			if id then
				moves[id] = move
			end
		end
	end
end

local function clear(sheet: Types.Sheet?, limb: Types.Limb, number: number)
	Hide.Off(limb)
	limb.Until, limb.Teeth = nil, nil

	if sheet and limb.Shown then
		Sheet.Fold(sheet.Patches[number], 1)
	end

	limb.Shown = false
end

local function release(runner: Types.Runner)
	local sheet = runner.Sheet

	if runner.Rig then
		for number, limb in runner.Rig.Limbs do
			clear(sheet, limb, number)
			limb.Swing = nil
		end
	end

	if not sheet then return end

	Sheet.Write(sheet)
	sheet.Part.Transparency = 1
	sheet.Owner = nil
	runner.Sheet = nil
end

local function take(runner: Types.Runner, rig: Types.Rig): Types.Sheet?
	if runner.Sheet then return runner.Sheet end

	for _, sheet in sheets do
		if sheet.Owner then continue end

		sheet.Owner = runner.Character
		sheet.Part.Transparency = 0
		runner.Sheet = sheet
		Rig.Dress(runner.Character, rig)

		return sheet
	end

	return nil
end

local function strongest(runner: Types.Runner): (Types.Playing?, boolean)
	local best: Types.Playing? = nil

	for at = #runner.Tracks, 1, -1 do
		local playing = runner.Tracks[at]

		if not playing.Track.IsPlaying then
			table.remove(runner.Tracks, at)
		elseif playing.Track.WeightCurrent >= Config.MinWeight and (not best or playing.Track.Priority.Value % 1000 > best.Track.Priority.Value % 1000) then
			best = playing
		end
	end

	if not best or not best.Move.Under then return best, false end

	for _, track in runner.Animator:GetPlayingAnimationTracks() do
		if track.Priority.Value % 1000 > best.Track.Priority.Value % 1000 and track.WeightCurrent >= Config.MinWeight then return best, true end
	end

	return best, false
end

local function leaps(playing: Types.Playing): boolean
	local times = playing.Move.Leap
	local at = times and times[playing.Leaps + 1]
	if not at or playing.Track.TimePosition < at then return false end

	playing.Leaps += 1
	return true
end

local function drawn(runner: Types.Runner, rig: Types.Rig, playing: Types.Playing, able: { boolean }, clock: number)
	local move = playing.Move
	local leapt = leaps(playing)
	local due = leapt

	for number, limb in rig.Limbs do
		due = due or able[number] and Swing.Due(limb, move)
	end

	if not due then return end

	for number, limb in rig.Limbs do
		local swing = limb.Swing
		if leapt then
			swing = { From = clock, Peak = 0, Swept = 0, Way = Vector3.zAxis, Drawn = nil }
			limb.Swing = swing
		end

		if not swing or not able[number] or not (leapt or Swing.Due(limb, move) or Swing.Joins(limb, move)) or not Hide.Clear(limb) then continue end

		local sheet = take(runner, rig)
		if not sheet then return end

		if not Slash.Draw(sheet, runner.Poses, rig, number, move.Most or Config.Slash.Most, leapt) then continue end

		swing.Drawn = clock
		limb.Until, limb.Teeth, limb.Shown = clock + Config.Slash.Hold, nil, true
	end
end

local function edge(runner: Types.Runner, rig: Types.Rig, move: Types.Move, number: number, clock: number)
	local limb = rig.Limbs[number]
	local sheet = if limb.Swing then take(runner, rig) else runner.Sheet

	if not limb.Swing or not sheet then
		if limb.Shown then
			clear(sheet, limb, number)
		end

		return
	end

	if Teeth.Stale(limb, move, clock) then
		Teeth.Roll(limb, move, clock)
	end

	Teeth.Draw(sheet, runner.Poses, rig, number)
	limb.Shown = true
end

local function draw(runner: Types.Runner, clock: number)
	local rig = runner.Rig

	if not rig or not Rig.Whole(rig) then
		release(runner)
		rig = Rig.Read(runner.Character)
		runner.Rig = rig
		table.clear(runner.Poses)
		if not rig then return end
	end

	local playing, under = strongest(runner)
	local delta = clock - runner.Clock

	runner.Clock = clock
	Poses.Record(runner.Poses, rig, clock)

	local camera = workspace.CurrentCamera
	local near = camera and (camera.CFrame.Position - rig.Root.Position).Magnitude <= Config.Range

	if not playing or not near then
		release(runner)
		return
	end

	local move = playing.Move
	local allowed = if under then move.Under else move.Limbs
	local able = {}

	for number, limb in rig.Limbs do
		Swing.Step(runner.Poses, rig, number, move, delta)

		if limb.Until and clock >= limb.Until then
			clear(runner.Sheet, limb, number)
		end

		able[number] = not limb.Until and (not allowed or table.find(allowed, limb.Name) ~= nil) and Rig.Seen(limb)
	end

	drawn(runner, rig, playing, able, clock)

	local any = false

	for number, limb in rig.Limbs do
		if limb.Until then
			Hide.On(limb)
		elseif able[number] then
			edge(runner, rig, move, number, clock)
		elseif limb.Shown then
			clear(runner.Sheet, limb, number)
		end

		any = any or limb.Shown
	end

	local sheet = runner.Sheet
	if not sheet then return end

	if not any then
		release(runner)
		return
	end

	Sheet.Write(sheet)
	sheet.Part.CFrame = rig.Root.CFrame
end

local function step()
	local clock = os.clock()

	for character, runner in runners do
		if character.Parent and #runner.Tracks > 0 then
			draw(runner, clock)
		else
			release(runner)
			runners[character] = nil
		end
	end
end

local function onTrack(character: Model, animator: Animator, track: AnimationTrack)
	local animation = track.Animation
	local id = animation and idOf(animation.AnimationId)
	local move = id and moves[id]
	if not move then return end

	local runner = runners[character]

	if not runner then
		runner = {
			Character = character,
			Animator = animator,
			Rig = nil,
			Tracks = {},
			Poses = {},
			Sheet = nil,
			Clock = os.clock(),
		}
		runners[character] = runner
	end

	table.insert(runner.Tracks, { Track = track, Move = move, Leaps = 0 })
end

local function watch(character: Instance)
	if watched[character] or not character:IsA("Model") then return end
	watched[character] = true

	local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 5)
	local animator = humanoid and (humanoid:FindFirstChildOfClass("Animator") or humanoid:WaitForChild("Animator", 5))

	if not animator then
		watched[character] = nil
		return
	end

	animator.AnimationPlayed:Connect(function(track)
		onTrack(character, animator, track)
	end)
end

local function stock()
	local parent = find(workspace, Config.Parent) or workspace

	for _ = 1, Config.Pool do
		local ok, made = pcall(Sheet.new, parent)

		if not ok then
			warn(`[SmearHandler] No smears past {#sheets} characters: {made}`)
			return
		end

		made.Part.Transparency = 1
		table.insert(sheets, made)
		task.wait()
	end
end

function SmearHandler:Count(): (number, number)
	local held = 0

	for _, sheet in sheets do
		if sheet.Owner then
			held += 1
		end
	end

	return held, #sheets
end

function SmearHandler:Load()
	index()
	if not next(moves) then return end

	task.spawn(function()
		local live: Instance = workspace

		for _, segment in Config.Live do
			live = live:WaitForChild(segment)
		end

		stock()

		for _, character in live:GetChildren() do
			task.spawn(watch, character)
		end

		live.ChildAdded:Connect(function(character)
			task.spawn(watch, character)
		end)

		RunService:BindToRenderStep(Config.Step, Config.Priority, step)
	end)
end

return SmearHandler
