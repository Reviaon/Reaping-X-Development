local RunService = game:GetService("RunService")

local Config = require("../Config")
local Pool = require("./Pool")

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

function Stuck.Stick(pool, part: BasePart, frame: CFrame, result: RaycastResult, id: string?, quiver: ((t: number) -> CFrame?)?)
	if Stuck.Taken(id) then
		Pool.GiveBack(pool, part)
		return
	end

	part.CFrame = frame

	local hit = result.Instance
	local bone = nearestBone(hit, result.Position)
	local weld: Weld?, follow, gone, shaking
	local struck = os.clock()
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

		if shaking then
			shaking:Disconnect()
		end

		if weld then
			weld:Destroy()
		end

		Pool.GiveBack(pool, part)
	end

	Stuck.Hold(id, release)

	local function shake(): CFrame
		local turn = if quiver then quiver(os.clock() - struck) else nil

		if not turn then
			quiver = nil
			return CFrame.identity
		end

		return turn
	end

	if bone then
		local offset = bone.TransformedWorldCFrame:ToObjectSpace(part.CFrame)

		follow = RunService.PreRender:Connect(function()
			if not bone:IsDescendantOf(workspace) then
				release()
				return
			end

			part.CFrame = bone.TransformedWorldCFrame * offset * shake()
		end)
	elseif hit and not hit.Anchored then
		part.Anchored = false
		part.Massless = true

		local seat = hit.CFrame:ToObjectSpace(frame)
		local held = Instance.new("Weld")
		held.C0 = seat
		held.Part0 = hit
		held.Part1 = part
		held.Parent = part
		weld = held

		shaking = RunService.PreRender:Connect(function()
			held.C0 = seat * shake()

			if not quiver and shaking then
				shaking:Disconnect()
			end
		end)

		gone = hit.AncestryChanged:Connect(function()
			if not hit:IsDescendantOf(workspace) then
				release()
			end
		end)
	else
		shaking = RunService.PreRender:Connect(function()
			part.CFrame = frame * shake()

			if not quiver and shaking then
				shaking:Disconnect()
			end
		end)
	end

	task.delay(Config.Stick.Time, release)
end

return Stuck
