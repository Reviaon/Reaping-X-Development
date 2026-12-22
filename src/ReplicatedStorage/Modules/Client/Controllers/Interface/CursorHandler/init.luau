--[[@
	**CursorHandler**: the mouse cursor for the whole game, drawn live from a few plain strokes (`Ink`), never from images
	- **Sights:** anything can show one in place of the everyday dot by calling `Present` every frame before `Config.Priority`; `Kick` plays its release
	- **Marks:** a hit the local player lands (`Hit.Dealt`) is marked on it, a head shot in red, and `Mark("Kill")` strikes a kill
	- **Where:** always at the mouse, which is the middle of the screen while the camera is locked
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))
local CursorHandler = Jloader.CreateHandler({ Name = script.Name })

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require("@self/Config")
local Types = require("@self/Types")
local Stage = require("@self/Stage")
local Point = require("@self/Point")
local Pointer = require("@self/Pointer")
local Hits = require("@self/Hits")

local stage: any = nil
local presented: Types.CursorView? = nil
local resting: Types.CursorView = { Sight = Config.Rest }

local function get(): any
	stage = stage or Stage.new()
	return stage
end

local function onDealt(info: unknown)
	if typeof(info) ~= "table" then return end

	local found, point = Hits.Take(rawget(info :: any, "WeaponId"))
	local head = rawget(info :: any, "Head") == true

	CursorHandler:Mark(if head then "Head" else "Hit", if found then point else nil)
end

local function listen()
	local ok, effects = pcall(require, ReplicatedStorage.Modules.Effects.Combat.Hit)

	if ok and typeof(effects) == "table" and effects.Dealt then
		effects.Dealt:Connect(onDealt)
	end
end

local function step(dt: number)
	local drawn = get()
	if not drawn then return end

	local view = presented or resting
	presented = nil

	local point, jumped = Point.Resolve()

	if UserInputService.MouseIconEnabled then
		UserInputService.MouseIconEnabled = false
	end

	drawn:Step(dt, view, point, jumped, view == resting and Pointer.Touch(), Pointer.Pressed(), Pointer.Hovering(point))
end

function CursorHandler:Present(view: Types.CursorView)
	presented = view
end

function CursorHandler:Kick(sight: string)
	local drawn = get()

	if drawn then
		drawn:Kick(sight)
	end
end

function CursorHandler:Point(): Vector2?
	return Point.Current()
end

function CursorHandler:Anchor(): Vector2?
	return if Pointer.Touch() then nil else Point.Current()
end

function CursorHandler:Expect(weaponId: string, point: Vector2?)
	Hits.Reported(weaponId, point)
end

function CursorHandler:Mark(kind: Types.MarkKind, point: Vector2?)
	local drawn = get()

	if drawn then
		drawn:Strike(kind, point)
	end
end

function CursorHandler:Clear()
	Hits.Clear()

	if stage then
		stage.Marks:Clear()
	end
end

function CursorHandler:Load()
	task.spawn(listen)

	RunService:BindToRenderStep(Config.Step, Config.Priority, step)
end

return CursorHandler
