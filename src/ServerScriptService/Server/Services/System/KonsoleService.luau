local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))
local KonsoleService = Jloader.CreateService({ Name = script.Name })

local Players = game:GetService("Players")

local Konsole = require(ReplicatedStorage:WaitForChild("Utilities"):WaitForChild("Konsole"))

local Libraries = ReplicatedStorage:WaitForChild("Libraries")

local WeaponsLibrary = Libraries:WaitForChild("WeaponsLibrary")
local MorphLibrary = Libraries:WaitForChild("MorphLibrary")
local WeaponTiers = require(Libraries:WaitForChild("TierLibrary"):WaitForChild("WeaponTiers"))

local CombatConfig = require("@game/ReplicatedStorage/Modules/Client/Controllers/Character/CombatHandler/Config")
local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")
local FallLibrary = require("@game/ReplicatedStorage/Libraries/CharacterLibrary/FallLibrary")
local SupplyRules = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Character/SupplyRules")
local Glass = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Glass")

local ServerStorage = game:GetService("ServerStorage")
local NPCs = ServerStorage:WaitForChild("NPCs")

KonsoleService.Settings = {
	--@ Rank a command must clear. 100 matches the built-in kick/ban ceiling.
	CommandRank = 100,

	--@ Name = userId. Both must match; a rename locks that entry out until updated.
	Whitelist = {
		Sizzorsx = 384350386,
		PumpYaK = 356936987,
		Alphirex = 45866635,
		bytemelo = 4964146133,
		bigbossray2 = 807568274
	},

	--@ Re-giving a held weapon replaces it; a weapon is an identity, not a stack.
	ReplaceExisting = true,

	--@ Studs in front of the caller a spawned NPC lands.
	SpawnDistance = 8,

	--@ Most NPCs one command may spawn at once.
	MaxSpawnCount = 25,

	--@ Studs in front of the caller a forced mob lands, and between mobs spawned together.
	MobSpawnDistance = 24,
	MobSpacing = 8,

	--@ Studs in front of the caller a pickup lands.
	PickupDistance = 5,

	--@ The case `spawn <weapon>` drops, holding that weapon.
	WeaponCase = "Weapon",

	--@ `bordertest`: a shell this many studs round, with the caller `Inside` studs from its wall, facing it.
	CarrierTest = { Target = "Dummy", Ahead = 9, Stand = 0.5, Settle = 3 }, --@ `carrier`: what dies for it, studs ahead of you, and the seconds it stands and lies before the carrier is sent
	BorderTest = {
		Radius = 40,
		Inside = 12,
		Target = "Dummy", --@ NPC put inside for thrown weapons to ricochet at
		Weapon = "Spear", --@ Given to throw at the shell
		Shrink = 15, --@ Radius `bordertest shrink` closes to
		Seconds = 8, --@ How long it takes
		Pulses = 5, --@ How many `bordertest pulse` plays
	},

	--@ `archer`: a bow Dummy ahead of the caller, facing them.
	ArcherTest = {
		Target = "Dummy",
		Ahead = 60, --@ Studs away it stands, or as far as there is a clear line
		Least = 15, --@ Nearest worth standing at
		Margin = 4, --@ Studs short of whatever cuts the line it stands
		Apart = 6, --@ Studs between several
		Stagger = 0.9, --@ Seconds between their first draws, so their arrows don't all pass at once
		Most = 5,
	},

	--@ `fire`: a burning campfire ahead of the caller.
	FireTest = {
		Placeable = "Campfire",
		Ahead = 6, --@ Studs away it is put down
	},

	FallTest = { Studs = 30, Most = 200, Head = 3 }, --@ `fall`: studs the caller is dropped when none are given, the most, and the open air wanted over their head

	CourseTest = { Folder = "Courses", First = "Parkour", At = Vector3.new(0, 1500, 0), Stand = 4 }, --@ `course`: the ServerStorage folder of courses, the one given when none is named, where it is put, clear over any arena, and studs over its `PrimaryPart` you are put

	NoiseTest = { Kind = "Voice", Loudness = 60, Seconds = 3, Every = 0.3 }, --@ `noise`: the kind, percent of full loudness and seconds it lasts when none are given, and seconds between renewals

	--@ `glass`: breaks the nearest unbroken pane in front of the caller.
	GlassTest = {
		Reach = 80, --@ Studs looked for a pane
		Speed = 45, --@ Studs a second of the hit, along the caller's view (a thrown weapon's)
		Weapon = "Spear", --@ Whose flight `glass shoot` sends along the caller's view
	},
}

local function weaponNames()
	local names = {}

	for _, module in WeaponsLibrary:GetDescendants() do
		if module:IsA("ModuleScript") then
			table.insert(names, module.Name)
		end
	end

	table.sort(names)
	return names
end

local function morphNames()
	local names = {}

	for _, module in MorphLibrary:GetChildren() do
		if module:IsA("ModuleScript") then
			table.insert(names, module.Name)
		end
	end

	table.sort(names)
	table.insert(names, "off")
	return names
end

local function soundPaths()
	local paths = Jloader.GlobalFunctions.SoundService:Paths()
	table.insert(paths, "stop")
	return paths
end

local function resolve(query, names)
	if type(query) ~= "string" or query == "" then
		return nil, "nothing named"
	end

	for _, name in ipairs(names) do
		if name == query then
			return name
		end
	end

	local wanted = string.lower(query)
	local matches = {}

	for _, name in ipairs(names) do
		local lowered = string.lower(name)

		if lowered == wanted then
			return name
		end

		if string.sub(lowered, 1, #wanted) == wanted then
			table.insert(matches, name)
		end
	end

	if #matches == 1 then
		return matches[1]
	end

	if #matches > 1 then
		return nil, ("'%s' could be %s"):format(query, table.concat(matches, ", "))
	end

	return nil, ("'%s' is not one of: %s"):format(query, table.concat(names, ", "))
end

local function tokenise(text)
	local tokens = {}
	local index = 1

	while index <= #text do
		local character = string.sub(text, index, index)

		if character == " " then
			index += 1

		elseif character == '"' then
			local closing = string.find(text, '"', index + 1, true)

			if closing then
				table.insert(tokens, string.sub(text, index + 1, closing - 1))
				index = closing + 1
			else
				table.insert(tokens, string.sub(text, index + 1))
				break
			end
		else
			local space = string.find(text, " ", index, true) or (#text + 1)
			table.insert(tokens, string.sub(text, index, space - 1))
			index = space
		end
	end

	return tokens
end

local function argumentsOf(context)
	local tokens = tokenise(type(context.text) == "string" and context.text or "")
	table.remove(tokens, 1)
	return tokens
end

local function playerNamed(token)
	if type(token) ~= "string" or token == "" then
		return nil
	end

	local wanted = string.lower(token)

	for _, player in ipairs(Players:GetPlayers()) do
		if string.lower(player.Name) == wanted or string.lower(player.DisplayName) == wanted then
			return player
		end
	end

	return nil
end

local function targetOf(context, tokens)
	local last = tokens[#tokens]

	if type(last) == "string" and string.lower(last) == "me" then
		local rest = table.clone(tokens)
		table.remove(rest)
		return context.entity, rest
	end

	if #tokens > 1 then
		local named = playerNamed(last)

		if named then
			local rest = table.clone(tokens)
			table.remove(rest)
			return named, rest
		end
	end

	return context.entity, tokens
end

local allowed = {}

local warned = {}

local function playerOf(entity)
	if typeof(entity) == "Instance" and entity:IsA("Player") then
		return entity
	end

	local id = tonumber(entity)
	return id and Players:GetPlayerByUserId(id) or nil
end

function KonsoleService.Allows(entity)
	local player = playerOf(entity)
	if not player then
		return false
	end

	local expected = allowed[string.lower(player.Name)]
	if not expected then
		return false
	end

	if player.UserId ~= expected then
		if not warned[player.UserId] then
			warned[player.UserId] = true
			warn(("KonsoleService: '%s' is whitelisted as %d and this one is %d, so no commands. Either "
				.. "they renamed and the list needs updating, or this is somebody else wearing the name.")
				:format(player.Name, expected, player.UserId))
		end

		return false
	end

	return true
end

local function buildWeaponTool(weaponName, tier)
	return Jloader.GlobalFunctions.ServerController.CharacterProfile.BuildWeaponTool(weaponName, tier)
end

--@ A tier named anywhere among the tokens, and the tokens without it.
local function tierOf(tokens)
	for index, token in ipairs(tokens) do
		for _, tier in ipairs(WeaponTiers.Order) do
			if string.lower(token) == string.lower(tier) then
				local rest = table.clone(tokens)
				table.remove(rest, index)
				return tier, rest
			end
		end
	end

	return nil, tokens
end

local function riggedWeaponNames()
	local names = {}

	for _, name in weaponNames() do
		local module = WeaponsLibrary:FindFirstChild(name, true)
		local ok, data = pcall(require, module)

		if ok and type(data) == "table" and data.Rig ~= nil then
			table.insert(names, name)
		end
	end

	return names
end

local function giveTool(target, backpack, weapon, tier)
	if SupplyRules.Entry(weapon) then
		if not Jloader.GetService("SupplyService"):Give(target, weapon) then
			return nil, `{target.Name} can't carry another {weapon}`
		end

		return SupplyRules.Tool(target, weapon)
	end

	if KonsoleService.Settings.ReplaceExisting then
		for _, place in { backpack, target.Character } do
			local existing = place and place:FindFirstChild(weapon)

			if existing and existing:IsA("Tool") then
				existing:Destroy()
			end
		end
	end

	local tool, problem = buildWeaponTool(weapon, tier)

	if not tool then
		return nil, problem
	end

	tool.Parent = backpack
	return tool
end

local Implementations = {}

function Implementations.giveWeaponServer(context)
	local tokens = argumentsOf(context)
	local target, rest = targetOf(context, tokens)

	if not target then
		return context.err("no-target", "nobody to give it to")
	end

	local tier
	tier, rest = tierOf(rest)

	local weapon, why = resolve(table.concat(rest, " "), weaponNames())

	if not weapon then
		return context.err("unknown-weapon", why)
	end

	local backpack = target:FindFirstChildOfClass("Backpack")

	if not backpack then
		return context.err("no-backpack", ("%s has no backpack yet"):format(target.Name))
	end

	local tool, problem = giveTool(target, backpack, weapon, tier)

	if not tool then
		return context.err("no-handle", problem)
	end

	local given = Jloader.GlobalFunctions.WeaponModelService.Label(weapon, Jloader.GlobalFunctions.ServerController.CharacterProfile.ResolveTier(weapon, tier))

	if target == context.entity then
		return context.reply(("%s is in your backpack"):format(given))
	end

	return context.reply(("gave %s to %s"):format(given, target.Name))
end

function Implementations.soundServer(context)
	local character = context.entity.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")

	if not root then
		return context.err("no-character", "you have no body to play it on")
	end

	local Sounds = Jloader.GlobalFunctions.SoundService
	local query = table.concat(argumentsOf(context), " ")

	if string.lower(query) == "stop" then
		local playing = #Sounds:Find(nil, root)
		Sounds:StopAll(root)
		return context.reply(("stopped %d sound(s)"):format(playing))
	end

	local path, why = resolve(query, Sounds:Paths())

	if not path then
		return context.err("unknown-sound", why)
	end

	Sounds:Play(path, { Parent = root })
	return context.reply(("playing %s"):format(path))
end

function Implementations.giveAllServer(context)
	local tier, rest = tierOf(argumentsOf(context))
	local target = context.entity

	if #rest > 1 then
		return context.err("bad-arguments", "expected at most a tier and a player")
	end

	if #rest == 1 and string.lower(rest[1]) ~= "me" then
		target = playerNamed(rest[1])

		if not target then
			return context.err("no-target", ("'%s' is not a tier or a player here"):format(rest[1]))
		end
	end

	local backpack = target:FindFirstChildOfClass("Backpack")

	if not backpack then
		return context.err("no-backpack", ("%s has no backpack yet"):format(target.Name))
	end

	local given = {}

	for _, weapon in riggedWeaponNames() do
		local tool, problem = giveTool(target, backpack, weapon, tier)

		if not tool then
			return context.err("no-handle", problem)
		end

		table.insert(given, weapon)
	end

	local summary = ("%s%s"):format(tier and tier .. " " or "", table.concat(given, ", "))

	if target == context.entity then
		return context.reply(("%s in your backpack"):format(summary))
	end

	return context.reply(("gave %s to %s"):format(summary, target.Name))
end

function Implementations.pickupServer(context)
	local PickupService = Jloader.GetService("PickupService")
	local character = context.entity.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")

	if not root then
		return context.err("no-character", "you have no body to drop it in front of")
	end

	local tier, rest = tierOf(argumentsOf(context))
	local kind, why = resolve(table.remove(rest, 1), PickupService:Kinds())

	if not kind then
		return context.err("unknown-kind", why)
	end

	local item
	item, why = resolve(table.concat(rest, " "), PickupService:Items(kind))

	if not item then
		return context.err("unknown-item", why)
	end

	local ahead = root.Position + root.CFrame.LookVector * KonsoleService.Settings.PickupDistance
	local details = if tier then { [WeaponTiers.Attribute] = tier } else nil

	if not PickupService:Drop(kind, item, ahead, details) then
		return context.err("no-ground", "nothing there for it to lie on")
	end

	return context.reply(("%s is on the ground in front of you"):format(item))
end

function Implementations.clearWeaponsServer(context)
	local tokens = argumentsOf(context)
	local target = targetOf(context, tokens)

	if not target then
		return context.err("no-target", "nobody to take them from")
	end

	local removed = 0

	for _, place in { target:FindFirstChildOfClass("Backpack"), target.Character } do
		if place then
			for _, child in place:GetChildren() do
				if child:IsA("Tool") then
					child:Destroy()
					removed += 1
				end
			end
		end
	end

	if removed == 0 then
		return context.reply(("%s had nothing to take"):format(
			target == context.entity and "you" or target.Name))
	end

	return context.reply(("took %d %s off %s"):format(
		removed,
		removed == 1 and "weapon" or "weapons",
		target == context.entity and "you" or target.Name))
end

local SPAWNED_ATTRIBUTE = "KonsoleSpawned"

local function npcNames()
	local names = {}

	for _, model in NPCs:GetChildren() do
		if model:IsA("Model") then
			table.insert(names, model.Name)
		end
	end

	table.sort(names)
	return names
end

local function spawnNames()
	local PickupService = Jloader.GetService("PickupService")
	local names = {}

	for _, list in { PickupService:Items("Case"), npcNames(), PickupService:Items("Weapon"), WeaponTiers.Order } do
		for _, name in list do
			table.insert(names, name)
		end
	end

	return names
end

local function livingFolder()
	local world = workspace:FindFirstChild("World")
	return world and world:FindFirstChild("Live")
end

local function groundThing(tokens)
	local tier, rest = tierOf(tokens)
	local named = table.clone(rest)
	local wantsCase = #named > 1 and string.lower(named[#named]) == "case"

	if wantsCase then
		table.remove(named)
	end

	if #named ~= 1 then return nil end

	local PickupService = Jloader.GetService("PickupService")
	local cases = PickupService:Items("Case")
	local weapons = PickupService:Items("Weapon")

	if wantsCase then
		local name, why = resolve(named[1], cases)
		return if name then "Case" else nil, name, nil, why
	end

	local everything = table.clone(cases)

	for _, list in { weapons, npcNames() } do
		for _, name in list do
			table.insert(everything, name)
		end
	end

	local name, why = resolve(named[1], everything)

	if not name then
		return nil, nil, nil, if string.find(why or "", "could be", 1, true) then why else nil
	end

	if table.find(cases, name) then return "Case", name, nil end
	if table.find(weapons, name) then return "Weapon", name, tier end

	return nil
end

local function dropOnGround(context, root, kind, item, tier, count)
	local PickupService = Jloader.GetService("PickupService")
	local details = if tier then { [WeaponTiers.Attribute] = tier } else nil
	local label = if kind == "Case" then item .. " Case" else ("%s %s"):format(tier or "random-tier", item)

	if kind == "Weapon" then
		local holds = PickupService.Config.Case.Holds
		details = details or {}
		details[holds.Kind] = kind
		details[holds.Item] = item
		label = ("%s Case holding a %s"):format(KonsoleService.Settings.WeaponCase, label)
		kind, item = "Case", KonsoleService.Settings.WeaponCase
	end
	local ahead = root.Position + root.CFrame.LookVector * KonsoleService.Settings.PickupDistance
	local dropped = 0

	for index = 1, count do
		local sideways = ((index - 1) - (count - 1) / 2) * 3

		if PickupService:Drop(kind, item, ahead + root.CFrame.RightVector * sideways, details) then
			dropped += 1
		end
	end

	if dropped == 0 then
		return context.err("no-ground", "nothing there for it to lie on")
	end

	return context.reply(("%d %s on the ground in front of you"):format(dropped, label))
end

function Implementations.spawnNpcServer(context)
	local settings = KonsoleService.Settings
	local caller = context.entity

	local character = caller and caller.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")

	if not root then
		return context.err("no-character", "you need a character to spawn in front of")
	end

	local living = livingFolder()
	if not living then
		return context.err("no-live-folder", "workspace.World.Live is missing")
	end

	local tokens = argumentsOf(context)

	local count = 1
	local last = tokens[#tokens]
	if #tokens > 1 and tonumber(last) then
		count = math.clamp(math.floor(tonumber(last)), 1, settings.MaxSpawnCount)
		table.remove(tokens)
	end

	local kind, item, tier, ambiguous = groundThing(tokens)

	if kind and item then
		return dropOnGround(context, root, kind, item, tier, count)
	end

	if ambiguous then
		return context.err("ambiguous", ambiguous)
	end

	local roster = npcNames()
	if #roster == 0 then
		return context.err("no-npcs", "ServerStorage.NPCs holds no models")
	end

	local weapon = nil
	if #tokens > 1 then
		weapon = resolve(tokens[#tokens], weaponNames())

		if weapon then
			table.remove(tokens)
		end
	end

	local wanted = #tokens > 0 and table.concat(tokens, " ") or roster[1]
	local name, why = resolve(wanted, roster)

	if not name then
		return context.err("unknown-npc", why)
	end

	local template = NPCs:FindFirstChild(name)

	for index = 1, count do
		local clone = template:Clone()

		for _, part in clone:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored = false
			end
		end

		local sideways = (index - 1) * 4 - ((count - 1) * 4) / 2
		clone:PivotTo(root.CFrame * CFrame.new(sideways, 0, -settings.SpawnDistance))

		clone:SetAttribute(SPAWNED_ATTRIBUTE, true)

		if weapon then
			clone:SetAttribute("Weapon", weapon)
		end

		clone.Parent = living
	end

	return context.reply(("spawned %d %s%s %d studs ahead"):format(
		count, name, weapon and (" holding " .. weapon) or "", settings.SpawnDistance))
end

local function groundBelow(position, living)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { living }

	local result = workspace:Raycast(position + Vector3.new(0, 20, 0), Vector3.new(0, -200, 0), params)

	return result and result.Position
end

function Implementations.spawnMobServer(context)
	local settings = KonsoleService.Settings
	local MobService = Jloader.GetService("MobService")
	local caller = context.entity

	local character = caller and caller.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")

	if not root then
		return context.err("no-character", "you need a character to spawn in front of")
	end

	local living = livingFolder()
	if not living then
		return context.err("no-live-folder", "workspace.World.Live is missing")
	end

	local tokens = argumentsOf(context)

	local count = 1
	local last = tokens[#tokens]
	if #tokens > 1 and tonumber(last) then
		count = math.clamp(math.floor(tonumber(last)), 1, settings.MaxSpawnCount)
		table.remove(tokens)
	end

	local roster = MobService:GetNames()
	if #roster == 0 then
		return context.err("no-mobs", "Libraries.MobLibrary holds no entries")
	end

	local name, why = resolve(#tokens > 0 and table.concat(tokens, " ") or roster[1], roster)
	if not name then
		return context.err("unknown-mob", why)
	end

	local _, problem = MobService:ResolveKind(name)
	if problem then
		return context.err("invalid-mob", problem)
	end

	local facing = root.CFrame
	local yaw = math.atan2(facing.LookVector.X, facing.LookVector.Z)
	local team = {}
	local spawned = 0

	for index = 1, count do
		local sideways = (index - 1) * settings.MobSpacing - ((count - 1) * settings.MobSpacing) / 2
		local point = (facing * CFrame.new(sideways, 0, -settings.MobSpawnDistance)).Position
		local ground = groundBelow(point, living)

		if ground then
			local mob = MobService:Spawn(name, ground, { Yaw = yaw, Team = team })
			mob.Model:SetAttribute(SPAWNED_ATTRIBUTE, true)
			spawned += 1
		end
	end

	if spawned == 0 then
		return context.err("no-ground", "there is no ground in front of you to spawn on")
	end

	return context.reply(("spawned %d %s %d studs ahead"):format(spawned, name, settings.MobSpawnDistance))
end

function Implementations.inspectMobServer(context)
	local caller = context.entity
	local character = caller and caller.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")

	if not root then
		return context.err("no-character", "you need a character to inspect from")
	end

	local text, problem = Jloader.GetService("MobService"):Inspect(root.Position, argumentsOf(context))

	if not text then
		return context.err("no-mob", problem)
	end

	return context.reply(text)
end

local UNMORPH_WORDS = { off = true, human = true, none = true, back = true }

local function unmorph(context, target)
	local done, problem = Jloader.GetService("MorphService"):Unmorph(target)

	if not done then
		return context.err("not-morphed", problem)
	end

	return context.reply(target == context.entity and "you are yourself again" or ("%s is themselves again"):format(target.Name))
end

function Implementations.morphServer(context)
	local MorphService = Jloader.GetService("MorphService")
	local target, rest = targetOf(context, argumentsOf(context))

	if not target then
		return context.err("no-target", "nobody to morph")
	end

	local wanted = table.concat(rest, " ")

	if UNMORPH_WORDS[string.lower(wanted)] then
		return unmorph(context, target)
	end

	local name, why = resolve(wanted, MorphService:GetNames())

	if not name then
		return context.err("unknown-morph", why)
	end

	local done, problem = MorphService:Morph(target, name)

	if not done then
		return context.err("morph-failed", problem)
	end

	local who = target == context.entity and "you are" or ("%s is"):format(target.Name)

	return context.reply(("%s a %s: %s; 'unmorph' turns back"):format(who, name, MorphService:Describe(name) or ""))
end

function Implementations.unmorphServer(context)
	local target = targetOf(context, argumentsOf(context))

	if not target then
		return context.err("no-target", "nobody to turn back")
	end

	return unmorph(context, target)
end

function Implementations.outfitServer(context)
	local target, rest = targetOf(context, argumentsOf(context))

	if not target then
		return context.err("no-target", "nobody to dress")
	end

	local worn, problem = Jloader.GetService("ClothingService"):Dress(target, table.concat(rest, " "))

	if not worn then
		return context.err("unknown-set", problem)
	end

	local who = target == context.entity and "you are" or ("%s is"):format(target.Name)

	if worn == "none" then
		return context.reply(("%s wearing no set"):format(who))
	end

	return context.reply(("%s wearing %s"):format(who, worn))
end

function Implementations.armServer(context)
	local living = livingFolder()
	if not living then
		return context.err("no-live-folder", "workspace.World.Live is missing")
	end

	local tokens = argumentsOf(context)
	local weapon, why = resolve(table.concat(tokens, " "), weaponNames())

	if not weapon then
		return context.err("unknown-weapon", why)
	end

	local armed = 0

	for _, child in living:GetChildren() do
		if child:IsA("Model") and not Players:GetPlayerFromCharacter(child) then
			child:SetAttribute("Weapon", weapon)
			armed += 1
		end
	end

	if armed == 0 then
		return context.reply("no npcs in workspace.World.Live to arm")
	end

	return context.reply(("%d %s now holding %s"):format(armed, armed == 1 and "npc" or "npcs", weapon))
end

function Implementations.debugServer(context)
	local tokens = argumentsOf(context)
	local word = tokens[1] and string.lower(tokens[1]) or nil

	local DebugService = Jloader.GlobalFunctions.DebugService
	local enabled

	if word == nil or word == "toggle" then
		enabled = not DebugService.IsEnabled()
	elseif word == "on" or word == "true" or word == "1" or word == "enable" then
		enabled = true
	elseif word == "off" or word == "false" or word == "0" or word == "disable" then
		enabled = false
	else
		return context.err("bad-argument", ("'%s' is not on, off or toggle"):format(tokens[1]))
	end

	DebugService.Set(enabled)

	return context.reply(("debug mode %s"):format(enabled and "on" or "off"))
end

function Implementations.timeServer(context)
	local EnvironmentService = Jloader.GetService("EnvironmentService")
	local word = argumentsOf(context)[1]

	if word then
		local hour = tonumber(word)
		local name = string.upper(string.sub(word, 1, 1)) .. string.lower(string.sub(word, 2))

		if hour then
			EnvironmentService:SetHour(hour)
		elseif not EnvironmentService:SetTime(name) then
			return context.err("bad-argument", ("'%s' is not an hour or a time of day"):format(word))
		end
	end

	return context.reply(("%s, %.1f h (%s)"):format(
		EnvironmentService:Time() or "?", EnvironmentService:Hour() or -1, EnvironmentService:Arena() or "no arena"))
end

function Implementations.borderServer(context)
	local BorderService = Jloader.GetService("BorderService")
	local tokens = argumentsOf(context)
	local word = tokens[1] and string.lower(tokens[1])

	if word == "off" then
		BorderService:Lower()
		return context.reply("the border is down")
	end

	if word == "shrink" then
		local radius, seconds = tonumber(tokens[2]), tonumber(tokens[3]) or 30
		if not radius then return context.err("bad-argument", "border shrink <radius> [seconds]") end
		if not BorderService:Shrink(radius, seconds) then return context.err("no-border", "there's no border to shrink") end

		return context.reply(("closing to %d studs over %d s"):format(radius, seconds))
	end

	if word == "here" or word == "raise" then
		local character = context.entity.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local radius = tonumber(tokens[2]) or 60
		local centre = if word == "raise" then (BorderService:At()) else nil

		centre = centre or (root and root.Position)
		if not centre then return context.err("no-character", "you need a body to raise it round") end

		BorderService:Raise(centre, radius)
		return context.reply(("raised, %d studs round (%.0f, %.0f, %.0f)"):format(radius, centre.X, centre.Y, centre.Z))
	end

	local centre, radius = BorderService:At()
	if not centre or not radius then return context.reply("no border") end

	local character = context.entity.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local gap = root and BorderService:Gap(root.Position)

	return context.reply(("%.0f studs round (%.0f, %.0f, %.0f)%s"):format(radius, centre.X, centre.Y, centre.Z,
		if gap then (", you're %.0f studs inside"):format(gap) else ""))
end

local BORDER_TEST_ATTRIBUTE = "BorderTest"

local function borderTestClear()
	local living = livingFolder()
	if not living then return end

	for _, model in living:GetChildren() do
		if model:GetAttribute(BORDER_TEST_ATTRIBUTE) then
			model:Destroy()
		end
	end
end

local function borderTestTarget(centre: Vector3, beside: Vector3)
	local living = livingFolder()
	local template = NPCs:FindFirstChild(KonsoleService.Settings.BorderTest.Target)
	if not living or not template then return end

	local clone = template:Clone()

	for _, part in clone:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
		end
	end

	clone:PivotTo(CFrame.lookAt(beside, Vector3.new(centre.X, beside.Y, centre.Z)))
	clone:SetAttribute(SPAWNED_ATTRIBUTE, true)
	clone:SetAttribute(BORDER_TEST_ATTRIBUTE, true)
	clone.Parent = living
end

function Implementations.carrierServer(context)
	local RetrievalService = Jloader.GetService("RetrievalService")
	local settings = KonsoleService.Settings.CarrierTest
	local player = context.entity
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")

	if not root or not root:IsA("BasePart") then return context.err("no-character", "you need a character") end

	if string.lower(argumentsOf(context)[1] or "") == "aggro" then
		return if RetrievalService:Provoke(character)
			then context.reply("the nearest carrier's turret is on you")
			else context.err("no-carrier", "no carrier is flying; run 'carrier' first")
	end

	local living = livingFolder()
	local template = NPCs:FindFirstChild(settings.Target)
	if not living or not template then return context.err("no-target", `no {settings.Target} to send it for`) end

	local body = template:Clone()

	for _, part in body:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
		end
	end

	body:PivotTo(root.CFrame * CFrame.new(0, 1, -settings.Ahead))
	body:SetAttribute(SPAWNED_ATTRIBUTE, true)
	body.Parent = living

	task.wait(settings.Stand)

	local humanoid = body:FindFirstChildOfClass("Humanoid")

	if humanoid then
		humanoid.Health = 0
	end

	task.wait(settings.Settle)

	return if RetrievalService:Send(body)
		then context.reply("a carrier is on its way for the body ahead of you; shoot it, or run 'carrier aggro', to set its turret on you")
		else context.err("covered", "the body isn't under open sky; stand somewhere clear")
end

function Implementations.archerServer(context)
	local ArcherService = Jloader.GetService("ArcherService")
	local settings = KonsoleService.Settings.ArcherTest
	local tokens = argumentsOf(context)
	local word = string.lower(tokens[1] or "")
	local character = context.entity and context.entity.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")

	if word == "off" then
		ArcherService:Dismiss()
		return context.reply("every archer is gone")
	end

	local mode = if word == "hit" then "Hit" elseif word == "fire" then "Fire" else "Miss"
	local count = math.clamp(math.floor(tonumber(tokens[1]) or tonumber(tokens[2]) or 1), 1, settings.Most)

	if word ~= "" and word ~= "hit" and word ~= "miss" and word ~= "fire" and not tonumber(word) then
		return context.err("bad-argument", ("'%s' is not miss, hit, fire, off or a count"):format(word))
	end

	local living = livingFolder()
	local template = NPCs:FindFirstChild(settings.Target)

	if not root or not root:IsA("BasePart") then return context.err("no-character", "you need a character to shoot past") end
	if not living or not template then return context.err("no-target", `no {settings.Target} to hand a bow to`) end

	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	look = if look.Magnitude > 1e-3 then look.Unit else Vector3.zAxis

	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { living }
	params.RespectCanCollide = true

	local eye = root.Position + Vector3.yAxis * 1.5
	local wall = workspace:Raycast(eye, look * (settings.Ahead + settings.Margin), params)
	local distance = if wall then wall.Distance - settings.Margin else settings.Ahead

	if distance < settings.Least then return context.err("no-room", "something is in the way; face somewhere open") end

	local right = look:Cross(Vector3.yAxis)
	local placed = 0

	for index = 1, count do
		local spot = root.Position + look * distance + right * ((index - 1) - (count - 1) / 2) * settings.Apart
		local ground = workspace:Raycast(spot + Vector3.yAxis * 1.5, Vector3.yAxis * -200, params)
		if not ground then continue end

		local clone = template:Clone()

		for _, part in clone:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored = false
			end
		end

		local stand = ground.Position + Vector3.yAxis * 3
		clone:PivotTo(CFrame.lookAt(stand, stand - look))
		clone:SetAttribute(SPAWNED_ATTRIBUTE, true)
		clone:SetAttribute(ArcherService.Config.Attribute, mode)
		clone.Parent = living

		task.delay((index - 1) * settings.Stagger, function()
			ArcherService:Post(clone, mode)
		end)

		placed += 1
	end

	if placed == 0 then return context.err("no-ground", "there is no ground there to stand on") end

	return context.reply(("%d archer%s %d studs ahead, shooting %s; 'archer off' clears them"):format(
		placed, if placed == 1 then "" else "s", distance, if mode == "Hit" then "at you" elseif mode == "Fire" then "burning arrows at you" else "past your head (no damage)"))
end

function Implementations.fireServer(context)
	local FireService = Jloader.GetService("FireService")
	local settings = KonsoleService.Settings.FireTest
	local word = string.lower(argumentsOf(context)[1] or "camp")
	local player = context.entity
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")

	if not root or not root:IsA("BasePart") then return context.err("no-character", "you need a character for that") end

	if word == "me" then
		local named = table.concat(argumentsOf(context), " ", 2)
		local where = if named == "" then "right arm" else string.lower(named)
		local lit = false

		for _, piece in Jloader.GlobalFunctions.Fire.Parts.All(character) do
			local name = string.lower(piece.Name)

			if where == "all" or name == where or string.gsub(name, " ", "") == where then
				lit = FireService:Ignite(character, piece.Name) or lit
			end
		end

		return if lit then context.reply(("your %s is on fire; roll it out, or get into water"):format(if where == "all" then "whole body" else where)) else context.err("refused", "you can't burn there right now")
	elseif word == "arrow" or word == "torch" then
		return if FireService:Light(character, true) then context.reply(`your {word} is lit`) else context.err("nothing-to-light", "hold a torch, or a bow with an arrow on the string")
	elseif word == "grass" then
		local at = root.Position + root.CFrame.LookVector * settings.Ahead - Vector3.yAxis * 2
		return if FireService:Scorch(at, character) then context.reply("the plant ahead of you is burning") else context.err("no-plant", "no grass or bush there that will burn")
	elseif word == "off" then
		FireService:Douse(character)
		return context.reply("you are out")
	elseif word ~= "camp" then
		return context.err("bad-argument", ("'%s' is not camp, me, arrow, torch, grass or off"):format(word))
	end

	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { livingFolder() :: Instance }
	params.RespectCanCollide = true

	local ground = workspace:Raycast(root.Position + look * settings.Ahead + Vector3.yAxis * 1.5, Vector3.yAxis * -50, params)
	if not ground then return context.err("no-ground", "there is no ground there for a campfire") end

	local PlacementRules = Jloader.GlobalFunctions.PlacementRules
	local template = PlacementRules.Template(settings.Placeable)
	if not template then return context.err("no-model", `Storage.Models.Placeables has no {settings.Placeable}`) end

	local pivot = PlacementRules.Pivot(CFrame.new(ground.Position), PlacementRules.Footprint(template))
	Jloader.GetService("PlacementService"):Put(settings.Placeable, pivot)

	return context.reply("a campfire is burning ahead of you; bring an arrow or a torch to it")
end

local function fallWorth(studs: number, rolled: boolean): string
	local harm = FallLibrary.Harm(studs, rolled)

	return if harm <= 0 then "costs nothing" elseif harm >= 1 then "kills" else ("costs %d%% of your health"):format(math.round(harm * 100))
end

function Implementations.fallServer(context)
	local settings = KonsoleService.Settings.FallTest
	local character = context.entity and context.entity.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local word = argumentsOf(context)[1]
	local asked = if word then tonumber(word) else settings.Studs

	if not root or not root:IsA("BasePart") then return context.err("no-character", "you need a character to drop") end
	if not asked or asked <= 0 then return context.err("bad-argument", ("'%s' is not a number of studs"):format(tostring(word))) end

	local studs = math.min(asked, settings.Most)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { livingFolder() :: Instance }
	params.RespectCanCollide = true

	local roof = workspace:Raycast(root.Position, Vector3.yAxis * (studs + settings.Head), params)
	if roof then return context.err("covered", ("there are only %d studs of open air over you"):format(roof.Distance)) end

	character:PivotTo(character:GetPivot() + Vector3.yAxis * studs)

	if studs >= FallLibrary.Limp then return context.reply(("dropping you %d studs: too far to land, so you go limp and it %s"):format(studs, fallWorth(studs, false))) end

	return context.reply(("dropping you %d studs: that %s, or %s if you land running and roll"):format(studs, fallWorth(studs, false), fallWorth(studs, true)))
end

local cameFrom: { [Player]: CFrame } = setmetatable({}, { __mode = "k" }) :: any

local function courseNames(): { string }
	local folder = ServerStorage:FindFirstChild(KonsoleService.Settings.CourseTest.Folder)
	local names = {}

	for _, course in if folder then folder:GetChildren() else {} do
		if course:IsA("Model") and course.PrimaryPart then
			table.insert(names, course.Name)
		end
	end

	table.sort(names)
	table.insert(names, "off")

	return names
end

function Implementations.courseServer(context)
	local settings = KonsoleService.Settings.CourseTest
	local player = context.entity
	local character = player and player.Character
	if not character or not character:FindFirstChild("HumanoidRootPart") then return context.err("no-character", "you need a character") end

	local name, why = resolve(argumentsOf(context)[1] or settings.First, courseNames())
	if not name then return context.err("unknown-course", why) end

	local map = workspace.World.Map
	local up = map:FindFirstChild(settings.Folder)

	if name == "off" then
		for visitor, back in cameFrom do
			if visitor.Character then
				visitor.Character:PivotTo(back)
			end
		end

		table.clear(cameFrom)

		if up then
			up:Destroy()
		end

		return context.reply("the course is gone, and everyone on it is back where they were")
	end

	if not up then
		up = Instance.new("Folder")
		up.Name = settings.Folder
		up.Parent = map
	end

	local course = up:FindFirstChild(name)

	if not course then
		course = ServerStorage[settings.Folder][name]:Clone()
		course:PivotTo(CFrame.new(settings.At))
		course.Parent = up
	end

	cameFrom[player] = cameFrom[player] or character:GetPivot()
	character:PivotTo(course:GetPivot() + Vector3.yAxis * settings.Stand)

	return context.reply(("you are on %s. 'course off' takes it away and puts you back"):format(name))
end

function Implementations.noiseServer(context)
	local NoiseService = Jloader.GetService("NoiseService")
	local settings = KonsoleService.Settings.NoiseTest
	local tokens = argumentsOf(context)
	local kinds = NoiseService:Kinds()
	local character = context.entity and context.entity.Character
	if not character or not character:FindFirstChild("HumanoidRootPart") then return context.err("no-character", "you need a character") end

	local kind = settings.Kind

	if tokens[1] and not tonumber(tokens[1]) then
		local found, why = resolve(table.remove(tokens, 1), kinds)
		if not found then return context.err("unknown-noise", why) end

		kind = found
	end

	local loudness = math.clamp(tonumber(tokens[1]) or settings.Loudness, 0, 100)
	local seconds = math.clamp(tonumber(tokens[2]) or settings.Seconds, settings.Every, 60)

	task.spawn(function()
		local finish = os.clock() + seconds

		while os.clock() < finish do
			local root = character:FindFirstChild("HumanoidRootPart")
			if not root then return end

			NoiseService:Make(kind, character, root.Position, loudness / 100)
			task.wait(settings.Every)
		end
	end)

	return context.reply(("%s at %d%% for %.0f s, as if you made it"):format(string.lower(kind), loudness, seconds))
end

function Implementations.glassTestServer(context)
	local GlassService = Jloader.GetService("GlassService")
	local settings = KonsoleService.Settings.GlassTest
	local word = string.lower(argumentsOf(context)[1] or "break")
	local player = context.entity
	local character = player and player.Character
	local head = character and character:FindFirstChild("Head")

	if word == "reset" then
		GlassService:Reset()
		return context.reply("every broken pane is back")
	end

	if not head or not head:IsA("BasePart") then return context.err("no-character", "you need a character") end

	local look = head.CFrame.LookVector

	if word == "shoot" then
		local projectile = CombatConfig:ResolveRanged(settings.Weapon)
		if not projectile then return context.err("no-weapon", `{settings.Weapon} isn't a ranged weapon`) end

		local shot = Jloader.GlobalFunctions.ProjectileService.NewShot(head.Position + look * 2, look, projectile, character)
		shot.FiredAt = workspace:GetServerTimeNow()
		shot.Weapon = settings.Weapon
		GlassService:Shot(shot)

		return context.reply(`a {settings.Weapon} flight along your view: any glass it crosses breaks as it gets there (nothing is drawn)`)
	end

	local best, bestPoint, bestScore = nil, nil, math.huge

	for _, pane in Glass.Intact() do
		local offset = pane.Position - head.Position
		local distance = offset.Magnitude

		if distance <= settings.Reach and distance > 1e-3 then
			local score = distance * (2 - offset.Unit:Dot(look))

			if score < bestScore then
				local shape = Glass.Pane(pane)
				local at = shape.Frame:PointToObjectSpace(head.Position)

				best, bestScore = pane, score
				bestPoint = shape.Frame * Vector3.new(math.clamp(at.X, -shape.Width / 2, shape.Width / 2), math.clamp(at.Y, -shape.Height / 2, shape.Height / 2), 0)
			end
		end
	end

	if not best or not bestPoint then return context.err("no-glass", `no unbroken glass within {settings.Reach} studs`) end

	GlassService:Break(best, bestPoint, look * settings.Speed)

	return context.reply(("broke a %s pane %.0f studs away"):format(best.ClassName, (bestPoint - head.Position).Magnitude))
end

function Implementations.borderTestServer(context)
	local BorderService = Jloader.GetService("BorderService")
	local settings = KonsoleService.Settings.BorderTest
	local tokens = argumentsOf(context)
	local word = tokens[1] and string.lower(tokens[1]) or "setup"
	local player = context.entity
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")

	if word == "off" then
		BorderService:Lower()
		borderTestClear()
		return context.reply("border test cleared")
	end

	if word == "shrink" then
		local seconds = tonumber(tokens[2]) or settings.Seconds
		if not BorderService:Shrink(settings.Shrink, seconds) then return context.err("no-border", "run 'bordertest' first") end

		return context.reply(("closing to %d studs over %d s; stand still and let it reach you"):format(settings.Shrink, seconds))
	end

	if word == "pulse" then
		local centre, radius = BorderService:At()
		if not centre or not radius or not root then return context.err("no-border", "run 'bordertest' first") end

		local count = math.clamp(tonumber(tokens[2]) or settings.Pulses, 1, 20)
		local outward = (root.Position - centre).Unit
		local across = Vector3.yAxis:Cross(outward)
		across = if across.Magnitude > 1e-3 then across.Unit else Vector3.xAxis

		task.spawn(function()
			for index = 1, count do
				local spread = across * ((index - 1) % 3 - 1) * 10 + Vector3.yAxis * (((index - 1) // 3) % 2) * 6
				local point = centre + ((root.Position + spread) - centre).Unit * radius
				BorderService.Pulse:FireAll(point, "Body", 1)
				task.wait(0.4)
			end
		end)

		return context.reply(("%d pulses on the shell in front of you"):format(count))
	end

	if not root then return context.err("no-character", "you need a body to test round") end

	local radius = tonumber(tokens[2]) or tonumber(tokens[1]) or settings.Radius
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	look = if look.Magnitude > 1e-3 then look.Unit else Vector3.zAxis

	local centre = root.Position - look * (radius - settings.Inside)
	local right = look:Cross(Vector3.yAxis)

	borderTestClear()
	BorderService:Raise(centre, radius)
	borderTestTarget(centre, root.Position - look * 6 + right * 10)

	local backpack = player:FindFirstChildOfClass("Backpack")
	local carried = character:FindFirstChild(settings.Weapon) or (backpack and backpack:FindFirstChild(settings.Weapon))

	if backpack and not carried then
		local tool = buildWeaponTool(settings.Weapon)
		if tool then tool.Parent = backpack end
	end

	return context.reply(("shell %d studs round, %d studs ahead of you. Walk into it to be knocked back; throw the %s at it (hold RMB, click LMB) to ricochet it at the %s; 'bordertest pulse', 'bordertest shrink', 'bordertest off'"):format(
		radius, settings.Inside, settings.Weapon, settings.Target))
end

function Implementations.tributesServer(context)
	local EnvironmentService = Jloader.GetService("EnvironmentService")
	local TributeService = Jloader.GetService("TributeService")
	local word = argumentsOf(context)[1]
	local current = EnvironmentService:Arena()

	if word and string.lower(word) == "cannon" then
		if not current then
			return context.err("no-arena", "no arena is set")
		end

		TributeService:Announce(current)
		return context.reply(("cannon fired in %s"):format(current))
	end

	local lines = {}

	for _, name in EnvironmentService:Arenas() do
		local names = {}

		for _, player in TributeService:Tributes(name) do
			table.insert(names, player.Name)
		end

		table.insert(lines, ("%s%s: %d alive %s"):format(name, if name == current then " (current)" else "", #names, table.concat(names, ", ")))
	end

	return context.reply(table.concat(lines, "\n"))
end

local function arenaNamed(word: string): string?
	for _, name in Jloader.GetService("EnvironmentService"):Arenas() do
		if string.lower(name) == string.lower(word) then
			return name
		end
	end

	return nil
end

function Implementations.mapServer(context)
	local EnvironmentService = Jloader.GetService("EnvironmentService")
	local MapService = Jloader.GetService("MapService")
	local word = argumentsOf(context)[1]

	if word and not Jloader.GetService("TestService"):Enabled() then
		return context.err("test-mode-off", "map swapping needs test mode ('testmode on')")
	end

	if word and string.lower(word) == "clear" then
		MapService:Clear()
		return context.reply("clearing the map")
	end

	if word then
		local name = arenaNamed(word)

		if not name then
			return context.err("bad-argument", ("'%s' is not an arena (%s)"):format(word, table.concat(EnvironmentService:Arenas(), ", ")))
		end

		local arena = EnvironmentService:ArenaOf(name)
		local problem = arena and arena.Map and MapService:Problem(arena.Map)
		local kept = arena ~= nil and arena.Map ~= nil and MapService:Has(arena.Map)

		if problem or not EnvironmentService:SetArena(name) then
			return context.err("map-not-ready", problem or ("'%s' could not be started"):format(name))
		end

		return context.reply((if kept then "%s is already up; players moved to its platforms" else "building %s"):format(name))
	end

	return context.reply(("arena %s, map %s; arenas: %s"):format(EnvironmentService:Arena() or "none",
		MapService:Current() or "building or none", table.concat(EnvironmentService:Arenas(), ", ")))
end

function Implementations.loadMatchServer(context)
	local EnvironmentService = Jloader.GetService("EnvironmentService")
	local TestService = Jloader.GetService("TestService")
	local word = argumentsOf(context)[1]

	if not TestService:Enabled() then
		return context.err("test-mode-off", "loading a match needs test mode ('testmode on')")
	end

	local name = if word then arenaNamed(word) else EnvironmentService:Arena()

	if not name then
		return context.err("bad-argument", ("name an arena (%s)"):format(table.concat(EnvironmentService:Arenas(), ", ")))
	end

	local ok, problem = TestService:LoadMatch(name)

	if not ok then
		return context.err("match-not-ready", problem or ("'%s' could not be loaded"):format(name))
	end

	return context.reply(("loading a match in %s: everyone to the platforms, %d tributes"):format(name, #game:GetService("Players"):GetPlayers()))
end

function Implementations.slainServer(context)
	local words = argumentsOf(context)
	local head = words[#words] ~= nil and string.lower(words[#words]) == "head"

	if head then
		table.remove(words)
	end

	local name = if #words > 0 then table.concat(words, " ") else context.entity.DisplayName

	Jloader.GetService("KillService"):Announce(context.entity, { Name = name, Kind = "Player", Weapon = "Bow", Head = head, Distance = 180 })

	return context.reply(`shown: killed {name}`)
end

function Implementations.openingServer(context)
	local OpeningService = Jloader.GetService("OpeningService")
	local players = { context.entity }
	local rise: number? = nil

	for _, token in argumentsOf(context) do
		local word = string.lower(token)
		local seconds = tonumber(word)

		if word == "stop" then
			return context.reply(if OpeningService:Stop() then "stopped; the rooms are back to how they were" else "no opening to stop")
		elseif word == "all" then
			players = Players:GetPlayers()
		elseif seconds and seconds > 0 then
			rise = seconds
		else
			return context.err("bad-argument", "opening [all] [rise seconds], or opening stop")
		end
	end

	local seated, problem = OpeningService:Play(players, { Rise = rise })

	if seated == 0 then
		return context.err("no-opening", problem or "nobody could be placed")
	end

	return context.reply(("playing the opening for %d player(s)%s"):format(seated, if problem then "; " .. problem else ""))
end

function Implementations.disasterServer(context)
	local DisasterService = Jloader.GetService("DisasterService")
	local args = argumentsOf(context)
	local word, where = args[1], args[2]

	if not word then
		local plan = DisasterService:Current()
		local left, sector = DisasterService:Next()

		if plan then return context.reply(("%s in %s"):format(plan.Kind, plan.Sector)) end

		return context.reply(if left and left > 0 then ("the next strikes %s in about %d seconds"):format(sector or "somewhere", left) else "no disaster, and none due (they start with a match)")
	end

	if not Jloader.GetService("TestService"):Enabled() then
		return context.err("test-mode-off", "forcing a disaster needs test mode ('testmode on')")
	end

	if string.lower(word) == "stop" then
		return context.reply(if DisasterService:Halt() then "ending it" else "there is no disaster")
	end

	local name

	for _, candidate in EnvironmentLibrary.Disasters() do
		if string.lower(candidate) == string.lower(word) then
			name = candidate
		end
	end

	if not name then
		return context.err("bad-argument", ("'%s' is not a disaster (%s)"):format(word, table.concat(EnvironmentLibrary.Disasters(), ", ")))
	end

	local sector = if where and tonumber(where) then "Zone" .. where else where

	if not where or string.lower(where) == "here" then
		local character = context.entity and context.entity.Character
		sector = character and DisasterService:SectorAt(character:GetPivot().Position)
	end

	local struck, problem = DisasterService:Strike(name, sector)
	if not struck then return context.err("disaster-failed", problem) end

	return context.reply(("%s in %s"):format(name, DisasterService:Current().Sector))
end

function Implementations.weatherServer(context)
	local EnvironmentService = Jloader.GetService("EnvironmentService")
	local args = argumentsOf(context)
	local word = args[1]

	if word and not Jloader.GetService("TestService"):Enabled() then
		return context.err("test-mode-off", "forcing weather needs test mode ('testmode on')")
	end

	if word and string.lower(word) == "clear" then
		EnvironmentService:ClearWeather()
		return context.reply("clearing the weather")
	end

	if word and string.lower(word) == "strike" then
		if not EnvironmentService:Strike() then
			return context.err("strike-failed", "no strike: the weather has no `Strikes`, nobody is alive, or nothing was under the aim")
		end

		return context.reply("lightning strike")
	end

	if word then
		local name

		for _, candidate in EnvironmentService:Weathers() do
			if string.lower(candidate) == string.lower(word) then
				name = candidate
			end
		end

		if not name then
			return context.err("bad-argument", ("'%s' is not a weather (%s)"):format(word, table.concat(EnvironmentService:Weathers(), ", ")))
		end

		local seconds = tonumber(args[2])

		if not EnvironmentService:SetWeather(name, seconds) then
			return context.err("weather-failed", ("'%s' could not be started"):format(name))
		end

		return context.reply(("%s for %s"):format(name, if seconds then ("%d s"):format(seconds) else "its longest spell"))
	end

	return context.reply(("weather %s; weathers: %s"):format(EnvironmentService:Weather() or "clear", table.concat(EnvironmentService:Weathers(), ", ")))
end

function Implementations.swarmServer(context)
	local EnvironmentService = Jloader.GetService("EnvironmentService")
	local word = argumentsOf(context)[1]

	if not Jloader.GetService("TestService"):Enabled() then
		return context.err("test-mode-off", "starting a swarm needs test mode ('testmode on')")
	end

	local target = if word and string.lower(word) ~= "me" then playerNamed(word) else playerOf(context.entity)

	if not target then
		return context.err("bad-argument", ("no player '%s'"):format(tostring(word)))
	end

	if not EnvironmentService:Swarm(target) then
		return context.err("swarm-failed", ("no swarm on %s: butterflies aren't out (Forest, day, clear sky), they aren't among foliage, one is already on them, or there was no ground to gather on"):format(target.Name))
	end

	return context.reply(("a swarm is gathering on %s"):format(target.Name))
end

function Implementations.testModeServer(context)
	local TestService = Jloader.GetService("TestService")
	local word = argumentsOf(context)[1]
	local enabled = TestService:Enabled()

	if word == nil or string.lower(word) == "toggle" then
		enabled = not enabled
	elseif string.lower(word) == "on" then
		enabled = true
	elseif string.lower(word) == "off" then
		enabled = false
	else
		return context.err("bad-argument", ("'%s' is not on, off or toggle"):format(word))
	end

	TestService:SetEnabled(enabled)

	return context.reply(("test mode %s"):format(if enabled then "on" else "off"))
end

function Implementations.clearNpcsServer(context)
	local living = livingFolder()
	if not living then
		return context.err("no-live-folder", "workspace.World.Live is missing")
	end

	local removed = 0

	for _, child in living:GetChildren() do
		if child:GetAttribute(SPAWNED_ATTRIBUTE) then
			child:Destroy()
			removed += 1
		end
	end

	if removed == 0 then
		return context.reply("nothing spawned by the console to clear")
	end

	return context.reply(("cleared %d spawned %s"):format(removed, removed == 1 and "npc" or "npcs"))
end

local function stateWord(token)
	local word = token and string.lower(token) or nil

	if word == nil or word == "toggle" then
		return "toggle"
	elseif word == "on" or word == "true" or word == "1" or word == "enable" then
		return true
	elseif word == "off" or word == "false" or word == "0" or word == "disable" then
		return false
	end

	return nil
end

function Implementations.aggroServer(context)
	local living = livingFolder()
	if not living then
		return context.err("no-live-folder", "workspace.World.Live is missing")
	end

	local tokens = argumentsOf(context)
	local state = stateWord(tokens[1])

	if state == nil then
		return context.err("bad-argument", ("'%s' is not on, off or toggle"):format(tokens[1]))
	end

	local DummyService = Jloader.GetService("DummyService")
	local changed, enabled = 0, 0

	for _, child in living:GetChildren() do
		if not child:IsA("Model") or Players:GetPlayerFromCharacter(child) then continue end

		local target = state
		if target == "toggle" then
			target = not DummyService:IsAggressive(child)
		end

		if DummyService:SetAggressive(child, target) then
			changed += 1
			if target then
				enabled += 1
			end
		end
	end

	if changed == 0 then
		return context.reply("no npcs in workspace.World.Live to set")
	end

	return context.reply(("%d %s attacking, %d idle"):format(enabled, enabled == 1 and "npc" or "npcs", changed - enabled))
end

function KonsoleService:Init()
	local settings = self.Settings

	for name, userId in pairs(settings.Whitelist) do
		if type(name) == "string" and type(userId) == "number" then
			allowed[string.lower(name)] = userId
		else
			warn(("KonsoleService: the whitelist wants name = userId, and has %s = %s"):format(
				tostring(name), tostring(userId)))
		end
	end

	Konsole.bindRanks(function(entity)
		return KonsoleService.Allows(entity) and settings.CommandRank or 0
	end)

	Konsole.define({
		name = "give",
		rank = settings.CommandRank,
		aliases = { "giveweapon", "weapon", "tool" },
		description = "Puts a weapon in somebody's backpack, optionally of a tier (Wooden, Stone, Diamond).",
		server = "giveWeaponServer",
		args = {
			{
				name = "weapon",
				type = "string",
				required = true,
				suggestions = weaponNames(),
			},
			{
				name = "tier",
				type = "string",
				required = false,
				suggestions = WeaponTiers.Order,
			},
			{
				name = "target",
				type = "string",
				required = false,
			},
		},
	})

	Konsole.define({
		name = "giveall",
		rank = settings.CommandRank,
		aliases = { "allweapons" },
		description = "Puts every rigged weapon in somebody's backpack, optionally all of one tier (Wooden, Stone, Diamond).",
		server = "giveAllServer",
		args = {
			{
				name = "tier",
				type = "string",
				required = false,
				suggestions = WeaponTiers.Order,
			},
			{
				name = "target",
				type = "string",
				required = false,
			},
		},
	})

	local PickupService = Jloader.GetService("PickupService")
	local pickupKinds = PickupService:Kinds()
	local pickupItems = {}

	for _, kind in pickupKinds do
		for _, item in PickupService:Items(kind) do
			table.insert(pickupItems, item)
		end
	end

	Konsole.define({
		name = "pickup",
		rank = settings.CommandRank,
		aliases = { "droppickup" },
		description = "Drops something to pick up in front of you: its kind, which item, and a tier for a weapon (pickup Weapon Sword Stone).",
		server = "pickupServer",
		args = {
			{
				name = "kind",
				type = "string",
				required = true,
				suggestions = pickupKinds,
			},
			{
				name = "item",
				type = "string",
				required = true,
				suggestions = pickupItems,
			},
			{
				name = "tier",
				type = "string",
				required = false,
				suggestions = WeaponTiers.Order,
			},
		},
	})

	Konsole.define({
		name = "clearweapons",
		rank = settings.CommandRank,
		aliases = { "clearweapon", "unarm", "disarm" },
		description = "Takes every weapon off somebody, held or stowed.",
		server = "clearWeaponsServer",
		args = {
			{
				name = "target",
				type = "string",
				required = false,
			},
		},
	})

	Konsole.define({
		name = "spawn",
		rank = settings.CommandRank,
		aliases = { "spawnnpc", "npc", "dummy" },
		description = "Drops a case (General, Weapon) or a weapon (optionally of a tier) on the ground in front of you, or spawns an NPC from ServerStorage.NPCs, optionally holding a weapon.",
		server = "spawnNpcServer",
		args = {
			{
				name = "what",
				type = "string",
				required = false,
				suggestions = spawnNames(),
			},
			{
				name = "weapon",
				type = "string",
				required = false,
				suggestions = weaponNames(),
			},
			{
				name = "count",
				type = "string",
				required = false,
			},
		},
	})

	Konsole.define({
		name = "mob",
		rank = settings.CommandRank,
		aliases = { "spawnmob", "summon" },
		description = "Force-spawns a mob from Libraries.MobLibrary in front of you, ignoring zones and caps.",
		server = "spawnMobServer",
		args = {
			{
				name = "mob",
				type = "string",
				required = false,
				suggestions = Jloader.GetService("MobService"):GetNames(),
			},
			{
				name = "count",
				type = "string",
				required = false,
			},
		},
	})

	Konsole.define({
		name = "noise",
		rank = settings.CommandRank,
		aliases = { "talk", "voice" },
		description = "Makes a noise mobs can hear at you: 'noise voice 60 3' is 60% loudness for 3 seconds, as if you were talking on voice chat. The other kinds are the game's own (running, blows, glass).",
		server = "noiseServer",
		args = {
			{
				name = "kind",
				type = "string",
				required = false,
				suggestions = Jloader.GetService("NoiseService"):Kinds(),
			},
			{
				name = "loudness",
				type = "string",
				required = false,
			},
			{
				name = "seconds",
				type = "string",
				required = false,
			},
		},
	})

	Konsole.define({
		name = "ai",
		rank = settings.CommandRank,
		aliases = { "mobai", "brain" },
		description = "Inspects the nearest mob's brain (state, threat, path, team), or every mob near you with 'all'; 'why' explains its choice, 'moves' counts what mobs did since last asked; reselect, calm and stats act on them.",
		server = "inspectMobServer",
		args = {
			{
				name = "what",
				type = "string",
				required = false,
				suggestions = Jloader.GetService("MobService"):InspectWords(),
			},
			{
				name = "all",
				type = "string",
				required = false,
				suggestions = { "all" },
			},
		},
	})

	Konsole.define({
		name = "morph",
		rank = settings.CommandRank,
		aliases = { "become", "shapeshift" },
		description = "Turns you into a mob from Libraries.MorphLibrary to test its clips, visuals and sounds first-hand; 'morph off' or 'unmorph' turns back.",
		server = "morphServer",
		args = {
			{
				name = "mob",
				type = "string",
				required = true,
				suggestions = morphNames(),
			},
			{
				name = "target",
				type = "string",
				required = false,
			},
		},
	})

	Konsole.define({
		name = "unmorph",
		rank = settings.CommandRank,
		aliases = { "demorph", "human" },
		description = "Turns a morphed player back, where the morph stood, with their weapons.",
		server = "unmorphServer",
		args = {
			{
				name = "target",
				type = "string",
				required = false,
			},
		},
	})

	local outfits = Jloader.GetService("ClothingService"):GetNames()
	table.insert(outfits, "off")

	Konsole.define({
		name = "outfit",
		rank = settings.CommandRank,
		aliases = { "clothing", "wear", "dress" },
		description = "Dresses you in a clothing set from ServerStorage.Clothing, by number or name; 'outfit off' takes it off.",
		server = "outfitServer",
		args = {
			{
				name = "set",
				type = "string",
				required = true,
				suggestions = outfits,
			},
			{
				name = "target",
				type = "string",
				required = false,
			},
		},
	})

	Konsole.define({
		name = "arm",
		rank = settings.CommandRank,
		aliases = { "armnpcs", "dummyweapon", "equipnpcs" },
		description = "Hands every NPC in World.Live a weapon; Melee takes it away.",
		server = "armServer",
		args = {
			{
				name = "weapon",
				type = "string",
				required = true,
				suggestions = weaponNames(),
			},
		},
	})

	Konsole.define({
		name = "debug",
		rank = settings.CommandRank,
		aliases = { "debugmode", "dbg" },
		description = "Toggles debug mode: hitbox volumes, hit reports and status UI.",
		server = "debugServer",
		args = {
			{
				name = "state",
				type = "string",
				required = false,
				suggestions = { "on", "off", "toggle" },
			},
		},
	})

	Konsole.define({
		name = "aggro",
		rank = settings.CommandRank,
		aliases = { "aggressive", "attackdummy", "hostile" },
		description = "Makes every NPC in World.Live attack players, or stops them.",
		server = "aggroServer",
		args = {
			{
				name = "state",
				type = "string",
				required = false,
				suggestions = { "on", "off", "toggle" },
			},
		},
	})

	Konsole.define({
		name = "sound",
		rank = settings.CommandRank,
		aliases = { "sfx", "playsound" },
		description = "Plays a sound from Libraries.SoundLibrary on you by its path (Weapons.Dagger.Hit); 'sound stop' silences them.",
		server = "soundServer",
		args = {
			{
				name = "path",
				type = "string",
				required = true,
				suggestions = soundPaths(),
			},
		},
	})

	Konsole.define({
		name = "map",
		rank = settings.CommandRank,
		aliases = { "arena", "swapmap" },
		description = "Test mode: swaps to an arena, rebuilding its map around the platform; 'map clear' removes it; with nothing, lists arenas.",
		server = "mapServer",
		args = {
			{
				name = "arena",
				type = "string",
				required = false,
				suggestions = { "Forest", "Amphitheater", "City", "clear" },
			},
		},
	})

	Konsole.define({
		name = "loadmatch",
		rank = settings.CommandRank,
		aliases = { "match", "startmatch" },
		description = "Test mode: loads a match in an arena (else the current one): respawns the dead, builds or reuses its map, puts every player on a platform and makes them its tributes.",
		server = "loadMatchServer",
		args = {
			{
				name = "arena",
				type = "string",
				required = false,
				suggestions = { "Forest", "Amphitheater", "City" },
			},
		},
	})

	Konsole.define({
		name = "slain",
		rank = settings.CommandRank,
		aliases = { "killed", "killbanner" },
		description = "Shows you the 'KILLED <name>' line without killing anybody (slain Jae).",
		server = "slainServer",
		args = {
			{
				name = "name",
				type = "string",
				required = false,
			},
			{
				name = "head",
				type = "string",
				required = false,
				suggestions = { "head" },
			},
		},
	})

	Konsole.define({
		name = "opening",
		rank = settings.CommandRank,
		aliases = { "tributeroom", "openingscene" },
		description = "Plays the arena opening: stands you in a TributeRoom (the built arena's first, else the test one), closes the glass and lifts you to the top in first person. 'all' takes everyone (one per room), a number sets the rise's seconds; 'stop' resets the room and puts you back.",
		server = "openingServer",
		args = {
			{
				name = "action",
				type = "string",
				required = false,
				suggestions = { "all", "stop" },
			},
			{
				name = "seconds",
				type = "string",
				required = false,
			},
		},
	})

	Konsole.define({
		name = "testmode",
		rank = settings.CommandRank,
		aliases = { "test" },
		description = "Turns test mode (map swapping, holding players on the platform while a map builds) on, off or toggles it.",
		server = "testModeServer",
		args = {
			{
				name = "state",
				type = "string",
				required = false,
				suggestions = { "on", "off", "toggle" },
			},
		},
	})

	Konsole.define({
		name = "swarm",
		rank = settings.CommandRank,
		aliases = { "butterflies" },
		description = "Sends a butterfly swarm at a player (you, else the one named); it gathers ahead of them, settles on them and nibbles. Needs test mode, the Forest by day and a clear sky.",
		server = "swarmServer",
		args = {
			{
				name = "player",
				type = "string",
				required = false,
			},
		},
	})

	Konsole.define({
		name = "weather",
		rank = settings.CommandRank,
		aliases = { "setweather", "sky" },
		description = "Starts a weather for a number of seconds (else its longest spell), 'clear' ends it, 'strike' throws a lightning strike near someone; with nothing, says what's on. Needs test mode.",
		server = "weatherServer",
		args = {
			{
				name = "weather",
				type = "string",
				required = false,
				suggestions = { "Rain", "Thunderstorm", "AcidRain", "clear", "strike" },
			},
			{
				name = "seconds",
				type = "string",
				required = false,
			},
		},
	})

	Konsole.define({
		name = "disaster",
		rank = settings.CommandRank,
		aliases = { "disasters" },
		description = "Sets a disaster on a sector of the clock (1-12, else the one you stand in), 'stop' ends it; with nothing, says what is on and when the next is due. Needs test mode.",
		server = "disasterServer",
		args = {
			{
				name = "disaster",
				type = "string",
				required = false,
				suggestions = { "Wildfire", "stop" },
			},
			{
				name = "sector",
				type = "string",
				required = false,
				suggestions = { "here" },
			},
		},
	})

	Konsole.define({
		name = "time",
		rank = settings.CommandRank,
		aliases = { "clock", "settime" },
		description = "Sets the clock to an hour (0-24) or a time of day (day, night); with nothing, says where it is.",
		server = "timeServer",
		args = {
			{
				name = "hour",
				type = "string",
				required = false,
				suggestions = { "day", "night", "6", "12", "19", "0" },
			},
		},
	})

	Konsole.define({
		name = "border",
		rank = settings.CommandRank,
		aliases = { "shell", "zone" },
		description = "The arena's border: with nothing, where it is; 'here <radius>' raises one round you; 'raise <radius>' resizes it where it is; 'shrink <radius> [seconds]' closes it; 'off' takes it down.",
		server = "borderServer",
		args = {
			{
				name = "action",
				type = "string",
				required = false,
				suggestions = { "here", "raise", "shrink", "off" },
			},
			{
				name = "radius",
				type = "string",
				required = false,
			},
			{
				name = "seconds",
				type = "string",
				required = false,
			},
		},
	})

	Konsole.define({
		name = "glass",
		rank = settings.CommandRank,
		aliases = { "glasstest", "shatter" },
		description = "Breaks the nearest glass pane in front of you. 'shoot' sends a spear's flight along your view to break any glass it crosses; 'reset' puts all broken glass back.",
		server = "glassTestServer",
		args = {
			{
				name = "action",
				type = "string",
				required = false,
				suggestions = { "break", "shoot", "reset" },
			},
		},
	})

	Konsole.define({
		name = "carrier",
		rank = settings.CommandRank,
		aliases = { "heli", "retrieval" },
		description = "Drops a dead Dummy ahead of you and sends the retrieval carrier for it. 'aggro' sets the nearest carrier's turret on you, as if you had shot it.",
		server = "carrierServer",
		args = {
			{
				name = "action",
				type = "string",
				required = false,
				suggestions = { "aggro" },
			},
		},
	})

	Konsole.define({
		name = "archer",
		rank = settings.CommandRank,
		aliases = { "bowdummy", "whiz" },
		description = "Puts a bow Dummy ahead of you that keeps shooting past your head, near and far, without hurting you. 'hit' shoots at you, 'fire' shoots burning arrows at you, a number brings several, 'off' clears them.",
		server = "archerServer",
		args = {
			{
				name = "mode",
				type = "string",
				required = false,
				suggestions = { "miss", "hit", "fire", "off" },
			},
			{
				name = "count",
				type = "string",
				required = false,
			},
		},
	})

	Konsole.define({
		name = "fire",
		rank = settings.CommandRank,
		aliases = { "burn", "campfire" },
		description = "Puts a burning campfire ahead of you to light arrows and torches at. 'me' sets your arm on fire, or the part named after it ('fire me head', 'fire me all'), 'arrow' and 'torch' light what you hold, 'grass' burns the plant ahead of you, 'off' puts you out.",
		server = "fireServer",
		args = {
			{
				name = "what",
				type = "string",
				required = false,
				suggestions = { "camp", "me", "arrow", "off" },
			},
			{
				name = "part",
				type = "string",
				required = false,
				suggestions = { "head", "torso", "leftarm", "rightarm", "leftleg", "rightleg", "all" },
			},
		},
	})

	Konsole.define({
		name = "fall",
		rank = settings.CommandRank,
		aliases = { "drop", "falldamage" },
		description = "Drops you from that many studs up (30 when you give none), and says what the fall costs.",
		server = "fallServer",
		args = {
			{
				name = "studs",
				type = "string",
				required = false,
				suggestions = { "15", "20", "30", "45", "60", "75" },
			},
		},
	})

	Konsole.define({
		name = "course",
		rank = settings.CommandRank,
		aliases = { "parkour", "climbtest" },
		description = "Puts up a test course over the map and takes you to it: walls to run up, ledges and gaps to catch. 'off' takes it away and puts you back.",
		server = "courseServer",
		args = {
			{
				name = "course",
				type = "string",
				required = false,
				suggestions = courseNames(),
			},
		},
	})

	Konsole.define({
		name = "bordertest",
		rank = settings.CommandRank,
		aliases = { "testborder", "shelltest" },
		description = "Sets up a border test: a shell just ahead of you, a Dummy inside to ricochet throws at, and a spear. 'pulse [count]' plays pulses in front of you; 'shrink [seconds]' closes it on you; 'off' clears it all.",
		server = "borderTestServer",
		args = {
			{
				name = "action",
				type = "string",
				required = false,
				suggestions = { "pulse", "shrink", "off" },
			},
			{
				name = "amount",
				type = "string",
				required = false,
			},
		},
	})

	Konsole.define({
		name = "tributes",
		rank = settings.CommandRank,
		aliases = { "alive", "cannon" },
		description = "Says how many tributes are alive in each arena; 'cannon' fires a test cannon to the current arena.",
		server = "tributesServer",
		args = {
			{
				name = "action",
				type = "string",
				required = false,
				suggestions = { "cannon" },
			},
		},
	})

	Konsole.define({
		name = "clearnpcs",
		rank = settings.CommandRank,
		aliases = { "clearnpc", "cleardummies", "despawn" },
		description = "Removes every NPC the console spawned.",
		server = "clearNpcsServer",
	})

	Konsole.host(Implementations)
end

return KonsoleService
