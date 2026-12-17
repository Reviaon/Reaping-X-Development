local Config = require("./Config")
local Types = require("./Types")

local Pattern = {}

function Pattern.Cut(size: Vector2, hit: Vector2, random: Random): { Types.Piece }
	local settings = Config.Pattern
	local pieces: { Types.Piece } = {}
	local queue: { { Centre: Vector2, Size: Vector2 } } = { { Centre = Vector2.zero, Size = size } }

	while #queue > 0 do
		local rect = table.remove(queue, 1) :: { Centre: Vector2, Size: Vector2 }
		local away = (rect.Centre - hit).Magnitude
		local target = settings.Small + (settings.Large - settings.Small) * math.clamp(away / settings.Reach, 0, 1)
		local long = math.max(rect.Size.X, rect.Size.Y)

		if long > target and #pieces + #queue + 2 <= settings.Most then
			local share = random:NextNumber(settings.Split.Min, settings.Split.Max)

			if rect.Size.X >= rect.Size.Y then
				local left = rect.Size.X * share
				local right = rect.Size.X - left
				local x0 = rect.Centre.X - rect.Size.X / 2

				table.insert(queue, { Centre = Vector2.new(x0 + left / 2, rect.Centre.Y), Size = Vector2.new(left, rect.Size.Y) })
				table.insert(queue, { Centre = Vector2.new(x0 + left + right / 2, rect.Centre.Y), Size = Vector2.new(right, rect.Size.Y) })
			else
				local low = rect.Size.Y * share
				local high = rect.Size.Y - low
				local y0 = rect.Centre.Y - rect.Size.Y / 2

				table.insert(queue, { Centre = Vector2.new(rect.Centre.X, y0 + low / 2), Size = Vector2.new(rect.Size.X, low) })
				table.insert(queue, { Centre = Vector2.new(rect.Centre.X, y0 + low + high / 2), Size = Vector2.new(rect.Size.X, high) })
			end
		else
			local diagonal = rect.Size.X >= settings.Least and rect.Size.Y >= settings.Least and random:NextNumber() < settings.Diagonal
			table.insert(pieces, { Centre = rect.Centre, Size = rect.Size, Diagonal = diagonal })
		end
	end

	return pieces
end

return Pattern
