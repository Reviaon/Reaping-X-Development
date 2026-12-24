--[[@
	Measures what each clothing set looks like on its limbs, for `SmearHandler/Colours`
	- Run it in Studio in Edit mode with the sets in `ServerStorage.Clothing`, then paste the printed lines into `Colours`
	- `WANT` names the sets to measure. One whose meshes this account can't read errors with "no permission"
	- Rays go in from each side of a limb, so it sees the outermost piece, and bare skin where the limb itself is on top
]]
local A = game:GetService("AssetService")
local BANDS, COLUMNS, RAYS = 12, 2, 5
local FACES = { Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1) }
local WANT = { Set1F = true, Set1M = true, Set2F = true, Set2M = true }
local images, out = {}, {}

local function image(uri)
	if images[uri] then return images[uri] end
	local got = A:CreateEditableImageAsync(Content.fromUri(uri))
	local size = got.Size
	images[uri] = { Size = size, Pixels = got:ReadPixelsBuffer(Vector2.zero, size) }
	got:Destroy()
	return images[uri]
end

local function texel(img, uv)
	local x = math.floor((uv.X % 1) * img.Size.X) % img.Size.X
	local y = math.floor((uv.Y % 1) * img.Size.Y) % img.Size.Y
	local at = (y * img.Size.X + x) * 4
	return Color3.fromRGB(buffer.readu8(img.Pixels, at), buffer.readu8(img.Pixels, at + 1), buffer.readu8(img.Pixels, at + 2)), buffer.readu8(img.Pixels, at + 3) / 255
end

for _, set in game.ServerStorage.Clothing:GetChildren() do
	if not WANT[set.Name] then continue end
	for _, limb in set:GetChildren() do
		local centre = limb:FindFirstChild("Centre")
		if not centre or limb.Name == "Head" then continue end
		local half = centre.Size / 2
		local pieces, biggest, most = {}, nil, 0
		for _, piece in limb:GetDescendants() do
			if piece:IsA("MeshPart") and piece ~= centre then
				local sa = piece:FindFirstChildOfClass("SurfaceAppearance")
				local mesh = A:CreateEditableMeshAsync(Content.fromUri(piece.MeshId))
				table.insert(pieces, { Mesh = mesh, At = centre.CFrame:ToObjectSpace(piece.CFrame), Scale = piece.MeshSize / piece.Size, Middle = mesh:GetCenter(), Image = image(sa.ColorMap), Mode = sa.AlphaMode, Tint = sa.Color, Base = piece.Color })
				local v = piece.Size.X * piece.Size.Y * piece.Size.Z
				if v > most then biggest, most = piece, v end
			end
		end
		local text = {}
		for _, face in FACES do
			local across = Vector3.yAxis:Cross(face)
			local wide = math.abs(across.X) * half.X + math.abs(across.Z) * half.Z
			local deep = math.abs(face.X) * half.X + math.abs(face.Z) * half.Z
			for band = 1, BANDS do
				for column = 1, COLUMNS do
					local r, g, b, n, skin = 0, 0, 0, 0, 0
					for i = 1, RAYS do
						for j = 1, RAYS do
							local y = 1 - 2 * ((band - 1 + (i - 0.5) / RAYS) / BANDS)
							local x = 2 * ((column - 1 + (j - 0.5) / RAYS) / COLUMNS) - 1
							local origin = across * (x * wide * 0.96) + Vector3.new(0, y * half.Y, 0) + face * 3
							local best, color = 3 - deep, nil
							for _, piece in pieces do
								local from = piece.At:PointToObjectSpace(origin) * piece.Scale + piece.Middle
								local way = piece.At:VectorToObjectSpace(-face * 3) * piece.Scale
								local id, point, bary = piece.Mesh:RaycastLocal(from, way)
								if id and point then
									local far = (point - from).Magnitude / way.Magnitude * 3
									if far < best then
										local uvs = piece.Mesh:GetFaceUVs(id)
										local uv = piece.Mesh:GetUV(uvs[1]) * bary.X + piece.Mesh:GetUV(uvs[2]) * bary.Y + piece.Mesh:GetUV(uvs[3]) * bary.Z
										local c, a = texel(piece.Image, uv)
										c = Color3.new(c.R * piece.Tint.R, c.G * piece.Tint.G, c.B * piece.Tint.B)
										if piece.Mode == Enum.AlphaMode.Overlay then
											best, color = far, piece.Base:Lerp(c, a)
										elseif a > 0.5 then
											best, color = far, c
										end
									end
								end
							end
							if color then
								r, g, b, n = r + color.R, g + color.G, b + color.B, n + 1
							else
								skin += 1
							end
						end
					end
					table.insert(text, if skin > n then "......" else Color3.new(r / n, g / n, b / n):ToHex())
				end
			end
		end
		table.insert(out, `\t["{string.match(biggest.MeshId, "%d+")}"] = "{table.concat(text)}", --@ {set.Name} {biggest.Name}`)
		for _, piece in pieces do piece.Mesh:Destroy() end
		task.wait()
	end
end

for _, line in out do
	print(line)
end
