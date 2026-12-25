local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local RagdollR6 = require("@game/ReplicatedStorage/Libraries/RagdollR6")
local Rig = require("@game/ReplicatedStorage/Libraries/RagdollR6/Rig")
local Simulator = require("@game/ReplicatedStorage/Libraries/RagdollR6/Simulator")
local StatusService = require("../Character/StatusService")
local Water = require("../World/Water")

local RagdollService = {}

RagdollService.Settings = {
	Status = "IsRagdolled", --@ Status the ragdoll rides on; every system reads this, never the attributes below
	Profile = "Soft", --@ RagdollR6 profile a rig starts on: Soft (muscles) or Hard (limits only)
	Replication = "Stream", --@ How observers see a ragdoll: Stream (the simulator's pose, buffered) or Native (physics replication)
	EnabledAttribute = "RagdollEnabled", --@ RagdollR6's switch, driven from Status
	GravityAttribute = "RagdollGravityScale", --@ RagdollR6's airborne gravity share; set per ragdoll, cleared when it ends
	IdentityAttributes = { "RagdollId", "RagdollReady" }, --@ Cleared on a copied rig so it gets its own stream id
	Float = { --@ A ragdoll landing in water plunges, is slowed, and floats back up to lie at the surface instead of sinking to the bed
		Buoyancy = 1.2, --@ Times gravity a fully submerged part is pushed up with; over 1 floats (1.6 threw a dropped body 3.7 studs out of the water)
		Band = 1, --@ Studs of depth over which a part goes from dry to fully submerged
		Drag = 10, --@ Share of a submerged part's speed the water takes away each second; a 32-stud drop plunges about 5 studs
		Slack = 1, --@ Studs past a water part's sides the torso still counts as in it
	},
	Soak = { --@ A body that has fallen hard folds up where it lands (`Soak`), instead of springing back off its own stiff legs
		Time = 0.4, --@ Seconds after the landing,
		Rise = 2, --@ and the most studs/s any limb goes up at in them
	},
}

local rigs = setmetatable({}, { __mode = "k" })
local soaked: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

local function float(_model: Model, parts: { BasePart }, torso: BasePart, dt: number)
	local settings = RagdollService.Settings.Float
	local surface = Water.At(torso.Position, settings.Slack)
	if not surface then return end

	for _, part in parts do
		if not part.Parent or part.Anchored then continue end

		local share = math.clamp((surface - part.Position.Y) / settings.Band + 0.5, 0, 1)
		if share <= 0 then continue end

		local velocity = part:GetVelocityAtPosition(part.Position)
		local change = Vector3.yAxis * (workspace.Gravity * settings.Buoyancy * share * dt) - velocity * math.min(settings.Drag * share * dt, 1)

		part:ApplyImpulseAtPosition(change * part:GetMass(), part.Position)
	end
end

local function soak(model: Model, parts: { BasePart })
	local till = soaked[model]
	if not till then return end

	if os.clock() > till then
		soaked[model] = nil
		return
	end

	for _, part in parts do
		if not part.Parent or part.Anchored or part.AssemblyRootPart ~= part then continue end

		local over = part.AssemblyLinearVelocity.Y - RagdollService.Settings.Soak.Rise

		if over > 0 then
			part:ApplyImpulse(Vector3.yAxis * (-over * part.AssemblyMass))
		end
	end
end

Simulator.onForces = function(model: Model, parts: { BasePart }, torso: BasePart, dt: number)
	float(model, parts, torso, dt)
	soak(model, parts)
end

local function isAlive(character: Model): boolean
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

local function follow(character: Model)
	local settings = RagdollService.Settings

	character:GetAttributeChangedSignal(settings.Status):Connect(function()
		local ragdolled = character:GetAttribute(settings.Status) == true

		if not ragdolled then
			character:SetAttribute(settings.GravityAttribute, nil)
		end

		if not ragdolled and not isAlive(character) then return end

		character:SetAttribute(settings.EnabledAttribute, ragdolled)
	end)
end

function RagdollService.Start()
	RagdollR6.Start({
		autoPlayers = false,
		ragdollOnDeath = true,
		replication = RagdollService.Settings.Replication,
	})
end

function RagdollService.Setup(character: Model): boolean
	if not RunService:IsServer() then return false end
	if rigs[character] then return true end
	if not RagdollR6.IsR6(character) then return false end

	RagdollService.Start()

	if not RagdollR6.Setup(character, RagdollService.Settings.Profile) then return false end

	rigs[character] = true
	follow(character)

	return true
end

function RagdollService.Adopt(copy: Model): boolean
	for _, attribute in RagdollService.Settings.IdentityAttributes do
		copy:SetAttribute(attribute, nil)
	end

	CollectionService:RemoveTag(copy, Rig.TAG)

	return RagdollService.Setup(copy)
end

--@ gravity is the share of gravity the body falls with while airborne; nil keeps the profile's own.
function RagdollService.Ragdoll(character: Model, duration: number, gravity: number?)
	if not RunService:IsServer() then return nil end
	if not RagdollService.Setup(character) then return nil end

	character:SetAttribute(RagdollService.Settings.GravityAttribute, gravity)

	local handle = StatusService:ApplyStatus(character, RagdollService.Settings.Status, true, duration)
	character:SetAttribute(RagdollService.Settings.EnabledAttribute, true)

	return handle
end

--@ Only where the body is simulated: its owner's client, or the server for an NPC.
function RagdollService.Soak(character: Model)
	soaked[character] = os.clock() + RagdollService.Settings.Soak.Time
end

local function tumble(velocity: Vector3, spin: number?): Vector3?
	local horizontal = Vector3.new(velocity.X, 0, velocity.Z)
	if typeof(spin) ~= "number" or spin == 0 or horizontal.Magnitude < 1e-3 then return nil end

	return Vector3.yAxis:Cross(horizontal.Unit) * math.rad(spin)
end

function RagdollService.Launch(character: Model, velocity: Vector3, spin: number?): boolean
	if not isAlive(character) then return false end

	if RunService:IsClient() and character:GetAttribute(RagdollService.Settings.EnabledAttribute) == true then
		local rig = Rig.get(character)

		if rig then
			Simulator.set(rig, true)
		end
	end

	if RagdollR6.Fling(character, velocity, nil, tumble(velocity, spin)) then return true end

	for _, part in character:GetChildren() do
		if part:IsA("BasePart") and not part.Anchored then
			part.AssemblyLinearVelocity = velocity
		end
	end

	return true
end

function RagdollService.Sever(character: Model, limb: BasePart)
	local folder = character:FindFirstChild(Rig.FOLDER)

	for _, item in folder and folder:GetChildren() or {} do
		local attached = false

		if item:IsA("Constraint") then
			attached = (item.Attachment0 ~= nil and item.Attachment0.Parent == limb) or (item.Attachment1 ~= nil and item.Attachment1.Parent == limb)
		elseif item:IsA("NoCollisionConstraint") then
			attached = item.Part0 == limb or item.Part1 == limb
		end

		if attached then
			item:Destroy()
		end
	end

	for _, joint in character:GetDescendants() do
		if joint:IsA("Motor6D") and joint.Part1 == limb then
			joint:Destroy()
		end
	end
end

function RagdollService.IsRagdolled(character: Model): boolean
	return character:GetAttribute(RagdollService.Settings.Status) == true
end

return RagdollService
