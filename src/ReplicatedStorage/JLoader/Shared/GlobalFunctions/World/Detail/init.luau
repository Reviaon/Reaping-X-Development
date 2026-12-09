local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require("@self/Config")

local Detail = {}

Detail.Scale = 1

local frames, elapsed, age, raiseAfter, low = 0, 0, 0, 0, 0

function Detail.Lerp(least: number, full: number): number
	return least + (full - least) * Detail.Scale
end

function Detail.Count(full: number, share: number, least: number?): number
	return math.max(math.floor(full * Detail.Lerp(share, 1) + 0.5), least or 0)
end

local function judge()
	local player = Players.LocalPlayer
	local limit = math.clamp(tonumber(player and player:GetAttribute(Config.LimitAttribute)) or 1, 0, 1)
	local scale = Detail.Scale
	local rate = frames / elapsed

	if not Config.Enabled then
		scale = 1
	elseif age >= Config.Warmup then
		if rate < Config.Floor then
			low += 1

			if low >= Config.Patience then
				scale -= Config.Drop
				raiseAfter = age + Config.RaiseWait
			end
		else
			low = 0

			if rate > Config.Ceiling and age >= raiseAfter then
				scale += Config.Raise
			end
		end
	end

	Detail.Scale = math.clamp(scale, math.min(Config.Min, limit), limit)

	if player and player:GetAttribute(Config.ScaleAttribute) ~= Detail.Scale then
		player:SetAttribute(Config.ScaleAttribute, Detail.Scale)
	end
end

if RunService:IsClient() then
	RunService.RenderStepped:Connect(function(deltaTime: number)
		frames += 1
		elapsed += deltaTime
		age += deltaTime

		if elapsed >= Config.Interval then
			judge()
			frames, elapsed = 0, 0
		end
	end)
end

return Detail
