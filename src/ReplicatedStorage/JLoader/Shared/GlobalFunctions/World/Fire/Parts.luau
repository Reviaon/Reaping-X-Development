--[[@
	**Parts**: which piece of a body burns, by name
	- **A player or NPC** burns by limb; **a mob** by the bone nearest where it was hit; anything with neither, by its root
	- **`Next`** is where fire goes from a piece: an arm or leg to the torso, the torso up to the head or an arm, then to whatever is left, a bone towards the middle of the body
	- **`Read`** / **`Write`** are the attribute the server tells every client with: each burning piece and the server time it goes out
]]
local Config = require("./Config")
local Types = require("./Types")

local Parts = {}

local LIMBS = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }
local ABOVE = { "Head", "Left Arm", "Right Arm" }

local function limbed(model: Instance): boolean
	return model:FindFirstChild("Torso") ~= nil
end

local function root(model: Instance): BasePart?
	local found = model:FindFirstChild("HumanoidRootPart")
	return if found and found:IsA("BasePart") then found else nil
end

function Parts.Frame(piece: Types.Piece): CFrame
	return if piece:IsA("Bone") then piece.TransformedWorldCFrame else (piece :: BasePart).CFrame
end

function Parts.All(model: Instance): { Types.Piece }
	local found: { Types.Piece } = {}

	if limbed(model) then
		for _, name in LIMBS do
			local limb = model:FindFirstChild(name)

			if limb and limb:IsA("BasePart") then
				table.insert(found, limb)
			end
		end

		return found
	end

	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Bone") then
			table.insert(found, descendant)
		end
	end

	local middle = root(model)

	if #found == 0 and middle then
		table.insert(found, middle)
	end

	return found
end

function Parts.Find(model: Instance, name: string): Types.Piece?
	for _, piece in Parts.All(model) do
		if piece.Name == name then return piece end
	end

	return nil
end

function Parts.Gap(piece: Types.Piece, point: Vector3): number
	if not piece:IsA("BasePart") then return (Parts.Frame(piece).Position - point).Magnitude end

	local at = piece.CFrame:PointToObjectSpace(point)
	local half = piece.Size / 2

	return (at - at:Max(-half):Min(half)).Magnitude
end

function Parts.Nearest(model: Instance, point: Vector3, besides: string?): (Types.Piece?, number)
	local best, nearest = nil, math.huge

	for _, piece in Parts.All(model) do
		local gap = Parts.Gap(piece, point)

		if gap < nearest and piece.Name ~= besides then
			best, nearest = piece, gap
		end
	end

	return best, nearest
end

local function fresh(model: Instance, names: { string }, taken: { [string]: any }): string?
	local open = {}

	for _, name in names do
		if not taken[name] and model:FindFirstChild(name) then
			table.insert(open, name)
		end
	end

	return if #open > 0 then open[math.random(#open)] else nil
end

function Parts.Next(model: Instance, name: string, taken: { [string]: any }?): string?
	if limbed(model) then
		if name ~= "Torso" then return "Torso" end

		return fresh(model, ABOVE, taken or {}) or fresh(model, LIMBS, taken or {})
	end

	local piece, middle = Parts.Find(model, name), root(model)
	if not piece or not middle or piece == middle then return nil end

	local inward = Parts.Nearest(model, Parts.Frame(piece).Position:Lerp(middle.Position, 0.5), name)

	return if inward then inward.Name else nil
end

function Parts.Read(model: Instance): { [string]: number }
	local parts = {}
	local written = model:GetAttribute(Config.Parts)

	if typeof(written) == "string" then
		for name, ends in string.gmatch(written, "([^;=]+)=([%d%.]+)") do
			parts[name] = tonumber(ends)
		end
	end

	return parts
end

function Parts.Write(model: Instance, parts: { [string]: number })
	local names = {}

	for name in parts do
		table.insert(names, name)
	end

	table.sort(names)

	for index, name in names do
		names[index] = string.format("%s=%.2f", name, parts[name])
	end

	model:SetAttribute(Config.Parts, if #names > 0 then table.concat(names, ";") else nil)
end

return Parts
