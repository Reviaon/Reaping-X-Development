--[[@
	**Ember**: the flame on a lit arrow while it is on the string, on this player's bow and everyone else's
	- **`Update`** follows the server's `Fire.Config.Lit` and whether the arrow is showing. The flame sinks over the arrow's last seconds, so an archer sees it is about to go out
	- **`Dip`** asks for this player's arrow to be lit once its tip has been held in a fire (`Config.Dip` seconds) while drawing or at full draw, so just standing by one doesn't light it
]]
local Fire = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/World/Fire")
local Flames = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/Flames")
local ProjectileService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Combat/ProjectileService")
local SoundService = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Effects/SoundService")
local Jloader = require("@game/ReplicatedStorage/JLoader")

local Config = require("../Config")

local Ember = {}

function Ember.Drop(state, gone: boolean?)
	local flame = state.flame
	if not flame then return end

	if flame.Root.Parent == state.flameOn then
		if gone then
			Flames.Cut(flame)
		else
			Flames.Drop(flame, true)
		end
	end

	state.flame = nil
	state.flameOn = nil
end

function Ember.Update(Character: Model, state, arrow: BasePart)
	local lit = Fire.IsLit(Character)
	local caught = lit and not state.litAt

	state.litAt = if lit then state.litAt or os.clock() else nil

	if not state.shown or not lit then
		Ember.Drop(state, not state.shown)
		return
	end

	if not state.flame or state.flame.Root.Parent ~= arrow then
		state.flame = Flames.Take("Arrow", arrow, ProjectileService.Head(arrow))
		state.flameOn = arrow
	end

	if not state.flame then return end

	Flames.Strength(state.flame, math.max((state.litAt + Fire.Config.Arrow - os.clock()) / Config.Gutter.Time, Config.Gutter.Least))

	if caught then
		Flames.Catch(state.flame)
		SoundService:TryPlay(Config.LitSound, { Parent = arrow })
	end
end

function Ember.Dip(Character: Model, state, projectile, dt: number)
	local nock = projectile.nock
	local arrow = state.piece and state.shown and typeof(nock) == "table" and state.piece:FindFirstChild(nock.part)

	local aiming = state.phase == "Drawing" or state.phase == "Holding"

	if not aiming or projectile.flammable ~= true or not arrow or not arrow:IsA("BasePart") or Fire.IsLit(Character) or not Fire.Touching(ProjectileService.Tip(arrow).Position) then
		state.dipped = 0
		return
	end

	state.dipped = (state.dipped or 0) + dt

	if state.dipped >= Config.Dip then
		state.dipped = 0
		Jloader.GetHandler("FireHandler"):Light()
	end
end

return Ember
