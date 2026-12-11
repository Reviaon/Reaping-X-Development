local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))
local CursorHandler = Jloader.CreateHandler({ Name = script.Name })

local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require("@self/Config")
local Types = require("@self/Types")
local Player = require("@self/Player")
local Point = require("@self/Point")
local Hits = require("@self/Hits")

local cursor: Types.CursorPlayer? = nil
local warned = false
local presented: Types.CursorView? = nil
local shown: string? = nil
local resting: Types.CursorView = { Sheet = Config.Rest }

local function isId(id: string?): boolean
	return id ~= nil and string.match(id, "^rbxassetid://%d+$") ~= nil
end

local function ready(): boolean
	for name, id in Config.Images do
		if not Config.Optional[name] and not isId(id) then return false end
	end

	return true
end

local function preload()
	local list = {}
	local failed = {}

	for _, id in Config.Images do
		if isId(id) then
			table.insert(list, id)
		end
	end

	ContentProvider:PreloadAsync(list, function(id: string, status: Enum.AssetFetchStatus)
		if status ~= Enum.AssetFetchStatus.Success then
			table.insert(failed, id)
		end
	end)

	if #failed > 0 then
		warn(`[CursorHandler]: cursor images failed to load: {table.concat(failed, ", ")}`)
	end
end

local function get(): Types.CursorPlayer?
	if cursor then return cursor end
	if not ready() then return nil end

	local made, problem = Player.new()

	if not made then
		if problem and not warned then
			warned = true
			warn(`[CursorHandler]: no usable {table.concat(Config.TemplatePath, ".")} template (a ScreenGui with {Config.Sight} and {Config.Contact})`)
		end

		return nil
	end

	cursor = made
	return made
end

local function keyOf(view: Types.CursorView): string
	local sheet = Config.Sheets[view.Sheet]

	if sheet and not sheet.Loop and view.Token ~= nil then
		return `{view.Sheet}#{view.Token}`
	end

	return view.Sheet
end

local function flashScale(): number
	return if shown == Config.Rest then Config.RestFlash * Config.RestScale else 1
end

local function onDealt(info: unknown)
	local view = get()
	if not view or typeof(info) ~= "table" then return end

	local found, point = Hits.Take(rawget(info :: any, "WeaponId"))
	local head = rawget(info :: any, "Head") == true

	Player.Flash(view, Config.Target, if found then point else nil, flashScale(), if head then Config.Headshot.Color else nil)
end

local function listen()
	local ok, effects = pcall(require, ReplicatedStorage.Modules.Effects.Combat.Hit)

	if ok and typeof(effects) == "table" and effects.Dealt then
		effects.Dealt:Connect(onDealt)
	end
end

local function step(dt: number)
	local view = get()
	if not view then return end

	local target = presented or (if isId(Config.Images[Config.Rest]) then resting else nil)
	presented = nil

	local point, jumped = Point.Resolve()
	Player.Place(view, point)

	if not target then
		if shown then
			Player.Hide(view)
			shown = nil
		end

		Player.Step(view, dt)
		return
	end

	local key = keyOf(target)

	if key ~= shown then
		local appearing = shown == nil

		Player.Show(view, target.Sheet, target.OnDone, if target.Sheet == Config.Rest then Config.RestScale else 1)
		shown = key
		jumped = jumped or appearing
	end

	if jumped then
		Player.Reveal(view)
	end

	if UserInputService.MouseIconEnabled then
		UserInputService.MouseIconEnabled = false
	end

	if target.Progress then
		Player.SetProgress(view, target.Progress)
	end

	Player.Step(view, dt)
end

function CursorHandler:Present(view: Types.CursorView)
	presented = view
end

function CursorHandler:Point(): Vector2?
	return Point.Current()
end

function CursorHandler:Expect(weaponId: string, point: Vector2?)
	Hits.Reported(weaponId, point)
end

function CursorHandler:Flash(kind: Types.FlashKind, point: Vector2?)
	local view = get()
	if not view then return end

	if kind == "Surface" then
		if Config.SurfaceFlash and isId(Config.Images[Config.Surface]) then
			Player.Flash(view, Config.Surface, point, flashScale())
		end

		return
	end

	Player.Flash(view, Config.Target, point, flashScale())
end

function CursorHandler:Clear()
	Hits.Clear()

	if cursor then
		Player.ClearFlash(cursor)
	end
end

function CursorHandler:Load()
	task.spawn(preload)
	task.spawn(listen)

	RunService:BindToRenderStep(Config.Step, Config.Priority, step)
end

return CursorHandler
