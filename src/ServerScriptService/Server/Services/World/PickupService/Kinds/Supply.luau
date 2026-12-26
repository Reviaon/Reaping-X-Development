--[[@
	**Supply**: one of anything in `Libraries/SupplyLibrary` (a stick, a rock)
	- It lies in one of its looks (`Storage.Models.Supplies/<Supply>`), or as it is held if it has none
	- **Detail:** `Used` for one that was thrown, which lies as the one that left the hand
	- Taking it adds one to that player's stack (`SupplyService`)
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local SupplyRules = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/SupplyRules")
local WeaponModelService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/WeaponModelService")

local Types = require("../Types")

local Supply = {}

local random = Random.new()

local function look(item: string): BasePart?
	local found: Instance? = ReplicatedStorage

	for _, segment in SupplyRules.Config.Models do
		found = found and found:FindFirstChild(segment)
	end

	local folder = found and found:FindFirstChild(item)
	local looks = if folder then folder:GetChildren() else {}
	local picked = if #looks > 0 then looks[random:NextInteger(1, #looks)] else nil

	return if picked and picked:IsA("BasePart") then picked:Clone() else nil
end

function Supply.Items(): { string }
	return SupplyRules.Names()
end

function Supply.Make(item: string, details: Types.Details): Types.Made?
	if not SupplyRules.Entry(item) then return nil end

	local piece = if details[SupplyRules.Config.Used] then nil else look(item)
	local instance = piece or (WeaponModelService.Build(item))
	if not instance then return nil end

	return {
		Instance = instance,
		Label = SupplyRules.Label(item),

		Give = function(player: Player): boolean
			return Jloader.GetService("SupplyService"):Give(player, item)
		end,
	}
end

return Supply
