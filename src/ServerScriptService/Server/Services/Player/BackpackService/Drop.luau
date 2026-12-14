local CollectionService = game:GetService("CollectionService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local GearService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/GearService")

local Config = require("./Config")
local Wear = require("./Wear")

local Drop = {}

local function find(path: { string }): Instance?
	local found: Instance? = workspace

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

function Drop.Off(player: Player, character: Model, arena: string?): Model?
	local worn = Wear.Worn(character)
	local folder = find(Config.Dropped.Folder)
	if not worn or not folder then return nil end

	local settings = Config.Dropped
	local torso = character:FindFirstChild("Torso")
	local back = if torso and torso:IsA("BasePart") then -torso.CFrame.LookVector else Vector3.zero
	local random = Random.new()

	local dropped = Instance.new("Model")
	dropped.Name = settings.Name
	dropped:SetAttribute(settings.Owner, player.UserId)
	dropped:SetAttribute(settings.Arena, arena)
	dropped:SetAttribute(settings.DroppedAt, workspace:GetServerTimeNow())
	dropped:SetAttribute(Config.NameAttribute, worn:GetAttribute(Config.NameAttribute))

	local parts = {}

	for _, piece in worn:GetChildren() do
		if not piece:IsA("BasePart") then continue end

		local joint = piece:FindFirstChild(GearService.Config.Joint)

		if joint then
			joint:Destroy()
		end

		piece.CanCollide = true
		piece.CanQuery = true
		piece.CanTouch = false
		piece.Massless = false
		piece.Parent = dropped
		table.insert(parts, piece)
	end

	worn:Destroy()

	if #parts == 0 then
		dropped:Destroy()
		return nil
	end

	dropped.PrimaryPart = parts[1]
	Jloader.GetService("CollisionService").Assign(dropped, settings.Group)
	CollectionService:AddTag(dropped, settings.Tag)
	dropped.Parent = folder

	local velocity = back * settings.Toss + Vector3.yAxis * settings.Lift
	local spin = Vector3.new(random:NextNumber(-1, 1), random:NextNumber(-1, 1), random:NextNumber(-1, 1)) * settings.Spin

	for _, part in parts do
		part:SetNetworkOwner(nil)
		part.AssemblyLinearVelocity = velocity
		part.AssemblyAngularVelocity = spin
	end

	return dropped
end

return Drop
