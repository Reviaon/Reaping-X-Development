local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require("../Config")
local Types = require("../Types")

local Splash = {}

type Box = {
	Part: BasePart,
	Emitters: { ParticleEmitter },
	Counts: { number },
	Life: number,
	BusyUntil: number,
}

local template: BasePart? = nil
local boxes: { Box } = {}

local function find(root: Instance, path: { string }): Instance?
	local found: Instance? = root

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function fetch(spray: Types.SurfSpray): BasePart?
	if template and template.Parent then return template end

	local found = find(ReplicatedStorage, spray.Asset)

	if found and found:IsA("BasePart") then
		template = found
		return found
	end

	warn(`[WeatherHandler] No {table.concat(spray.Asset, ".")} part, so the surf throws no spray`)
	template = nil

	return nil
end

local function build(source: BasePart): Box?
	local folder = find(workspace, Config.Folder)
	if not folder then return nil end

	local part = source:Clone()
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1

	local emitters, counts, life = {}, {}, 0

	for _, descendant in part:GetDescendants() do
		if descendant:IsA("ParticleEmitter") then
			descendant.Enabled = false
			table.insert(emitters, descendant)
			table.insert(counts, tonumber(descendant:GetAttribute("EmitCount")) or 1)
			life = math.max(life, descendant.Lifetime.Max)
		end
	end

	for _, descendant in part:GetDescendants() do
		if descendant:IsA("Sound") then
			descendant:Destroy()
		end
	end

	part.Parent = folder

	return {
		Part = part,
		Emitters = emitters,
		Counts = counts,
		Life = life,
		BusyUntil = 0,
	}
end

local function free(source: BasePart, spray: Types.SurfSpray, now: number): Box?
	for _, box in boxes do
		if box.BusyUntil <= now and box.Part.Parent then return box end
	end

	if #boxes >= spray.Pool then return nil end

	local made = build(source)

	if made then
		table.insert(boxes, made)
	end

	return made
end

function Splash.Play(segment: Types.SurfSegment, settings: Types.SurfSettings): boolean
	local spray = settings.Spray
	local source = fetch(spray)
	if not source then return false end

	local now = os.clock()
	local box = free(source, spray, now)
	if not box then return false end

	local authored = source.Size
	local length = math.clamp(segment.Length, spray.MinLength, spray.MaxLength)
	local part = box.Part

	part.Size = Vector3.new(length, authored.Y, authored.Z * spray.Depth)
	part.CFrame = CFrame.fromMatrix(segment.Centre + segment.Normal * spray.Offset + Vector3.yAxis * (authored.Y / 2), segment.Tangent, Vector3.yAxis)

	local share = length / authored.X * spray.Amount

	for index, emitter in box.Emitters do
		emitter:Emit(math.max(math.round(box.Counts[index] * share), 1))
	end

	box.BusyUntil = now + box.Life

	return true
end

function Splash.Clear()
	for _, box in boxes do
		box.Part:Destroy()
	end

	table.clear(boxes)
	template = nil
end

return Splash
