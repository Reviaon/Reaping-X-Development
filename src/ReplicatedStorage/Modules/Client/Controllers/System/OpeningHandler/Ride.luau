local Players = game:GetService("Players")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local Opening = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Opening")

local Types = require("./Types")

local Ride = {}

local aboard: Instance? = nil
local leftBefore = math.huge

local function stand(character: Model, entry: Types.Entry, now: number)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not entry.Rest or not root or not root:IsA("BasePart") then return end

	local height = Jloader.GlobalFunctions.CharacterService.RootHeight(character)

	root.CFrame = Opening.StandAt(entry.Rest, entry.Plan, now, height)
end

local function face(entry: Types.Entry)
	local camera = workspace.CurrentCamera

	if camera and entry.Rest then
		camera.CFrame = CFrame.lookAlong(camera.CFrame.Position, entry.Rest.Stand.LookVector)
	end
end

local function turnBack(entry: Types.Entry, left: number)
	local camera = workspace.CurrentCamera
	local from, rim = math.min(leftBefore, Opening.Config.Face), Opening.Config.Rim
	leftBefore = left

	if not camera or not entry.Rest or (left >= from and left > rim) then return end

	local share = if left <= rim then 1 else (from - left) / (from - rim)
	local pitch, yaw = camera.CFrame:ToOrientation()
	local wantedPitch, wantedYaw = entry.Rest.Stand:ToOrientation()
	local turn = (wantedYaw - yaw + math.pi) % (math.pi * 2) - math.pi

	camera.CFrame = CFrame.new(camera.CFrame.Position)
		* CFrame.fromOrientation(math.lerp(pitch, wantedPitch, share), yaw + turn * share, 0)
end

function Ride.Step(entries: Types.Entries, now: number)
	local me = Players.LocalPlayer
	local mine: Instance? = nil

	for room, entry in entries do
		local id = room:GetAttribute(Opening.Config.Attributes.Rider)
		local player = if typeof(id) == "number" then Players:GetPlayerByUserId(id) else nil
		local character = player and player.Character
		if not character or not character:GetAttribute(Opening.Config.Status) then continue end

		stand(character, entry, now)

		if player == me then
			mine = room

			local humanoid = character:FindFirstChildOfClass("Humanoid")

			if humanoid then
				humanoid:Move(Vector3.zero)
			end
		end
	end

	local entry = mine and entries[mine]
	local left = if entry and entry.Rest then Opening.Left(entry.Rest, entry.Plan, now) else 0

	local reveal = Opening.Config.Reveal
	local plan = entry and entry.Plan
	local revealed = plan ~= nil and plan.Start > 0 and now >= plan.Start + Opening.Length(plan) + reveal.Delay

	if entry and mine ~= aboard then
		face(entry)
		leftBefore = left
	elseif entry and not revealed then
		turnBack(entry, left)
	end

	aboard = mine
	Jloader.GetHandler("WaterHandler"):HideSurface(Opening.Config.Status, entry ~= nil and left > Opening.Config.Rim)
	Jloader.GetHandler("CameraHandler"):HoldFirstPerson(Opening.Config.Status, mine ~= nil and not revealed, if revealed then reveal else nil)
end

return Ride
