local Navigator = {}

function Navigator.Of(mob)
	local nav = mob.Navigator

	if not nav then
		nav = {
			StuckSince = 0,
			NextRequestAt = 0,
			Reach = setmetatable({}, { __mode = "k" }),
		}
		mob.Navigator = nav
	end

	return nav
end

return Navigator
