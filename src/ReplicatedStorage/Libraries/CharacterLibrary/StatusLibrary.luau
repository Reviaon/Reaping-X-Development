return{
	DefaultChecks = { "IsStunned", "IsSprinting", "IsDiving"},
	HitImmune = { "IsRagdolled", "IFrames", "InPairScene", "IsCarrying", "InOpening" },
	MeleeImmune = { "IsRecovering" }, --@ Shield from melee only (getting up): shots, throws and grabs still land, and break it
	--@ Status -> the HitImmune statuses it lifts while held: a chokehold leaves both bodies hittable
	HitExposed = {
		IsChoking = { "InPairScene", "IsCarrying" },
		IsChoked = { "InPairScene" },
	},
	HitYield = { "IsStunned", "GuardBroken", "IsGrappled", "IsChoked" },
	HitGuard = { "IsGuarding" },
	ActionLock = { "IsPushing", "IsSprintPushing", "IsTackling", "InPairScene", "IsCarrying", "IsGettingUp", "InOpening" },
	CombatLock = { "IsSwimming", "IsClimbing", "IsPlacing" }, --@ No attack, push, tackle, shot or block starts under these, and one under way is dropped; movement (sprint) still works

	PropertyModes = { JumpPower = "Min" },
	
	Types = {
		Default = {
			WalkSpeed = 12,
			JumpPower = 50,
			AutoRotate = true,
			Priority = 0
		},
		
		IsStunned = {
			WalkSpeed = 0,
			JumpPower = 0,
			Priority = 10;
		};

		IsRagdolled = {
			WalkSpeed = 0,
			JumpPower = 0,
			AutoRotate = false,
			Priority = 11;
		};

		IsRecovering = {
			Priority = 2;
		};

		IFrames = {
			Priority = 2;
		};

		IsSprinting = {
			WalkSpeed = 35,
			JumpPower = 50,
			Priority = 3;
		};	

		IsAttacking = {
			WalkSpeed = 8,
			JumpPower = 0,
			Priority = 4;
		};

		IsAiming = {
			WalkSpeed = 8,
			Priority = 4;
		};

		IsDiving = {
			WalkSpeed = 0,
			JumpPower = 0,
			Priority = 4;
		};

		IsSliding = { --@ Held by SlideComponent; its LinearVelocity moves the body, so the humanoid walks nowhere
			WalkSpeed = 0,
			Priority = 4;
		};

		IsBlocking = {
			WalkSpeed = 8,
			JumpPower = 0,
			Priority = 3;
		};

		IsGuarding = {
			Priority = 3;
		};

		GuardBroken = {
			WalkSpeed = 4,
			JumpPower = 0,
			Priority = 2;
		};

		ComboLocked = {
			WalkSpeed = 8,
			JumpPower = 0,
			Priority = 5;
		};

		IsPushing = {
			WalkSpeed = 4,
			JumpPower = 0,
			Priority = 6;
		};

		IsSprintPushing = {
			WalkSpeed = 18,
			JumpPower = 0,
			Priority = 6;
		};

		IsTackling = {
			WalkSpeed = 0,
			JumpPower = 0,
			AutoRotate = false,
			Priority = 7;
		};

		IsGettingUp = {
			WalkSpeed = 0,
			JumpPower = 0,
			AutoRotate = false,
			Priority = 8;
		};

		IsRunJumping = {
			Priority = 0;
		};

		IsLandRolling = { --@ Held by RollHandler once a roll is due and through it; LandComponent skips its landing under it. AutoRotate isn't a status property here (PropertiesHandler never applies it), so RollHandler turns it off and back on itself
			Priority = 0;
		};

		InPairScene = {
			WalkSpeed = 0,
			JumpPower = 0,
			AutoRotate = false,
			Priority = 9;
		};

		InOpening = { --@ Held by OpeningService from being stood in a tribute room until let go at the top
			WalkSpeed = 0,
			JumpPower = 0,
			AutoRotate = false,
			Priority = 12;
		};

		IsGrappling = {
			Priority = 9;
		};

		IsGrappled = {
			Priority = 9;
		};

		IsBurning = { --@ On fire: held by FireService while it hurts them; drawn by FireHandler. It slows nobody
			Priority = 0;
		};

		IsEngulfed = { --@ Every part of them burning: held by FireService while they lie burning to death
			WalkSpeed = 0,
			JumpPower = 0,
			AutoRotate = false,
			Priority = 11;
		};

		IsChoking = { --@ Holding a chokehold (PushLibrary.Grab); hittable, see HitExposed
			Priority = 9;
		};

		IsChoked = { --@ Held in a chokehold; hittable, so they shield the holder
			Priority = 9;
		};

		IsCarrying = { --@ Walking with a held victim; a little under BaseWalkSpeed
			WalkSpeed = 8,
			JumpPower = 0,
			Priority = 9;
		};

		IsLanding = {
			WalkSpeed = 0,
			JumpPower = 0,
			Priority = 5;
		};

		IsSwimming = { --@ Held by SwimHandler; the swim's constraints move the body, so the humanoid walks and jumps nowhere
			WalkSpeed = 0,
			JumpPower = 0,
			Priority = 6;
		};

		IsClimbing = { --@ Held by ClimbHandler, whose constraints hold the body on the wall
			WalkSpeed = 0,
			JumpPower = 0,
			Priority = 6;
		};

		IsCrouching = { --@ Caps walking at 5 under any status, aiming included
			JumpPower = 0,
			Priority = 1,
			Modifiers = {
				WalkSpeed = { Operation = "Min", Value = 5 },
			},
		};

		ShiftLock = {
			WalkSpeed = 10,
			JumpPower = 50,
			Priority = 1,
		},

		JumpSpent = { --@ The key that vaulted a ledge is still down (ClimbHandler); JumpComponent forgets presses under it
			JumpPower = 0,
			Priority = 3;
		};

		NoJump = {
			JumpPower = 0,
			Priority = 3;
		},

		Emote = {
			WalkSpeed = 8,
			JumpPower = 0,
			Priority = 1,
		},
	},
}