local Config = require("../Config")
local Ember = require("./Ember")

local Nock = {}

local function pieceOf(Character: Model, state, part: string): BasePart?
	local piece = state.piece

	if piece and piece.Parent == Character and piece:FindFirstChild(part) then return piece end

	state.piece = nil

	for _, child in Character:GetChildren() do
		if child:IsA("BasePart") and child:GetAttribute("RigPart") and child:FindFirstChild(part) then
			state.piece = child
			return child
		end
	end

	return nil
end

local function gripOf(arrow: BasePart): CFrame
	local grip = arrow:FindFirstChild(Config.Grip)
	return if grip and grip:IsA("Attachment") then grip.CFrame else CFrame.identity
end

local function weldFor(state, piece: BasePart, arrow: BasePart, offset: CFrame): Weld
	local weld = state.weld
	if weld and weld.Parent == arrow then return weld end

	for _, child in piece:GetChildren() do
		if child:IsA("WeldConstraint") and child.Part1 == arrow then
			child.Enabled = false
			state.heldWeld = child
		end
	end

	weld = Instance.new("Weld")
	weld.Name = Config.NockWeld
	weld.Part0 = piece
	weld.Part1 = arrow
	weld.C0 = offset
	weld.C1 = gripOf(arrow)
	weld.Parent = arrow

	state.weld = weld

	return weld
end

local function motorFor(state, piece: BasePart, arrow: BasePart): Motor6D?
	local motor = state.motor
	if motor and motor.Parent and motor.Part1 == arrow then return motor end

	state.motor = nil

	for _, descendant in piece:GetDescendants() do
		if descendant:IsA("Motor6D") and descendant.Part1 == arrow then
			state.motor = descendant
			return descendant
		end
	end

	return nil
end

function Nock.Arrow(state, projectile): BasePart?
	local nock = projectile.nock
	local arrow = state.piece and typeof(nock) == "table" and state.piece:FindFirstChild(nock.part or "")

	return if arrow and arrow:IsA("BasePart") then arrow else nil
end

function Nock.Update(Character: Model, state, projectile)
	state.shown = false

	local nock = projectile.nock
	if typeof(nock) ~= "table" or typeof(nock.part) ~= "string" then return end

	local piece = pieceOf(Character, state, nock.part)
	if not piece then return end

	local arrow = piece:FindFirstChild(nock.part)
	local idle = piece:FindFirstChild(nock.idle or "")
	local aim = piece:FindFirstChild(nock.aim or "") or idle
	if not arrow or not arrow:IsA("BasePart") or not idle or not idle:IsA("Attachment") then return end

	local reload = nock.reload and Character:FindFirstChild(nock.reload, true)
	local motor = motorFor(state, piece, arrow)

	local host, offset, visible = piece, idle.CFrame, state.nocked
	local progress = if state.phase == "Idle" then 0 else math.clamp((os.clock() - state.phaseStart) / state.clipLength, 0, 1)

	if state.phase == "Drawing" then
		offset, visible = idle.CFrame:Lerp(aim.CFrame, progress), true
	elseif state.phase == "Holding" then
		offset, visible = aim.CFrame, true
	elseif state.phase == "Firing" then
		offset, visible = aim.CFrame, not state.released
	elseif state.phase == "Reloading" then
		visible = if state.nockMarked ~= nil then state.nockMarked else progress >= (nock.reappear_at or 0)

		if reload and reload:IsA("Attachment") and reload.Parent:IsA("BasePart") then
			host, offset = reload.Parent, reload.CFrame
		end
	end

	state.shown = visible
	arrow.LocalTransparencyModifier = if visible then 0 else 1
	Ember.Update(Character, state, arrow)

	local animated = motor ~= nil and host == piece

	if motor and motor.Enabled ~= animated then
		motor.Enabled = animated
	end

	if animated then
		if state.weld and state.weld.Enabled then
			state.weld.Enabled = false
		end

		return
	end

	local weld = weldFor(state, piece, arrow, offset)

	if not weld.Enabled then
		weld.Enabled = true
	end

	if weld.Part0 ~= host then
		weld.Part0 = host
	end

	weld.C0 = offset
end

function Nock.Reset(state)
	if state.weld then
		state.weld:Destroy()
	end

	if state.heldWeld and state.heldWeld.Parent then
		state.heldWeld.Enabled = true
	end

	if state.motor and state.motor.Parent then
		state.motor.Enabled = true
	end

	Ember.Drop(state)

	state.piece = nil
	state.weld = nil
	state.heldWeld = nil
	state.motor = nil
end

return Nock
