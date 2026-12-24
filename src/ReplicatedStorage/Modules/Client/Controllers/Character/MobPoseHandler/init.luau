--[[@
	**Mob poses**: what each client adds on top of a mob's clips, so its body fits the world round it
	- **Slope:** every mob leans with the ground under its feet (`Slope`)
	- **Bends:** mobs with a `bend` in their MobLibrary entry curve into turns, look round and up with their heads, and carry them low while they stalk (`Body`)
	- **Out of walls:** a head that would poke into one is turned aside (`Avoid`)
	- **Eyes:** in the dark, the eyes of a mob facing the camera catch the light (`Eyes`)
	- **Growl:** a mob staring somebody down growls until it moves (`Growl`)
	- **Cosmetic:** drawn from how the mob is seen to move, plus one value the server sends (`MobLook`)
]]
local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local MobPoseHandler = Jloader.CreateHandler({ Name = script.Name })

local Detail = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Detail")

local Body = require("@self/Body")
local Config = require("@self/Config")
local Eyes = require("@self/Eyes")
local Growl = require("@self/Growl")
local Slope = require("@self/Slope")
local Types = require("@self/Types")

type Posed = {
	Root: BasePart,
	Slope: Types.Slope?,
	Body: Types.Body?,
	Eyes: Types.Eyes?,
	Growl: Types.Growl?,
}

local mobs: { [Model]: Posed } = {}
local findAt = 0
local started = false

local function find(live: Instance)
	for _, model in live:GetChildren() do
		if not model:IsA("Model") or mobs[model] or not model:GetAttribute(Config.Mob) then continue end

		local root = model:FindFirstChild("HumanoidRootPart")
		local slope = Slope.Find(model)
		local bends = Body.Bends(model)
		local body = if bends then Body.Find(model) else nil
		if not root or not root:IsA("BasePart") or not slope or bends and not body then continue end

		mobs[model] = { Root = root, Slope = slope, Body = body, Eyes = Eyes.Find(model), Growl = Growl.Find(model) }
	end
end

local function rest(mob: Posed)
	if mob.Slope then
		Slope.Rest(mob.Slope)
	end

	if mob.Body then
		Body.Rest(mob.Body)
	end

	if mob.Eyes then
		Eyes.Rest(mob.Eyes)
	end

	if mob.Growl then
		Growl.Rest(mob.Growl)
	end
end

local function step(live: Instance, dt: number)
	local camera = workspace.CurrentCamera
	if not camera or dt <= 0 then return end

	local now = os.clock()

	if now >= findAt then
		findAt = now + Config.Find
		find(live)
	end

	local eye = camera.CFrame.Position
	local reach = Detail.Lerp(Config.Range * Config.LeastRange, Config.Range)

	for model, mob in mobs do
		if not mob.Root:IsDescendantOf(live) then
			mobs[model] = nil
			continue
		end

		local away = (mob.Root.Position - eye).Magnitude

		if away > reach then
			rest(mob)
			continue
		end

		local near = away <= Config.Near

		if mob.Slope then
			Slope.Step(mob.Slope, now, dt, near)
		end

		if mob.Body then
			Body.Step(mob.Body, now, dt, near, mob.Slope)
		end

		if mob.Eyes then
			Eyes.Step(mob.Eyes, dt, eye, away)
		end

		if mob.Growl then
			Growl.Step(mob.Growl, mob.Root, now)
		end
	end
end

function MobPoseHandler:Load()
	if started then return end
	started = true

	task.spawn(function()
		local live = workspace:WaitForChild("World"):WaitForChild("Live")

		RunService.PreSimulation:Connect(function(dt)
			step(live, dt)
		end)
	end)
end

return MobPoseHandler
