local Config = require("./Config")
local Geometry = require("./Geometry")
local Round = require("./Round")

local Route = {}

function Route.Clear(nav)
	nav.Waypoints = nil
	nav.Index = nil
	nav.Goal = nil
end

function Route.Adopt(nav, waypoints: { PathWaypoint }, goal: Vector3)
	if #waypoints < 2 then
		Route.Clear(nav)
		return
	end

	nav.Waypoints = waypoints
	nav.Index = 2
	nav.Goal = goal
end

function Route.Follow(nav, mob, position: Vector3, settings): (Vector3?, boolean)
	local waypoints = nav.Waypoints
	local least = math.max(settings.waypoint_reach, mob.Body.Radius + Config.WaypointMargin)
	local reach = mob:Reach(least)
	local index = nav.Index

	while index <= #waypoints do
		local away = Geometry.Planar(waypoints[index].Position, position)
		if away > reach then break end
		if away > least and index < #waypoints and not Round.Clear(mob, waypoints[index + 1].Position) then break end

		index += 1
	end

	while index < #waypoints and Geometry.Planar(waypoints[index + 1].Position, position) < Geometry.Planar(waypoints[index].Position, position) do
		index += 1
	end

	local advanced = index ~= nav.Index
	nav.Index = index

	if index > #waypoints then
		Route.Clear(nav)
		return nil, advanced
	end

	return waypoints[index].Position, advanced
end

function Route.End(nav): Vector3?
	local waypoints = nav.Waypoints
	return if waypoints then waypoints[#waypoints].Position else nil
end

return Route
