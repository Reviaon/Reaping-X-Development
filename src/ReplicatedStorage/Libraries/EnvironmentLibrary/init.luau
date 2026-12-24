local Attributes = require("@self/Attributes")
local Flight = require("@self/Flight")
local Times = require("@self/Times")
local Trample = require("@self/Trample")
local Types = require("@self/Types")

local EnvironmentLibrary = {
	Attributes = Attributes,
	Flight = Flight,
	Times = Times,
	Trample = Trample,
}

function EnvironmentLibrary.Over(base: Vector3, turn: CFrame, size: Vector3, feet: Vector3): boolean
	local spot = (CFrame.new(base) * turn):PointToObjectSpace(feet)
	local share = Trample.Footprint

	return math.abs(spot.X) <= size.X / 2 * share
		and math.abs(spot.Z) <= size.Z / 2 * share
		and math.abs(spot.Y) <= Trample.Height
end

function EnvironmentLibrary.Feet(character: Instance): Vector3?
	if not character:IsA("Model") then return nil end

	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then return nil end
	if humanoid.FloorMaterial == Enum.Material.Air then return nil end

	local velocity = root.AssemblyLinearVelocity
	if Vector3.new(velocity.X, 0, velocity.Z).Magnitude < Trample.Speed then return nil end

	return root.Position - Vector3.new(0, root.Size.Y / 2 + humanoid.HipHeight, 0)
end

local function entry(kind: string, name: string?): any
	local folder = script:FindFirstChild(kind)
	local module = folder and name and folder:FindFirstChild(name)
	if not module or not module:IsA("ModuleScript") then return nil end

	return require(module) :: any
end

local function names(kind: string): { string }
	local folder = script:FindFirstChild(kind)
	local list = {}

	for _, module in if folder then folder:GetChildren() else {} do
		if module:IsA("ModuleScript") then
			table.insert(list, module.Name)
		end
	end

	table.sort(list)

	return list
end

function EnvironmentLibrary.Arena(name: string?): Types.Arena?
	return entry("Arenas", name)
end

function EnvironmentLibrary.Zone(name: string?): Types.Zone?
	return entry("Zones", name)
end

function EnvironmentLibrary.Weather(name: string?): Types.Weather?
	return entry("Weathers", name)
end

function EnvironmentLibrary.Overlay(name: string?): Types.Overlay?
	return entry("Overlays", name)
end

function EnvironmentLibrary.Swarm(name: string?): Types.Swarm?
	return entry("Swarms", name)
end

function EnvironmentLibrary.Wildlife(name: string?): Types.Wildlife?
	return entry("Wildlife", name)
end

function EnvironmentLibrary.Carried(name: string?): Types.Carried?
	return entry("Carried", name)
end

function EnvironmentLibrary.Disaster(name: string?): Types.Disaster?
	return entry("Disasters", name)
end

function EnvironmentLibrary.CarriedKinds(): { string }
	return names("Carried")
end

function EnvironmentLibrary.Weathers(): { string }
	return names("Weathers")
end

function EnvironmentLibrary.Disasters(): { string }
	return names("Disasters")
end

function EnvironmentLibrary.Arenas(): { string }
	return names("Arenas")
end

function EnvironmentLibrary.Zones(): { string }
	return names("Zones")
end

function EnvironmentLibrary.At<T>(value: Types.Timed<T>?, time: string?): T?
	if type(value) == "table" and (value :: any)[1] == nil then
		return if time then (value :: any)[time] else nil
	end

	return value :: any
end

return EnvironmentLibrary
