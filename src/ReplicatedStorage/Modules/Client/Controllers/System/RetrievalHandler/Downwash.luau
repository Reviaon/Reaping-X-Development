local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ground = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/FootstepHandler/Surface/Ground")
local Ripples = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Ripples")
local Water = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Water")

local Config = require("./Config")
local Types = require("./Types")

local Downwash = {}

local states: { [number]: { [number]: Types.Downwash } } = {}
local params: RaycastParams? = nil

local function find(root: Instance, path: { string }): Instance?
	local found: Instance? = root

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function pick(range: NumberRange): number
	return range.Min + math.random() * (range.Max - range.Min)
end

local function rays(): RaycastParams
	if params then return params end

	local list = {}

	for _, path in Config.Downwash.Ignore do
		local found = find(workspace, path)

		if found then
			table.insert(list, found)
		end
	end

	local made = RaycastParams.new()
	made.FilterType = Enum.RaycastFilterType.Exclude
	made.FilterDescendantsInstances = list
	made.RespectCanCollide = true
	made.IgnoreWater = true
	params = made

	return made
end

local function build(): Types.Downwash?
	local source = find(ReplicatedStorage, Config.Downwash.Asset)
	local folder = find(workspace, Config.Folder)

	if not source or not source:IsA("Model") or not folder then return nil end

	local model = source:Clone()
	local emitters, rates, colors = {}, {}, {}

	for _, descendant in model:GetDescendants() do
		if descendant:IsA("ParticleEmitter") then
			descendant.Enabled = false
			table.insert(emitters, descendant)
			table.insert(rates, descendant.Rate)
			table.insert(colors, descendant.Color)
		elseif descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
		end
	end

	model.Parent = folder

	return {
		Model = model,
		Emitters = emitters,
		Rates = rates,
		Colors = colors,
		Turn = source:GetPivot().Rotation,
		Point = nil,
		Water = false,
		Tint = nil,
		CheckedAt = -math.huge,
		LookedFrom = nil,
		RippledAt = -math.huge,
		On = false,
	}
end

local function tinted(sequence: ColorSequence, surface: Color3): ColorSequence
	local share = Config.Downwash.Tint
	local tint = Color3.new(1, 1, 1):Lerp(surface, share)
	local keypoints = {}

	for _, keypoint in sequence.Keypoints do
		local value = keypoint.Value
		table.insert(keypoints, ColorSequenceKeypoint.new(keypoint.Time, Color3.new(value.R * tint.R, value.G * tint.G, value.B * tint.B)))
	end

	return ColorSequence.new(keypoints)
end

local function recolor(state: Types.Downwash, surface: Color3)
	local last = state.Tint
	if last and math.abs(last.R - surface.R) + math.abs(last.G - surface.G) + math.abs(last.B - surface.B) < 0.02 then return end

	state.Tint = surface

	for index, emitter in state.Emitters do
		emitter.Color = tinted(state.Colors[index], surface)
	end
end

local function waterAbove(x: number, z: number, floor: number, ceiling: number): (number?, BasePart?)
	for _, part in Water.Parts() do
		local top = Water.Top(part)
		if not top then continue end

		local normal, centre = top.Normal, top.Centre
		local level = centre.Y - (normal.X * (x - centre.X) + normal.Z * (z - centre.Z)) / normal.Y

		if level > floor and level < ceiling then
			local surface, found = Water.At(Vector3.new(x, level - 0.25, z), 0)

			if surface and found then return surface, found end
		end
	end

	return nil, nil
end

local function look(state: Types.Downwash, rotor: Vector3)
	local settings = Config.Downwash
	local hit = workspace:Raycast(rotor, Vector3.yAxis * -settings.Depth, rays())

	if not hit then
		state.Point = nil
		return
	end

	local surface, part = waterAbove(hit.Position.X, hit.Position.Z, hit.Position.Y, rotor.Y)

	if surface and part then
		state.Point = Vector3.new(hit.Position.X, surface, hit.Position.Z)
		state.Water = true
		recolor(state, part.Color)
		return
	end

	local ground = Ground.Under(hit.Position)

	state.Point = hit.Position
	state.Water = false

	if ground then
		recolor(state, ground.Color)
	end
end

local function switch(state: Types.Downwash, on: boolean, amount: number)
	for index, emitter in state.Emitters do
		emitter.Rate = state.Rates[index] * amount

		if emitter.Enabled ~= on then
			emitter.Enabled = on
		end
	end

	state.On = on
end

local function ripple(state: Types.Downwash, amount: number, now: number)
	local water = Config.Downwash.Water
	if now - state.RippledAt < water.Every then return end

	state.RippledAt = now

	local centre = state.Point :: Vector3

	Ripples.Emit(water.Ring, centre, nil, { Scale = pick(water.RingScale) * amount })

	for _ = 1, water.Crests do
		local angle = math.random() * math.pi * 2
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local at = centre + out * water.Reach * pick(water.Spread)

		Ripples.Emit(water.Crest, at, out, {
			Scale = pick(water.CrestScale) * amount,
			Drift = out * water.Drift * amount,
		})
	end
end

local function step(state: Types.Downwash, rotor: Vector3, amount: number, now: number)
	local settings = Config.Downwash

	local from = state.LookedFrom

	if not from or now - state.CheckedAt >= settings.Check or (rotor - from).Magnitude >= settings.Move then
		state.CheckedAt = now
		state.LookedFrom = rotor
		look(state, rotor)
	end

	local point = state.Point

	if not point then
		if state.On then
			switch(state, false, 0)
		end

		return
	end

	point = Vector3.new(rotor.X, point.Y, rotor.Z)
	state.Point = point
	state.Model:PivotTo(CFrame.new(point + Vector3.yAxis * settings.Lift) * state.Turn)
	switch(state, true, amount)

	if state.Water then
		ripple(state, amount, now)
	end
end

function Downwash.Step(id: number, rotors: { Types.Joint }, amount: number, now: number)
	local found = states[id]

	if amount < Config.Downwash.Least then
		for _, state in found or {} do
			if state.On then
				switch(state, false, 0)
			end
		end

		return
	end

	found = found or {}
	states[id] = found

	for index, rotor in rotors do
		local part = rotor.Motor.Part1
		local state = found[index] or build()
		if not part or not state then continue end

		found[index] = state
		step(state, part.Position, amount, now)
	end
end

function Downwash.Clear(id: number)
	local found = states[id]
	if not found then return end

	states[id] = nil

	for _, state in found do
		state.Model:Destroy()
	end
end

return Downwash
