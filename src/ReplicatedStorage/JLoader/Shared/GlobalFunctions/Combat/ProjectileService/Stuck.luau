local RunService = game:GetService("RunService")

local Config = require("./Config")

local Stuck = {}

local held: { [string]: () -> () } = {}
local claimed: { [string]: boolean } = {}

function Stuck.Claim(id: string)
	local release = held[id]

	if release then
		release()
	else
		claimed[id] = true
	end
end

function Stuck.Unclaim(id: string)
	claimed[id] = nil
end

function Stuck.Taken(id: string?): boolean
	if not id or not claimed[id] then return false end

	claimed[id] = nil

	return true
end

function Stuck.Hold(id: string?, release: () -> ())
	if id then
		held[id] = release
	end
end

function Stuck.Let(id: string?, release: () -> ())
	if id and held[id] == release then
		held[id] = nil
	end
end

function Stuck.GiveBack(pool, part: BasePart)
	if part.Parent then
		pool:ReturnPart(part)
		return
	end

	local index = table.find(pool.InUse, part)

	if index then
		table.remove(pool.InUse, index)
	end
end

function Stuck.Take(pool): BasePart
	local part = pool:GetPart()

	while not part.Parent do
		Stuck.GiveBack(pool, part)
		part = pool:GetPart()
	end

	return part
end

local function nearestBone(hit: Instance?, point: Vector3): Bone?
	if not hit or not hit:IsA("MeshPart") then return nil end

	local ok, skinned = pcall(function() return hit.HasSkinnedMesh end)
	local model = ok and skinned and hit:FindFirstAncestorWhichIsA("Model")
	if not model then return nil end

	local best, bestDistance = nil, math.huge

	for _, bone in model:GetDescendants() do
		if bone:IsA("Bone") then
			local distance = (bone.TransformedWorldCFrame.Position - point).Magnitude

			if distance < bestDistance then
				best, bestDistance = bone, distance
			end
		end
	end

	return best
end

function Stuck.Stick(pool, part: BasePart, frame: CFrame, result: RaycastResult, id: string?)
	if Stuck.Taken(id) then
		Stuck.GiveBack(pool, part)
		return
	end

	part.CFrame = frame

	local hit = result.Instance
	local bone = nearestBone(hit, result.Position)
	local weld, follow, gone
	local returned = false

	local release: () -> ()

	function release()
		if returned then return end
		returned = true

		Stuck.Let(id, release)

		if follow then
			follow:Disconnect()
		end

		if gone then
			gone:Disconnect()
		end

		if weld then
			weld:Destroy()
		end

		Stuck.GiveBack(pool, part)
	end

	Stuck.Hold(id, release)

	if bone then
		local offset = bone.TransformedWorldCFrame:ToObjectSpace(part.CFrame)

		follow = RunService.PreRender:Connect(function()
			if not bone:IsDescendantOf(workspace) then
				release()
				return
			end

			part.CFrame = bone.TransformedWorldCFrame * offset
		end)
	elseif hit and not hit.Anchored then
		part.Anchored = false
		part.Massless = true

		weld = Instance.new("WeldConstraint")
		weld.Part0 = hit
		weld.Part1 = part
		weld.Parent = part

		gone = hit.AncestryChanged:Connect(function()
			if not hit:IsDescendantOf(workspace) then
				release()
			end
		end)
	end

	task.delay(Config.Stick.Time, release)
end

return Stuck
