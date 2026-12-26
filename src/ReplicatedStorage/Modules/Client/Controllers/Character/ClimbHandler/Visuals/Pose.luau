local Jloader = require("@game/ReplicatedStorage/JLoader")
local Types = require("../Types")

type Node = Types.Node
type Side = Types.Side

type Arm = { Joint: Motor6D, Rest: CFrame, Reach: number, Weight: number, Taking: { From: number, Clock: number }?, Grip: Vector3? }

return function(ClimbHandler)
	local Settings = ClimbHandler.Settings
	local Torso = Settings.Torso
	local Hands = Settings.Hands
	local View = Settings.View

	local function follow(rate: number, deltaTime: number): number
		return 1 - math.exp(-rate * deltaTime)
	end

	local function smooth(share: number): number
		return share * share * (3 - 2 * share)
	end

	local function same(a: CFrame, b: CFrame): boolean
		return a:FuzzyEq(b, 1e-3)
	end

	function ClimbHandler:_initPose()
		local character: Model = self.Character
		local root: BasePart = self.Root
		local joint = root:FindFirstChild("RootJoint")
		local torso = character:FindFirstChild("Torso")
		local arms: { [Side]: Arm } = {}

		for _, side: Side in { "Left", "Right" } :: { Side } do
			local shoulder = torso and torso:FindFirstChild(side .. " Shoulder")
			local limb = character:FindFirstChild(side .. " Arm")

			if shoulder and shoulder:IsA("Motor6D") and limb and limb:IsA("BasePart") then
				arms[side] = { Joint = shoulder, Rest = shoulder.C0, Reach = limb.Size.Y / 2, Weight = 0 }
			end
		end

		self.Pose = {
			Joint = if joint and joint:IsA("Motor6D") then joint else nil,
			Arms = arms,
			Bent = false,
			Claimed = false,
			Last = root.Position,
			Velocity = Vector3.zero,
			Roll = 0,
			Weight = 0,
			Slant = 0,
			Lead = Vector2.zero,
		}
	end

	--@ The shoulders are read as they stand when a climb begins, since a drawn bow may have turned them before. Still bent from the last climb, they aren't at rest
	function ClimbHandler:_restArms()
		if self.Pose.Bent then return end

		for _, arm: Arm in self.Pose.Arms do
			arm.Rest = arm.Joint.C0
		end
	end

	function ClimbHandler:_stepPose(deltaTime: number)
		local pose = self.Pose
		if not pose or not self.Root.Parent then return end

		local dt = math.max(deltaTime, 1e-4)
		local position = self.Root.Position

		pose.Velocity = pose.Velocity:Lerp((position - pose.Last) / dt, follow(Torso.Smooth, dt))
		pose.Last = position

		if self.Active or pose.Claimed then
			self:_stepTorso(pose, dt)
		end

		if self.Active or pose.Bent then
			self:_stepArms(pose, dt)
		end

		self:_stepView(pose, dt)
	end

	function ClimbHandler:_stepTorso(pose, dt: number)
		local flying = self.Active and (self.State == "Dyno" or self.State == "Run")
		local slant = 0
		local move: Types.Move? = self.Move

		if self.Active and move and move.Kind == "Reach" then
			local across = move.To.Position - move.From.Position
			local way = if across.Magnitude > 1e-3 then across.Unit else Vector3.yAxis

			slant = -2 * way:Dot(move.From.Right) * math.abs(way.Y) * math.sin(math.pi * move.Alpha) * Torso.Step
		end

		pose.Slant += (slant - pose.Slant) * follow(Torso.StepRate, dt)
		if slant == 0 and math.abs(pose.Slant) < 1e-3 then pose.Slant = 0 end

		if flying then
			local along = self.Root.CFrame:VectorToObjectSpace(pose.Velocity)

			if Vector2.new(along.X, along.Y).Magnitude > Torso.Least then
				local angle = math.atan2(along.X, along.Y)
				local off = math.abs(angle)
				local lean = if off <= Torso.Cone then off else Torso.Cone * math.max(1 - (off - Torso.Cone) / Torso.ConeFade, 0)

				pose.Roll += (-math.sign(angle) * lean - pose.Roll) * follow(Torso.Rate, dt)
			end
		end

		pose.Weight = math.clamp(pose.Weight + (if flying then dt / Torso.Engage else -dt / Torso.Release), 0, 1)

		if pose.Weight <= 0 and pose.Slant == 0 then
			self:_dropTorso()
			return
		end

		local joint: Motor6D? = pose.Joint
		local character: Model = self.Character
		if not joint or not joint.Parent then return end

		local owner = character:GetAttribute(Torso.Owner)
		if owner ~= nil and owner ~= Torso.Name then return end

		if owner == nil then
			character:SetAttribute(Torso.Owner, Torso.Name)
			pose.Claimed = true
			pose.Base = nil
			return
		end

		if not pose.Base or not pose.Written or not same(joint.C0, pose.Written) then
			pose.Base = joint.C0
		end

		local base: CFrame = pose.Base
		pose.Written = CFrame.new(base.Position) * CFrame.Angles(0, 0, pose.Roll * smooth(pose.Weight) + pose.Slant) * base.Rotation
		joint.C0 = pose.Written
	end

	--@ The joint is only borrowed while the body is tipped: whoever leans it on foot gets it back at once
	function ClimbHandler:_dropTorso()
		local pose = self.Pose
		if not pose.Claimed then return end

		local joint: Motor6D? = pose.Joint

		if joint and joint.Parent and pose.Base and pose.Written and same(joint.C0, pose.Written) then
			joint.C0 = pose.Base
		end

		pose.Claimed = false
		pose.Base, pose.Written = nil, nil
		pose.Roll, pose.Weight, pose.Slant = 0, 0, 0

		if self.Character and self.Character:GetAttribute(Torso.Owner) == Torso.Name then
			self.Character:SetAttribute(Torso.Owner, nil)
		end
	end

	--@ The hold a hand goes to now and how much of it is held: the old one until it lifts, none in the air, the new one as it lands
	function ClimbHandler:_handOn(side: Side): (Node?, number, any)
		if not self.Active or self.Flight or self.PullUp or self.Run then return nil, 0, nil end

		local step: Types.Step? = self.Step

		if step then
			if self.State == "Reach" then return nil, 0, nil end

			local at = (os.clock() - step.Started) / step.Total
			local hand = if side == step.Lead then step.Hands.Lead else step.Hands.Trail

			if at < hand.Lift then return step.From, 1, step end
			if at >= hand.Plant then return step.To, 1, step end
			if at < hand.Lift + hand.Out then return step.From, 1 - smooth((at - hand.Lift) / hand.Out), step end
			if at >= hand.Plant - hand.In then return step.To, smooth((at - hand.Plant + hand.In) / hand.In), step end

			return step.To, 0, step
		end

		if self.State == "Catch" then return self.Node, self:_gripOf(side), self.Catch end
		if self.State ~= "Hang" then return nil, 0, nil end

		local on = self.Move and self.Move.Rest or self.Node

		return on, 1, on
	end

	function ClimbHandler:_stepArms(pose, dt: number)
		local joint: Motor6D? = pose.Joint
		if not joint or not joint.Parent then return end

		local torso = self.Root.CFrame * joint.C0 * joint.Transform * joint.C1:Inverse()
		local bent = false
		local told = self.Step ~= nil or self.State == "Catch" --@ The clip says how much of a hand is on

		for side: Side, arm: Arm in pose.Arms do
			local node, want, source = self:_handOn(side)
			local changed = pose["Source" .. side] ~= source

			pose["Source" .. side] = source

			if changed then
				arm.Taking = if self.State ~= "Catch" and want > arm.Weight + 1e-3 then { From = arm.Weight, Clock = 0 } else nil
			end

			if arm.Taking then
				arm.Taking.Clock += dt

				local share = math.clamp(arm.Taking.Clock / Hands.Take, 0, 1)
				arm.Weight = arm.Taking.From + (want - arm.Taking.From) * smooth(share)

				if share >= 1 then
					arm.Taking = nil
				end
			elseif told and node then
				arm.Weight = want
			else
				arm.Weight += (want - arm.Weight) * follow(Hands.Rate, dt)
			end

			if want == 0 and arm.Weight < 1e-3 then
				arm.Weight = 0
			end

			if node then
				arm.Grip = node.Position + node.Right * (if side == "Right" then Hands.Spread else -Hands.Spread)
			end

			if arm.Weight > 0 and arm.Grip then
				bent = true
				self:_bend(arm, torso, arm.Grip)
			elseif arm.Joint.Parent then
				arm.Joint.C0 = arm.Rest
			end
		end

		pose.Bent = bent
	end

	function ClimbHandler:_bend(arm: Arm, torso: CFrame, grip: Vector3)
		local joint = arm.Joint
		if not joint.Parent then return end

		local limb = torso * arm.Rest * joint.Transform * joint.C1:Inverse()
		local pivot = (torso * arm.Rest).Position
		local hand = limb * Vector3.new(0, -arm.Reach, 0)
		local shift = grip - hand

		if shift.Magnitude > Hands.Shift then
			shift = shift.Unit * Hands.Shift
		end

		local from, to = hand - pivot, hand + shift - pivot
		local axis = from:Cross(to)
		if axis.Magnitude < 1e-6 then return end

		local angle = math.acos(math.clamp(from.Unit:Dot(to.Unit), -1, 1))
		local turned = CFrame.new(pivot) * CFrame.fromAxisAngle(axis.Unit, angle) * CFrame.new(-pivot) * limb

		joint.C0 = arm.Rest:Lerp(torso:Inverse() * turned * joint.C1 * joint.Transform:Inverse(), arm.Weight)
	end

	function ClimbHandler:_stepView(pose, dt: number)
		local camera = workspace.CurrentCamera
		local handler = Jloader.GetHandler("CameraHandler")
		if not camera or not handler then return end

		local lead: Vector2 = pose.Lead
		if not self.Active and lead == Vector2.zero then return end

		local wanted = Vector2.zero
		local node: Node? = if self.Active then self:_target() else nil

		if node then
			local way = camera.CFrame:VectorToObjectSpace(self:_hangPoint(node) - self.Root.Position) * View.Share
			wanted = Vector2.new(way.X, way.Y)

			if wanted.Magnitude > View.Max then
				wanted = wanted.Unit * View.Max
			end
		end

		lead = lead:Lerp(wanted, follow(if wanted.Magnitude > lead.Magnitude then View.In else View.Out, dt))

		if not self.Active and lead.Magnitude < 0.01 then
			lead = Vector2.zero
		end

		pose.Lead = lead
		handler:HoldOffset(View.Hold, if lead == Vector2.zero then nil else Vector3.new(lead.X, lead.Y, 0))
	end

	function ClimbHandler:_dropPose()
		if not self.Pose then return end

		self:_dropTorso()

		for _, arm: Arm in self.Pose.Arms do
			arm.Weight = 0
			arm.Taking = nil

			if self.Pose.Bent and arm.Joint.Parent then
				arm.Joint.C0 = arm.Rest
			end
		end

		self.Pose.Bent = false
	end
end
