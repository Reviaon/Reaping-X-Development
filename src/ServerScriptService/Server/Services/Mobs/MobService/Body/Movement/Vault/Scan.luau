local Obstacles = require("../../../World/Obstacles")
local Config = require("./Config")

local Scan = {}

export type Plan = {
	Heading: Vector3,
	Face: number,
	Far: number,
	Top: number,
	Landing: Vector3,
	Distance: number,
	Feet: number,
}

local function down(from: Vector3, depth: number, params: RaycastParams): RaycastResult?
	return workspace:Raycast(from, Vector3.yAxis * -depth, params)
end

function Scan.Refused(part: Instance): boolean
	local refuse = Config.Refuse

	for _, tag in refuse.Tags do
		if part:HasTag(tag) then return true end
	end

	if table.find(refuse.Names, part.Name) then return true end

	local marked: Instance? = part
	while marked and marked ~= workspace do
		if marked:GetAttribute(refuse.Attribute) == true then return true end
		marked = marked.Parent
	end

	return false
end

function Scan.Limits(mob, vault)
	local body = mob.Body
	local height = vault.height or body.Height
	local step = vault.step or body.HipHeight * Config.StepRatio

	return height, step
end

function Scan.Ahead(mob, heading: Vector3, reach: number, vault): Plan?
	local body = mob.Body
	local root = mob.Root.Position
	local params = Obstacles.Params()
	local height, step = Scan.Limits(mob, vault)
	if height <= step then return nil end

	local feet = root.Y - body.RootHeight
	local radius = math.max(body.Radius * Config.ProbeScale, 0.25)
	local base = Vector3.new(root.X, feet, root.Z)

	local low = workspace:Spherecast(base + Vector3.yAxis * (step + radius), radius, heading * reach, params)
	if not low or low.Normal.Y >= Config.Walkable or Scan.Refused(low.Instance) then return nil end

	local face = (low.Position - base):Dot(heading)
	local ceiling = feet + height + vault.clearance
	local span = vault.span + body.HalfLength + body.Radius
	local high = workspace:Spherecast(base + Vector3.yAxis * (ceiling + radius), radius, heading * (face + span), params)
	local open = if high then (high.Position - base):Dot(heading) else math.huge

	if open <= face + Config.Inset then return nil end

	local depth = ceiling - feet + vault.drop
	local top = -math.huge
	local far = nil
	local farY = nil
	local distance = face + Config.Inset

	while distance <= face + span and distance < open do
		local hit = down(base + heading * distance + Vector3.yAxis * (ceiling - feet), depth, params)
		if not hit then return nil end

		if hit.Position.Y > feet + step then
			if hit.Position.Y > feet + height or Scan.Refused(hit.Instance) then return nil end
			top = math.max(top, hit.Position.Y)
		elseif top > -math.huge then
			far = distance
			farY = hit.Position.Y
			break
		end

		distance += Config.Sample
	end

	if top == -math.huge then return nil end

	local rest = body.HalfLength + body.Radius + vault.takeoff

	local ledge = far == nil

	if ledge then
		far = face
	end

	local landing = far + rest

	if landing >= open then return nil end

	local spot = down(base + heading * landing + Vector3.yAxis * (ceiling - feet), depth, params)
	if not spot or (spot.Position.Y > feet + step and Scan.Refused(spot.Instance)) then return nil end
	if not ledge and spot.Position.Y > feet + step and spot.Position.Y > farY + step then return nil end

	return {
		Heading = heading,
		Face = face,
		Far = far,
		Top = top,
		Landing = Vector3.new(root.X, spot.Position.Y, root.Z) + heading * landing,
		Distance = landing,
		Feet = feet,
	}
end

return Scan
