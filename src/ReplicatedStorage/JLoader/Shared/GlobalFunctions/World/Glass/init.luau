--[[@
	**Glass**: breakable panes, read the same way by the server and every client
	- **Which:** parts tagged `BreakableGlass` (`GlassService` tags the map's glass when it's built); a broken one is marked `GlassBroken`
	- **Projectiles fly through glass** on every machine (`ProjectileService.Params` leaves it out); the server breaks each pane a shot crosses at the moment it gets there (`GlassService`)
	- **Pane** gives a pane's flat frame: X across its width, Y up its height, Z through it
]]
local CollectionService = game:GetService("CollectionService")

local Config = require("@self/Config")
local Types = require("@self/Types")

local Glass = { Config = Config }

export type Pane = Types.Pane
export type Look = Types.Look

function Glass.Parts(): { Instance }
	return CollectionService:GetTagged(Config.Tag)
end

function Glass.Broken(part: Instance): boolean
	return part:GetAttribute(Config.Broken) == true
end

function Glass.Is(part: Instance): boolean
	if not part:IsA("BasePart") or not table.find(Config.Variants, part.MaterialVariant) then return false end

	local size = part.Size
	local thin = math.min(size.X, size.Y, size.Z)
	local long = math.max(size.X, size.Y, size.Z)

	return long > 0 and thin / long <= Config.Flat
end

function Glass.Pane(part: BasePart): Pane
	local size, frame = part.Size, part.CFrame
	local axes = {
		{ Vector = frame.XVector, Length = size.X },
		{ Vector = frame.YVector, Length = size.Y },
		{ Vector = frame.ZVector, Length = size.Z },
	}

	table.sort(axes, function(a, b)
		return a.Length < b.Length
	end)

	local thin, across, up = axes[1], axes[3], axes[2]

	if math.abs(across.Vector.Y) > math.abs(up.Vector.Y) then
		across, up = up, across
	end

	return {
		Frame = CFrame.fromMatrix(frame.Position, across.Vector, up.Vector),
		Width = across.Length,
		Height = up.Length,
		Thickness = thin.Length,
	}
end

function Glass.Look(part: BasePart): Look
	return {
		Color = part.Color,
		Material = part.Material,
		MaterialVariant = part.MaterialVariant,
		Transparency = part.Transparency,
		Reflectance = part.Reflectance,
	}
end

function Glass.Intact(): { BasePart }
	local intact: { BasePart } = {}

	for _, part in Glass.Parts() do
		if part:IsA("BasePart") and not Glass.Broken(part) then
			table.insert(intact, part)
		end
	end

	return intact
end

return Glass
