--[[@
	**Trail**: the air a projectile disturbs, drawn in the layers its look lists
	- **It outlives the flight:** `End` stops it where the shot stopped and lets it thin out there, so it runs right into the impact
	- **One set per pooled part,** made the first time that part flies
]]
local ProjectileLibrary = require("@game/ReplicatedStorage/Libraries/ProjectileLibrary")

local Types = require("../Types")

local Trail = {}

local made: { [BasePart]: { Trail } } = setmetatable({}, { __mode = "k" }) :: any

local function build(part: BasePart, look: ProjectileLibrary.Look, body: Types.Body): { Trail }
	local trails = {}

	for _, layer in look.Trail.Layers do
		local start = body.Tip * CFrame.new(-body.Length * look.Trail.At, 0, 0)
		local above, below = Instance.new("Attachment"), Instance.new("Attachment")
		above.Position = (start * CFrame.new(0, layer.Width / 2, 0)).Position
		below.Position = (start * CFrame.new(0, -layer.Width / 2, 0)).Position
		above.Parent = part
		below.Parent = part

		local trail = Instance.new("Trail")
		trail.Attachment0 = above
		trail.Attachment1 = below
		trail.FaceCamera = true
		trail.Texture = layer.Texture or ""
		trail.TextureMode = Enum.TextureMode.Stretch
		trail.Lifetime = layer.Life
		trail.MinLength = 0.05
		trail.Color = layer.Color
		trail.Transparency = layer.Transparency
		trail.WidthScale = layer.Shape
		trail.LightEmission = layer.Glow
		trail.LightInfluence = layer.Lit
		trail.Enabled = false
		trail.Parent = part

		table.insert(trails, trail)
	end

	return trails
end

function Trail.Begin(part: BasePart, look: ProjectileLibrary.Look, body: Types.Body)
	local trails = made[part]

	if not trails then
		trails = build(part, look, body)
		made[part] = trails
	end

	for _, trail in trails do
		trail:Clear()
		trail.Enabled = true
	end
end

function Trail.End(part: BasePart)
	local trails = made[part]
	if not trails then return end

	for _, trail in trails do
		trail.Enabled = false
	end
end

return Trail
