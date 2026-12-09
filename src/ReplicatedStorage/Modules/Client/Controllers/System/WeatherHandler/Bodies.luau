local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Jloader = require(ReplicatedStorage:WaitForChild("JLoader"))

local EnvironmentLibrary = require("@game/ReplicatedStorage/Libraries/EnvironmentLibrary")

local Config = require("./Config")

local Bodies = {}

type Worn = { Name: string, Emitters: { ParticleEmitter }, On: boolean }

local Attributes = EnvironmentLibrary.Attributes

local worn: { [Model]: Worn } = {}
local watched: { [Model]: RBXScriptConnection } = {}
local warned: { [string]: boolean } = {}

local function find(root: Instance, path: { string }): Instance?
	local found: Instance? = root

	for _, segment in path do
		found = found and found:FindFirstChild(segment)
	end

	return found
end

local function kit(name: string): Instance?
	local kits = find(ReplicatedStorage, Config.Kits)
	local bodies = kits and kits:FindFirstChild("Bodies")
	local found = bodies and bodies:FindFirstChild(name)

	if not found and not warned[name] then
		warned[name] = true
		warn(`[WeatherHandler] No body effect "{name}" under {table.concat(Config.Kits, ".")}.Bodies`)
	end

	return found
end

local function switch(entry: Worn, on: boolean)
	if entry.On == on then return end

	entry.On = on

	for _, emitter in entry.Emitters do
		emitter.Enabled = on
	end
end

local function strip(character: Model, fade: boolean)
	local entry = worn[character]
	if not entry then return end

	worn[character] = nil
	switch(entry, false)

	for _, emitter in entry.Emitters do
		if fade then
			task.delay(Config.Bodies.Fade, emitter.Destroy, emitter)
		else
			emitter:Destroy()
		end
	end
end

local function near(character: Model, camera: Camera?): boolean
	local root = character:FindFirstChild("HumanoidRootPart")
	if not camera or not root or not root:IsA("BasePart") then return false end

	local range = Config.Bodies.Range * Jloader.GlobalFunctions.Detail.Lerp(Config.Bodies.Least, 1)

	return (root.Position - camera.CFrame.Position).Magnitude <= range
end

local function dress(character: Model, name: string)
	local source = kit(name)
	if not source then return end

	local entry: Worn = { Name = name, Emitters = {}, On = false }

	for _, part in source:GetChildren() do
		local limb = character:FindFirstChild(part.Name)

		if part:IsA("BasePart") and limb and limb:IsA("BasePart") then
			for _, template in part:GetChildren() do
				if template:IsA("ParticleEmitter") then
					local emitter = template:Clone()
					emitter.Enabled = false
					emitter.Parent = limb
					table.insert(entry.Emitters, emitter)
				end
			end
		end
	end

	worn[character] = entry
	switch(entry, near(character, workspace.CurrentCamera))
end

local function update(character: Model)
	local name = character:GetAttribute(Attributes.Weathered)
	local entry = worn[character]

	if entry and entry.Name ~= name then
		strip(character, true)
	end

	if type(name) == "string" and not worn[character] then
		dress(character, name)
	end
end

local function watch(character: Instance)
	if not character:IsA("Model") or watched[character] then return end

	watched[character] = character:GetAttributeChangedSignal(Attributes.Weathered):Connect(function()
		update(character)
	end)

	update(character)
end

local function forget(character: Instance)
	if not character:IsA("Model") then return end

	if watched[character] then
		watched[character]:Disconnect()
		watched[character] = nil
	end

	strip(character, false)
end

function Bodies.Run()
	local live: Instance? = workspace

	for _, segment in Config.Live do
		live = live and live:WaitForChild(segment, 30)
	end

	if not live then return end

	live.ChildAdded:Connect(watch)
	live.ChildRemoved:Connect(forget)

	for _, character in live:GetChildren() do
		watch(character)
	end

	while true do
		task.wait(Config.Bodies.Poll)

		local camera = workspace.CurrentCamera

		for character, entry in worn do
			switch(entry, near(character, camera))
		end
	end
end

return Bodies
