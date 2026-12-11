local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require("./Config")
local Types = require("./Types")

local Player = {}

local function find(root: Instance, path: { string }): Instance?
	local found: Instance? = root

	for _, segment in path do
		found = if found then found:FindFirstChild(segment) else nil
	end

	return found
end

local function layerOf(gui: ScreenGui, name: string): Types.CursorLayer?
	local frame = gui:FindFirstChild(name)
	if not frame or not frame:IsA("GuiObject") then return nil end

	local labels: { ImageLabel } = {}

	if frame:IsA("ImageLabel") then
		table.insert(labels, frame)
	end

	for _, child in frame:GetDescendants() do
		if child:IsA("ImageLabel") then
			table.insert(labels, child)
		end
	end

	if #labels == 0 then return nil end

	local bases: { number } = {}
	local colors: { Color3 } = {}

	for index, label in labels do
		bases[index] = label.ImageTransparency
		colors[index] = label.ImageColor3
	end

	frame.Visible = false

	return { Frame = frame, Labels = labels, Bases = bases, Colors = colors, TintAge = 0, Size = frame.Size, Clock = 0, Progress = 0, Follow = false, Done = false }
end

local function fade(layer: Types.CursorLayer, shown: number)
	for index, label in layer.Labels do
		local base = layer.Bases[index]
		label.ImageTransparency = base + (1 - base) * (1 - shown)
	end
end

local function tint(layer: Types.CursorLayer, share: number)
	local color = layer.Tint

	for index, label in layer.Labels do
		label.ImageColor3 = if color then color:Lerp(layer.Colors[index], share) else layer.Colors[index]
	end
end

local function setFrame(layer: Types.CursorLayer, index: number, columns: number)
	local offset = Vector2.new((index % columns) * Config.Cell, math.floor(index / columns) * Config.Cell)

	for _, label in layer.Labels do
		label.ImageRectOffset = offset
	end
end

local function start(layer: Types.CursorLayer, sheet: string)
	local size = Vector2.new(Config.Cell, Config.Cell)

	for _, label in layer.Labels do
		label.Image = Config.Images[sheet]
		label.ImageRectSize = size
	end

	layer.Sheet = sheet
	layer.Clock = 0
	layer.Progress = 0
	layer.Done = false
	layer.OnDone = nil

	setFrame(layer, 0, Config.Sheets[sheet].Columns)
	layer.Frame.Visible = true
end

local function indexOf(layer: Types.CursorLayer, sheet: Types.CursorSheet): number
	if sheet.Progress then
		return math.floor(layer.Progress * (sheet.Count - 1) + 0.5)
	end

	local index = math.floor(layer.Clock * (sheet.Fps or 0))
	return if sheet.Loop then index % sheet.Count else math.min(index, sheet.Count - 1)
end

local function finished(layer: Types.CursorLayer, sheet: Types.CursorSheet): boolean
	if sheet.Loop or sheet.Progress then return false end

	return layer.Clock >= sheet.Count / (sheet.Fps or 1)
end

local function resize(layer: Types.CursorLayer, scale: number)
	local size = layer.Size
	layer.Frame.Size = UDim2.new(size.X.Scale * scale, size.X.Offset * scale, size.Y.Scale * scale, size.Y.Offset * scale)
end

local function place(layer: Types.CursorLayer, point: Vector2)
	layer.Point = point
	layer.Frame.Position = UDim2.fromOffset(point.X, point.Y)
end

function Player.new(): (Types.CursorPlayer?, string?)
	local template = find(ReplicatedStorage, Config.TemplatePath)
	if not template or not template:IsA("ScreenGui") then return nil, "missing" end

	local owner = Players.LocalPlayer
	local playerGui = owner and owner:FindFirstChildOfClass("PlayerGui")
	if not playerGui then return nil, nil end

	local gui = template:Clone()
	local sight = layerOf(gui, Config.Sight)
	local contact = layerOf(gui, Config.Contact)

	if not sight or not contact then
		gui:Destroy()
		return nil, "missing"
	end

	gui.Parent = playerGui

	return { Gui = gui, Sight = sight, Contact = contact }, nil
end

function Player.Show(player: Types.CursorPlayer, sheet: string, onDone: (() -> ())?, scale: number)
	if player.SavedIcon == nil then
		player.SavedIcon = UserInputService.MouseIconEnabled
	end

	UserInputService.MouseIconEnabled = false

	resize(player.Sight, scale)
	start(player.Sight, sheet)
	player.Sight.OnDone = onDone
end

function Player.Reveal(player: Types.CursorPlayer)
	local sight = player.Sight

	if Config.Reveal <= 0 then
		sight.Revealing = nil
		fade(sight, 1)
		return
	end

	sight.Revealing = 0
	fade(sight, 0)
end

function Player.SetProgress(player: Types.CursorPlayer, progress: number)
	player.Sight.Progress = math.clamp(progress, 0, 1)
end

function Player.Place(player: Types.CursorPlayer, point: Vector2)
	place(player.Sight, point)
end

function Player.Hide(player: Types.CursorPlayer)
	local sight = player.Sight
	local contact = player.Contact

	sight.Sheet = nil
	sight.OnDone = nil
	sight.Frame.Visible = false
	contact.Follow = false

	if player.SavedIcon ~= nil then
		UserInputService.MouseIconEnabled = player.SavedIcon
		player.SavedIcon = nil
	end
end

function Player.Flash(player: Types.CursorPlayer, sheet: string, point: Vector2?, scale: number, color: Color3?)
	local contact = player.Contact
	if sheet == Config.Surface and contact.Sheet == Config.Target then return end

	local at = point or player.Sight.Point
	if not at then return end

	contact.Tint = color
	contact.TintAge = 0
	tint(contact, 0)

	resize(contact, scale)
	start(contact, sheet)
	contact.Follow = point == nil
	place(contact, at)
end

function Player.ClearFlash(player: Types.CursorPlayer)
	local contact = player.Contact

	contact.Sheet = nil
	contact.Follow = false
	contact.Frame.Visible = false
	contact.Tint = nil
	tint(contact, 1)
end

function Player.Step(player: Types.CursorPlayer, dt: number)
	local sight = player.Sight
	local sightSheet = sight.Sheet and Config.Sheets[sight.Sheet]

	local revealing = sight.Revealing

	if revealing then
		local progress = math.min((revealing + dt) / Config.Reveal, 1)

		sight.Revealing = if progress < 1 then revealing + dt else nil
		fade(sight, 1 - (1 - progress) ^ 2)
	end

	if sightSheet then
		sight.Clock += dt
		setFrame(sight, indexOf(sight, sightSheet), sightSheet.Columns)

		if not sight.Done and finished(sight, sightSheet) then
			sight.Done = true

			local onDone = sight.OnDone

			if onDone then
				onDone()
			end
		end
	end

	local contact = player.Contact
	local contactSheet = contact.Sheet and Config.Sheets[contact.Sheet]
	if not contactSheet then return end

	contact.Clock += dt

	if contact.Tint then
		local headshot = Config.Headshot
		contact.TintAge += dt
		tint(contact, math.clamp((contact.TintAge - headshot.Hold) / headshot.Fade, 0, 1))
	end

	if finished(contact, contactSheet) then
		Player.ClearFlash(player)
		return
	end

	if contact.Follow and sight.Point then
		place(contact, sight.Point)
	end

	setFrame(contact, indexOf(contact, contactSheet), contactSheet.Columns)
end

return Player
