local Animations = game:GetService("ReplicatedStorage"):WaitForChild("Storage"):WaitForChild("Animations")

local Clips = {}

local HEARD = 0.5 --@ Weight a clip is headed for before it counts

local ids: { [string]: string } = {} --@ Clip name -> animation id

local function idOf(name: string): string?
	if ids[name] then return ids[name] end

	local animation = Animations:FindFirstChild(name, true)

	if animation and animation:IsA("Animation") then
		ids[name] = animation.AnimationId
	end

	return ids[name]
end

--@ The first of the named clips a body is playing, and what is listed under it. Clips reach every client, so nothing else has to be told.
function Clips.Playing<T>(humanoid: Humanoid, named: { [string]: T }): (AnimationTrack?, T?)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then return nil, nil end

	for _, track in animator:GetPlayingAnimationTracks() do
		local id = track.Animation and track.Animation.AnimationId
		if not id or track.WeightTarget <= HEARD then continue end

		for name, entry in named do
			if idOf(name) == id then return track, entry end
		end
	end

	return nil, nil
end

return Clips
