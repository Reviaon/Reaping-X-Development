local Clip = {}

function Clip.Play(mob, vault, airtime: number): AnimationTrack?
	if not vault.animation then return nil end

	local lift = vault.lift or 0
	local speed = if vault.land then math.max(vault.land - lift, 0.05) / airtime else 1

	return mob.Animation:PlayAction(vault.animation, speed, lift)
end

function Clip.Stop(mob, vault)
	if vault.animation then
		mob.Animation:Stop(vault.animation, vault.blend)
	end
end

return Clip
