--[[@
	**Path**: how a wolf finds its way (`MobService/Path`); what is left out comes from `Defaults.path`
	- **Its head reaches 12 studs** past its hips, so it needs more room and more warning than most
]]
return {
	clearance = 1.75, --@ Studs it keeps from trunks and corners on a path, past its own width
	probe_range = 24, --@ Studs past its body it looks for something in the way
	probe_scale = 0.9,
}
