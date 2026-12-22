local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DoorTypes = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Doors/Types")

local Config = require("./Config")

local Registry = {}

local kinds: { DoorTypes.Kind }? = nil

local function gather(): { DoorTypes.Kind }
	local list: { DoorTypes.Kind } = {}
	local library: Instance = ReplicatedStorage

	for _, segment in Config.Library do
		library = library:WaitForChild(segment)
	end

	for _, module in library:GetChildren() do
		if not module:IsA("ModuleScript") then continue end

		local loaded, kind = pcall(require, module)

		if loaded then
			table.insert(list, kind)
		else
			warn(`[DoorService] Kind "{module.Name}" failed to load: {kind}`)
		end
	end

	return list
end

local function fits(kind: DoorTypes.Kind, model: Model): boolean
	if model.Name ~= kind.Model then return false end

	for _, name in kind.Has do
		if not model:FindFirstChild(name) then return false end
	end

	return true
end

function Registry.KindOf(model: Model): DoorTypes.Kind?
	local known = kinds or gather()
	kinds = known

	for _, kind in known do
		if fits(kind, model) then return kind end
	end

	return nil
end

return Registry
