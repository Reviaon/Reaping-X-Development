local RunService = game:GetService("RunService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local Opening = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Opening")

local Config = require("./Config")
local Types = require("./Types")

local Riders = {}

local riders: { [Player]: Types.Rider } = {}
local stepping: RBXScriptConnection? = nil

local function step()
	local now = workspace:GetServerTimeNow()

	for _, rider in riders do
		if not rider.Root.Anchored then
			rider.Root.Anchored = true
		end

		rider.Root.CFrame = Opening.StandAt(rider.Rest, Opening.ReadPlan(rider.Room), now, rider.Height)
	end
end

function Riders.Problem(player: Player, bodyLater: boolean?): string?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")

	if character and Jloader.GlobalFunctions.CharacterService.MorphOf(character) then
		return `{player.Name} is morphed`
	elseif bodyLater then
		return nil
	elseif not character or not character:IsDescendantOf(workspace) or not humanoid or humanoid.Health <= 0
		or not character:FindFirstChild("HumanoidRootPart") then
		return `{player.Name} has no living body`
	end

	return nil
end

function Riders.Of(player: Player): Types.Rider?
	return riders[player]
end

function Riders.Release(rider: Types.Rider)
	local player = rider.Player
	if riders[player] ~= rider then return end

	riders[player] = nil

	for _, connection in rider.Connections do
		connection:Disconnect()
	end

	if rider.Room:GetAttribute(Opening.Config.Attributes.Rider) == player.UserId then
		rider.Room:SetAttribute(Opening.Config.Attributes.Rider, nil)
	end

	if not next(riders) and stepping then
		stepping:Disconnect()
		stepping = nil
	end

	if not rider.Character:IsDescendantOf(workspace) then return end

	Jloader.GlobalFunctions.StatusService:RemoveStatus(rider.Character, Opening.Config.Status, Config.Source)
	rider.Root.Anchored = false

	if player.Parent and rider.Root:CanSetNetworkOwnership() then
		rider.Root:SetNetworkOwner(player)
	end
end

function Riders.Seat(seat: Types.Seat, current: () -> boolean): Types.Rider?
	local player = seat.Player

	while Riders.Problem(player) do
		if not current() or not player.Parent or Riders.Problem(player, true) then return nil end

		task.wait(0.1)
	end

	local character = player.Character :: Model
	local humanoid = character:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local back = character:GetPivot()

	pcall(player.RequestStreamAroundAsync, player, seat.Rest.Stand.Position, Config.StreamTimeout)

	if not current() or player.Character ~= character or Riders.Problem(player) then return nil end

	local rider: Types.Rider = {
		Player = player,
		Room = seat.Room,
		Rest = seat.Rest,
		Raised = seat.Raised,
		Character = character,
		Root = root,
		Height = Jloader.GlobalFunctions.CharacterService.RootHeight(character),
		Back = back,
		Connections = {},
	}

	riders[player] = rider

	table.insert(rider.Connections, humanoid.Died:Connect(function()
		Riders.Release(rider)
	end))
	table.insert(rider.Connections, character.AncestryChanged:Connect(function()
		if not character:IsDescendantOf(workspace) then
			Riders.Release(rider)
		end
	end))

	Jloader.GlobalFunctions.StatusService:SetStatus(character, Opening.Config.Status, true, nil, Config.Source)

	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	root.Anchored = true
	seat.Room:SetAttribute(Opening.Config.Attributes.Rider, player.UserId)

	stepping = stepping or RunService.Heartbeat:Connect(step)
	step()

	return rider
end

return Riders
