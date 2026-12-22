--[[@
	**DoorHandler**: draws the map's doors swinging on this client (`DoorService` plans each swing on the server)
	- Only leaves in mid-swing cost anything; a door at rest is left to the server's pose
]]
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local DoorHandler = Jloader.CreateHandler({ Name = script.Name })

local Doors = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Doors")

local swinging: { [Instance]: Doors.Plan } = {}
local started = false

local function read(leaf: Instance)
	local plan = Doors.Read(leaf)

	if plan then
		swinging[leaf] = plan
	end
end

local function add(leaf: Instance)
	read(leaf)

	leaf:GetAttributeChangedSignal(Doors.Config.Attributes.Start):Connect(function()
		read(leaf)
	end)
end

local function step()
	local now = workspace:GetServerTimeNow()

	for leaf, plan in swinging do
		if not leaf.Parent then
			swinging[leaf] = nil
			continue
		end

		Doors.Pose(leaf, plan.Hinge, Doors.Angle(plan, now))

		if now >= plan.Start + plan.Seconds + Doors.Config.Settle then
			swinging[leaf] = nil
		end
	end
end

function DoorHandler:Load()
	if started then return end
	started = true

	local tag = Doors.Config.Tag

	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(leaf: Instance)
		swinging[leaf] = nil
	end)

	for _, leaf in CollectionService:GetTagged(tag) do
		add(leaf)
	end

	RunService.RenderStepped:Connect(step)
end

return DoorHandler
