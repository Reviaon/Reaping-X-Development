local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require("@self/Config")
local Settings = require("@self/Body/Settings")
local Types = require("@self/Types")
local WaterBody = require("@self/Body/WaterBody")

local StylizedWater = {}
StylizedWater.Assets = require("@self/Assets")
StylizedWater.Config = Config
StylizedWater.Bodies = {} :: { [BasePart]: Types.WaterBody }
StylizedWater.Revision = 0
StylizedWater.Rise = 0
StylizedWater.Storm = 0
StylizedWater.Sea = 0
StylizedWater.Shown = true

local connections: { RBXScriptConnection } = {}
local surveys: { [BasePart]: RBXScriptConnection } = {}
local pending: { [BasePart]: number } = {}
local serial = 0
local frame = 0
local stepped: number? = nil

local function measure()
	local rise = 0
	for _, body in StylizedWater.Bodies do
		rise = math.max(rise, body.Reach)
	end
	StylizedWater.Rise = rise
end

function StylizedWater.Create(part: BasePart, overrides: { [string]: any }?): Types.WaterBody?
	if StylizedWater.Bodies[part] or pending[part] then
		return StylizedWater.Bodies[part]
	end
	serial += 1
	local request = serial
	pending[part] = request
	local ok, result = pcall(function()
		return WaterBody.new(part, Settings.Resolve(part, overrides))
	end)
	if pending[part] ~= request then
		if ok then
			result:Destroy()
		end
		return nil
	end
	pending[part] = nil
	if not ok then
		warn(`[StylizedWater] {part:GetFullName()}: {result}`)
		return nil
	end
	if not part:IsDescendantOf(game) then
		result:Destroy()
		return nil
	end
	result:Mount()
	result:SetStorm(StylizedWater.Sea)
	result:SetShown(StylizedWater.Shown)
	StylizedWater.Bodies[part] = result
	measure()
	return result
end

function StylizedWater.Refresh(part: BasePart)
	local old = StylizedWater.Bodies[part]
	if pending[part] then
		repeat
			task.wait()
		until not pending[part]
		old = StylizedWater.Bodies[part]
	end
	if not old then
		return
	end
	serial += 1
	local request = serial
	pending[part] = request
	local ok, result = pcall(function()
		return WaterBody.new(part, Settings.Resolve(part))
	end)
	if pending[part] ~= request or StylizedWater.Bodies[part] ~= old then
		if ok then
			result:Destroy()
		end
		return
	end
	pending[part] = nil
	if not ok then
		warn(`[StylizedWater] {part:GetFullName()}: {result}`)
		return
	end
	old:Destroy()
	result:Mount()
	result:SetStorm(StylizedWater.Sea)
	result:SetShown(StylizedWater.Shown)
	StylizedWater.Bodies[part] = result
	measure()
end

function StylizedWater.Remove(part: BasePart)
	pending[part] = nil
	local body = StylizedWater.Bodies[part]
	if body then
		StylizedWater.Bodies[part] = nil
		body:Destroy()
		measure()
	end
end

function StylizedWater.Rebuild(part: BasePart)
	StylizedWater.Remove(part)
	task.spawn(StylizedWater.Create, part)
end

function StylizedWater.Step()
	frame += 1
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local now = Workspace:GetServerTimeNow()
	local focus = camera.CFrame.Position
	local elapsed = if stepped then math.max(0, now - stepped) else 0
	stepped = now
	local target, sea = StylizedWater.Storm, StylizedWater.Sea
	if sea ~= target then
		sea = if target > sea then math.min(target, sea + Config.StormBuild * elapsed) else math.max(target, sea - Config.StormSettle * elapsed)
		StylizedWater.Sea = sea
		for _, body in StylizedWater.Bodies do
			body:SetStorm(sea)
		end
	end
	local shaped = false
	for _, body in StylizedWater.Bodies do
		if body:Update(now, focus, frame) then
			shaped = true
		end
	end
	if shaped then
		StylizedWater.Revision += 1
	end
end

function StylizedWater.SetStorm(amount: number)
	StylizedWater.Storm = math.clamp(amount, 0, 1)
end

function StylizedWater.SetShown(shown: boolean)
	if StylizedWater.Shown == shown then
		return
	end
	StylizedWater.Shown = shown
	for _, body in StylizedWater.Bodies do
		body:SetShown(shown)
	end
end

function StylizedWater.SurfaceAt(point: Vector3): (number?, Vector3?)
	for _, body in StylizedWater.Bodies do
		local height, normal = body:SurfaceAt(point)
		if height then
			return height, normal
		end
	end
	return nil, nil
end

function StylizedWater.RestAt(point: Vector3, reach: number): (number?, Vector3?)
	for _, body in StylizedWater.Bodies do
		local height, up = body:RestAt(point, reach)
		if height then
			return height, up
		end
	end
	return nil, nil
end

function StylizedWater.Start(tag: string?)
	if #connections > 0 then
		return
	end
	local tagName = tag or Config.Tag
	local function bind(instance: Instance)
		if instance:IsA("BasePart") then
			task.spawn(StylizedWater.Create, instance)
			surveys[instance] = instance:GetAttributeChangedSignal(Config.ShoreAttribute):Connect(function()
				StylizedWater.Refresh(instance)
			end)
		end
	end
	local function unbind(part: BasePart)
		if surveys[part] then
			surveys[part]:Disconnect()
			surveys[part] = nil
		end
		StylizedWater.Remove(part)
	end
	for _, instance in CollectionService:GetTagged(tagName) do
		bind(instance)
	end
	table.insert(connections, CollectionService:GetInstanceAddedSignal(tagName):Connect(bind))
	table.insert(connections, CollectionService:GetInstanceRemovedSignal(tagName):Connect(function(instance)
		if instance:IsA("BasePart") then
			unbind(instance)
		end
	end))
	table.insert(connections, RunService.PreRender:Connect(StylizedWater.Step))
end

function StylizedWater.Stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	for _, connection in surveys do
		connection:Disconnect()
	end
	table.clear(connections)
	table.clear(surveys)
	table.clear(pending)
	for part in StylizedWater.Bodies do
		StylizedWater.Remove(part)
	end
end

return StylizedWater

