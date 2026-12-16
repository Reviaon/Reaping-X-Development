local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Config = require("./Config")
local Types = require("./Types")

local Scroll = {}

local layers: { [Texture]: Types.Layer } = {}
local owned: { [Instance]: { Texture } } = {}
local random = Random.new()
local clock = 0

local function track(texture: Texture)
	local speed = Config.Layers[texture.Texture] or Config.Default

	layers[texture] = {
		U = texture.OffsetStudsU,
		V = texture.OffsetStudsV,
		TileU = math.max(texture.StudsPerTileU, 1e-3),
		TileV = math.max(texture.StudsPerTileV, 1e-3),
		SpeedU = speed[1] or 0,
		SpeedV = speed[2] or 0,
		Seed = random:NextNumber(0, 1000),
	}
end

local function add(part: Instance)
	if owned[part] then return end

	local list = {}

	for _, descendant in part:GetDescendants() do
		if descendant:IsA("Texture") then
			track(descendant)
			table.insert(list, descendant)
		end
	end

	owned[part] = list
end

local function remove(part: Instance)
	local list = owned[part]
	if not list then return end

	owned[part] = nil

	for _, texture in list do
		layers[texture] = nil
	end
end

local function step(delta: number)
	debug.profilebegin("WaterScroll")

	clock += delta * Config.WobbleSpeed

	for texture, layer in layers do
		if layer.SpeedU ~= 0 or layer.SpeedV ~= 0 then
			local scale = 1 + Config.Wobble * math.noise(clock, layer.Seed)

			layer.U = (layer.U + layer.SpeedU * scale * delta) % layer.TileU
			layer.V = (layer.V + layer.SpeedV * scale * delta) % layer.TileV

			texture.OffsetStudsU = layer.U
			texture.OffsetStudsV = layer.V
		end
	end

	debug.profileend()
end

function Scroll.Run()
	for _, tag in { Config.Tag, Config.ScrollTag } do
		CollectionService:GetInstanceAddedSignal(tag):Connect(add)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(remove)

		for _, part in CollectionService:GetTagged(tag) do
			add(part)
		end
	end

	RunService.Heartbeat:Connect(step)
end

return Scroll
