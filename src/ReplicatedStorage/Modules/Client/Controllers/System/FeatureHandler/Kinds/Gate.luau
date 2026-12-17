local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Gates = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Gates")

local Gate = {}

local plans: { [PVInstance]: Gates.Plan } = {}

local function read(target: Instance)
	if not target:IsA("PVInstance") then return end

	local plan = Gates.Read(target)
	plans[target] = plan

	if not plan then return end

	for _, part in Gates.Parts(target) do
		part.LocalTransparencyModifier = 0
	end
end

local function add(target: Instance)
	read(target)

	target:GetAttributeChangedSignal(Gates.Config.Attributes.Start):Connect(function()
		read(target)
	end)
end

local function step()
	if not next(plans) then return end

	local now = workspace:GetServerTimeNow()

	for target, plan in plans do
		if not target.Parent then
			plans[target] = nil
			continue
		end

		if now < plan.Start then continue end

		local pivot, fade = Gates.Pose(plan, now)

		target:PivotTo(pivot)

		for _, part in Gates.Parts(target) do
			part.LocalTransparencyModifier = fade
		end

		if now >= plan.Start + plan.Seconds + Gates.Config.Settle then
			plans[target] = nil
		end
	end
end

function Gate.Run()
	local tag = Gates.Config.Tag

	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(target: Instance)
		plans[target :: PVInstance] = nil
	end)

	for _, target in CollectionService:GetTagged(tag) do
		add(target)
	end

	RunService.RenderStepped:Connect(step)
end

return Gate
