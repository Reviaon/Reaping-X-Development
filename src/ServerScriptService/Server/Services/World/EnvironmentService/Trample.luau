local Players = game:GetService("Players")

local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Config = require("./Config")
local Grass = require("./Grass")

local Trample = {}

local Attributes = EnvironmentLibrary.Attributes
local Trampling = EnvironmentLibrary.Trample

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

	return EnvironmentLibrary.Feet(character)
end

local function crush(feet: Vector3, now: number)
	Grass.Each(feet, Trampling.Reach, function(tuft)
		if not EnvironmentLibrary.Over(tuft.Base, tuft.Turn, tuft.Size, feet) then return end

		local last = tuft.Part:GetAttribute(Attributes.Trampled)

		if type(last) ~= "number" or now - last >= Config.TrampleRefresh then
			tuft.Part:SetAttribute(Attributes.Trampled, now)
		end
	end)
end

function Trample.Run()
	Grass.Watch()

	while true do
		local live = find(Config.Live)

		if live and Grass.Any() then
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
