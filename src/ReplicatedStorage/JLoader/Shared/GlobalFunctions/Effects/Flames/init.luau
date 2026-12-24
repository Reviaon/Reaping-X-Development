--[[@
	**Flames**: fire that isn't part of a map or model: a burning limb, a lit arrow. Clients only
	- **Looks** are plain settings in `Libraries/FireLibrary` (`Limb`, `Glow`, `Arrow`), found by name; a new one is a new module there
	- **Pooled:** each flame is built once and handed round. `Take` seats it, `Drop` stops it, and it goes back once its last particle has gone
	- **`Follow`** keeps a boxed flame on a limb or a bone, the box cut to its size, drawn clear of however much of the body it is `buried` in
	- **`Over`** does the same for a flame inside something that doesn't move, like a bush
	- **`Strength`** is how high it burns, 0 to 1: it grows as something catches and sinks before it goes out, so the flame itself says how long is left
	- **`Spread`** makes one bigger or smaller while it burns; **`Shade`** turns it from its day colours to its look's `Night` ones, 0 to 1, and can `glow` through the night haze
	- **`Drop`** can leave it smouldering: the look's `After` layer smokes on for a moment
	- **`Cut`** takes it away at once, particles and all: what it was on has just gone
	- **`Leave`** sets one down where it is in the world to burn out by itself; **`Last`** gives it that long where it is
	- **One loop** moves, flickers and brings back every flame; with nothing burning, it stops
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Build = require("@self/Build")
local Types = require("@self/Types")

export type Flame = Types.Flame

local STEPS = 10

local Flames = {}

local free: { [string]: { Flame } } = {}
local active: { [Flame]: boolean } = {}
local connection: RBXScriptConnection? = nil

local function entryOf(name: string): Types.Entry?
	local module = ReplicatedStorage.Libraries.FireLibrary:FindFirstChild(name)
	return if module and module:IsA("ModuleScript") then require(module) :: any else nil
end

local function switch(flame: Flame, on: boolean, smouldering: boolean?)
	local after = flame.Entry.After
	flame.Lit = on

	for layer, emitter in flame.Emitters do
		emitter.Enabled = on or (smouldering == true and after ~= nil and after.Layer == layer)
	end

	if not on then
		for _, streak in flame.Streaks do
			streak.Enabled = false
		end
	end
end

local function shelve(flame: Flame)
	active[flame] = nil
	flame.Dies = nil
	flame.Cools = nil
	flame.Gone = nil
	flame.On = nil
	switch(flame, false)

	local shelved = pcall(function()
		(flame.Root :: any).Parent = nil

		for _, edge in flame.Edges do
			edge.Parent = nil
		end
	end)

	if shelved then
		free[flame.Name] = free[flame.Name] or {}
		table.insert(free[flame.Name], flame)
	end
end

local function follow(flame: Flame)
	local on, root = flame.On, flame.Root
	if not on or not root:IsA("BasePart") then return end

	if not on:IsDescendantOf(workspace) then
		flame.On = nil
		Flames.Drop(flame)
		return
	end

	root.CFrame = (if on:IsA("Bone") then on.TransformedWorldCFrame else (on :: BasePart).CFrame) * flame.Offset
end

local function stand(flame: Flame)
	local root, over = flame.Root, flame.Entry.Stand
	if not over or not root:IsA("Attachment") or not root.Parent:IsA("BasePart") then return end

	root.CFrame = CFrame.new(flame.Offset.Position + root.Parent.CFrame:VectorToObjectSpace(Vector3.yAxis * over * flame.Strength)) * flame.Offset.Rotation
end

local function flicker(flame: Flame, now: number, delta: number)
	local settings = flame.Entry.Light
	if not settings or not flame.Light then return end

	local waver = 1 - settings.Flicker * math.clamp(0.5 + math.noise(now * 9, flame.Seed), 0, 1)
	local target = if flame.Lit then settings.Brightness * waver * (0.35 + 0.65 * flame.Strength) else 0

	flame.Light.Brightness += (target - flame.Light.Brightness) * math.min(delta * 14, 1)
end

local function step(delta: number)
	local now = os.clock()

	for flame in active do
		if not flame.Root:IsDescendantOf(workspace) then
			shelve(flame)
			continue
		end

		if flame.Dies then
			local left = flame.Dies - now

			if left <= 0 then
				Flames.Drop(flame, true)
			else
				Flames.Strength(flame, left / flame.Entry.Sink)
			end
		end

		if flame.Cools and now >= flame.Cools then
			flame.Cools = nil
			switch(flame, false)
		end

		if flame.Gone and now >= flame.Gone then
			shelve(flame)
			continue
		end

		follow(flame)
		stand(flame)
		flicker(flame, now, delta)
	end

	if next(active) == nil and connection then
		connection:Disconnect()
		connection = nil
	end
end

local function seat(flame: Flame, parent: Instance, frame: CFrame): boolean
	return pcall(function()
		local root = flame.Root :: any
		root.CFrame = frame
		root.Parent = parent

		local streaks = flame.Entry.Streaks

		for index, edge in flame.Edges do
			edge.CFrame = frame * CFrame.new(0, (streaks :: any).Width * (index - 1.5), 0)
			edge.Parent = parent
		end
	end)
end

function Flames.Take(name: string, parent: Instance, frame: CFrame, scale: number?, amount: number?): Flame?
	local entry = entryOf(name)

	if not entry then
		warn(`[Flames] Libraries.FireLibrary has no "{name}"`)
		return nil
	end

	local shelf = free[name] or {}
	local flame = table.remove(shelf)

	while flame and not seat(flame, parent, frame) do
		flame = table.remove(shelf)
	end

	if not flame then
		flame = Build.Make(name, entry)
		seat(flame, parent, frame)
	end

	flame.Offset = frame
	Build.Size(flame, scale or 1, amount or 1, 1)
	Build.Lift(flame, 0)
	stand(flame)
	switch(flame, true)
	active[flame] = true

	if flame.Light then
		flame.Light.Brightness = 0
	end

	if not connection then
		connection = RunService.PreRender:Connect(step)
	end

	return flame
end

function Flames.Follow(flame: Flame, on: BasePart | Bone, offset: CFrame, size: Vector3, buried: number?)
	local root = flame.Root
	if not root:IsA("BasePart") then return end

	root.Size = size
	flame.On = on
	flame.Offset = offset
	Build.Lift(flame, buried or 0)
	follow(flame)
end

function Flames.Over(flame: Flame, buried: number)
	Build.Lift(flame, buried)
end

function Flames.Strength(flame: Flame, share: number)
	local strength = math.ceil(math.clamp(share, 0, 1) * STEPS) / STEPS
	Build.Size(flame, flame.Scale, flame.Amount, strength)
end

function Flames.Spread(flame: Flame, scale: number)
	Build.Size(flame, scale, flame.Amount, flame.Strength)
end

function Flames.Shade(flame: Flame, night: number, glow: number?)
	Build.Shade(flame, night, glow or 1)
end

function Flames.Catch(flame: Flame)
	local catch = flame.Entry.Catch
	if not catch then return end

	for layer, count in catch do
		local emitter = flame.Emitters[layer]

		if emitter then
			emitter:Emit(math.ceil(count * flame.Amount))
		end
	end
end

function Flames.Stream(flame: Flame, on: boolean?)
	local streaming = on ~= false

	for _, streak in flame.Streaks do
		if streak.Enabled == streaming then continue end

		if streaming then
			streak:Clear()
		end

		streak.Enabled = streaming
	end
end

function Flames.Drop(flame: Flame, smoulder: boolean?)
	if not active[flame] or not flame.Lit then return end

	local after = flame.Entry.After
	local cooling = if smoulder and after then after.Seconds else 0
	local now = os.clock()

	switch(flame, false, cooling > 0)
	flame.Dies = nil
	flame.Cools = if cooling > 0 then now + cooling else nil
	flame.Gone = now + cooling + flame.Longest
end

function Flames.Cut(flame: Flame)
	if not active[flame] then return end

	for _, emitter in flame.Emitters do
		emitter:Clear()
	end

	shelve(flame)
end

function Flames.Last(flame: Flame, seconds: number)
	for _, streak in flame.Streaks do
		streak.Enabled = false
	end

	flame.Dies = os.clock() + seconds
end

function Flames.Leave(flame: Flame, position: Vector3, seconds: number)
	Flames.Last(flame, seconds)
	flame.Offset = CFrame.new(position)
	seat(flame, workspace.Terrain, flame.Offset)
end

return Flames
