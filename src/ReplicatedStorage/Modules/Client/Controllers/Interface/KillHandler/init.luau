--[[@
	**KillHandler**: tells the local player who they killed
	- **On every kill** the cursor strikes it (`CursorHandler:Mark("Kill")`)
	- **On a person** "KILLED <name>" is written on one small line that hangs under the mouse and moves with it (`Banner`); several stack below
	- **Told by** the server's `KillService`, so it is never shown for a hit that didn't count
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local KillHandler = Jloader.CreateHandler({ Name = script.Name })

local Config = require("@self/Config")
local Types = require("@self/Types")
local CursorConfig = require("./CursorHandler/Config")
local Banner = require("@self/Banner")

local gui: ScreenGui? = nil
local shown: { Types.Banner } = {}
local drawing = false
local started = false

local function screen(): ScreenGui
	if gui then return gui end

	local made = Instance.new("ScreenGui")
	made.Name = Config.Screen.Name
	made.IgnoreGuiInset = true
	made.ResetOnSpawn = false
	made.DisplayOrder = Config.Screen.Order
	made.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	made.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	gui = made
	return made
end

local function cursor(): any
	return Jloader.GetHandler("CursorHandler")
end

local function place(size: Vector2, unit: number): (Vector2, number)
	local handler = cursor()
	local mouse: Vector2? = handler and handler:Anchor()
	if not mouse then return Vector2.new(size.X / 2, size.Y * Config.Alone), 1 end

	local drop = Config.Drop * unit
	local deepest = drop + (Config.Stack.Step * (Config.Most - 1) + Config.Size) * unit
	local side = if mouse.Y + deepest <= size.Y then 1 else -1

	return mouse + Vector2.new(0, side * drop), side
end

local function unitOf(size: Vector2): number
	return math.max(size.Y / Config.Screen.Reference, Config.Screen.Least)
end

local function step(dt: number)
	local size = screen().AbsoluteSize
	local point, side = place(size, unitOf(size))

	for index = #shown, 1, -1 do
		if not Banner.Step(shown[index], dt, point, side) then
			Banner.Destroy(shown[index])
			table.remove(shown, index)
		end
	end

	if #shown == 0 then
		drawing = false
		RunService:UnbindFromRenderStep(Config.Step)
	end
end

function KillHandler:Show(notice: Types.Notice)
	local parent = screen()

	for _, banner in shown do
		banner.Slot += 1
	end

	table.insert(shown, 1, Banner.new(parent, notice, unitOf(parent.AbsoluteSize)))

	while #shown > Config.Most do
		Banner.Destroy(table.remove(shown) :: Types.Banner)
	end

	if drawing then return end
	drawing = true

	RunService:BindToRenderStep(Config.Step, CursorConfig.Priority + Config.After, step)
end

function KillHandler:Load()
	if started then return end
	started = true

	Jloader.GetService("KillService").Slain:Connect(function(notice: Types.Notice, named: boolean)
		local handler = cursor()

		if handler then
			handler:Mark("Kill")
		end

		if named then
			KillHandler:Show(notice)
		end
	end)
end

return KillHandler
