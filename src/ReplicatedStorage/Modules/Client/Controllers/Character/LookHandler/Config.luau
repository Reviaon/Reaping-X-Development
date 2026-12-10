return {
	Attribute = "Look", --@ Character attribute (Vector2: yaw from the root, world pitch, in degrees) the server sets from each player's camera
	Host = "Torso", --@ Part holding the neck joint
	Joint = "Neck", --@ Motor6D turned on top of the animation

	MaxYaw = 70, --@ Degrees the head turns left or right of the torso at most
	MaxUp = 40, --@ Degrees the head tips up at most
	MaxDown = 35, --@ Degrees the head tips down at most
	BackYaw = 120, --@ Once the camera looks further round than this from the torso's front, the head turns back ahead instead of straining over the shoulder

	Rate = 9, --@ How quickly the head follows; higher is snappier
	FadeRate = 6, --@ How quickly the head eases in and out when turning is switched off or back on

	Range = 80, --@ Studs from the camera that other players' heads follow their look
	LeastRange = 0.35, --@ Share of Range kept at the lowest Detail scale

	Off = { IsRagdolled = true, IsDiving = true, IsSwimming = true }, --@ While any of these holds, the head eases back to the animation

	Send = {
		Interval = 0.1, --@ Fewest seconds between look updates to the server
		Step = 3, --@ Degrees the look must change before it's sent
		Settle = 0.4, --@ Seconds after which any smaller change is sent, so the last angle lands
	},
}
