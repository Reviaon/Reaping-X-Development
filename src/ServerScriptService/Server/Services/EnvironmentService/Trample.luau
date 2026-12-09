local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Config = require("./Config")

local Trample = {}

type Tuft = { Part: BasePart, Base: Vector3, Key: Vector3 }

local Attributes = EnvironmentLibrary.Attributes

local tufts: { [BasePart]: Tuft } = {}
local cells: { [Vector3]: { Tuft } } = {}

local function cellOf(x: number, z: number): Vector3
	return Vector3.new(math.floor(x / Config.TrampleCell), 0, math.floor(z / Config.TrampleCell))
end

local function add(part: Instance)
	if not part:IsA("BasePart") or tufts[part] or not part:IsDescendantOf(workspace) then return end

	local base = Vector3.new(part.Position.X, part.Position.Y - part.Size.Y / 2, part.Position.Z)
	local tuft: Tuft = { Part = part, Base = base, Key = cellOf(base.X, base.Z) }

	tufts[part] = tuft
	cells[tuft.Key] = cells[tuft.Key] or {}
	table.insert(cells[tuft.Key], tuft)
end

local function remove(part: Instance)
	local tuft = if part:IsA("BasePart") then tufts[part] else nil
	if not tuft then return end

	tufts[part :: BasePart] = nil

	local list = cells[tuft.Key]
	local index = list and table.find(list, tuft)

	if list and index then
		list[index] = list[#list]
		list[#list] = nil

		if #list == 0 then
			cells[tuft.Key] = nil
		end
	end
end

local function find(path: { string }): Instance?
	local found: Instance? = workspace

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function runner(character: Instance): (Vector3?)
	if not character:IsA("Model") then return nil end
	if Config.TramplePlayers and not Players:GetPlayerFromCharacter(character) then return nil end

	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then return nil end
	if humanoid.FloorMaterial == Enum.Material.Air then return nil end

	local velocity = root.AssemblyLinearVelocity
	if Vector3.new(velocity.X, 0, velocity.Z).Magnitude < Config.TrampleSpeed then return nil end

	return root.Position - Vector3.new(0, root.Size.Y / 2 + humanoid.HipHeight, 0)
end

local function crush(feet: Vector3, now: number)
	local radius = Config.TrampleRadius
	local span = math.ceil(radius / Config.TrampleCell)
	local centre = cellOf(feet.X, feet.Z)

	for dx = -span, span do
		for dz = -span, span do
			for _, tuft in cells[centre + Vector3.new(dx, 0, dz)] or {} do
				local ox, oz = tuft.Base.X - feet.X, tuft.Base.Z - feet.Z

				if ox * ox + oz * oz <= radius * radius and math.abs(tuft.Base.Y - feet.Y) <= Config.TrampleHeight then
					local last = tuft.Part:GetAttribute(Attributes.Trampled)

					if type(last) ~= "number" or now - last >= Config.TrampleRefresh then
						tuft.Part:SetAttribute(Attributes.Trampled, now)
					end
				end
			end
		end
	end
end

function Trample.Run()
	CollectionService:GetInstanceAddedSignal(Config.TrampleTag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Config.TrampleTag):Connect(remove)

	for _, part in CollectionService:GetTagged(Config.TrampleTag) do
		add(part)
	end

	while true do
		local live = find(Config.Live)

		if live and next(cells) then
			local now = workspace:GetServerTimeNow()

			for _, character in live:GetChildren() do
				local feet = runner(character)

				if feet then
					crush(feet, now)
				end
			end
		end

		task.wait(Config.TramplePoll)
	end
end

return Trample
