local CollectionService = game:GetService("CollectionService")

local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")

local Config = require("./Config")
local Types = require("./Types")

local Char = {}

local charred: { [BasePart]: Types.Charred } = {}
local working: { [BasePart]: boolean } = {}

local function apply(part: BasePart, known: Types.Charred, share: number)
	local settings = Config.Char
	local left = if known.Bush then settings.Left.Bush else settings.Left.Grass
	local size = known.Size * Vector3.one:Lerp(left, share)
	local color = known.Color:Lerp(settings.Color, share)

	known.Share = share
	part.Size = size
	part.CFrame = known.Rest * CFrame.new(0, (size.Y - known.Size.Y) / 2, 0)

	if known.Look then
		known.Look.Color = color
	else
		part.Color = color
	end
end

local function shareOf(part: BasePart, known: Types.Charred): number
	local began, ends = part:GetAttribute(Fire.Config.Began), part:GetAttribute(Fire.Config.Ends)
	if typeof(began) ~= "number" or typeof(ends) ~= "number" then return if known.Share > 0 then known.Share else 1 end

	return math.clamp((workspace:GetServerTimeNow() - began) / math.max(ends - began, 1e-3), 0, 1)
end

local function add(part: Instance)
	if not part:IsA("BasePart") or charred[part] or not part:IsDescendantOf(workspace) then return end

	local look = part:FindFirstChildOfClass("SurfaceAppearance")

	charred[part] = {
		Bush = part.CanCollide or part.Size.Y >= Config.Char.Bush,
		Size = part.Size,
		Rest = part.CFrame,
		Look = look,
		Color = if look then look.Color else part.Color,
		Share = 0,
	}

	working[part] = true
end

local function remove(part: Instance)
	local known = charred[part :: BasePart]
	if not known then return end

	charred[part :: BasePart] = nil
	working[part :: BasePart] = nil

	if part:IsDescendantOf(workspace) then
		apply(part :: BasePart, known, 0)
	end
end

local function step()
	for part in working do
		local known = charred[part]
		local share = shareOf(part, known)

		if share - known.Share >= Config.Char.Step or share == 1 then
			apply(part, known, share)
		end

		if share == 1 or part:GetAttribute(Fire.Config.Ends) == nil then
			working[part] = nil
		end
	end
end

function Char.Run()
	local tag = Fire.Config.Brush.Burnt

	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(remove)

	for _, part in CollectionService:GetTagged(tag) do
		add(part)
	end

	while true do
		step()
		task.wait(Config.Char.Poll)
	end
end

return Char
