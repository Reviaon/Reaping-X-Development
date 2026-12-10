local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Jloader = require("@game/ReplicatedStorage/JLoader")
local Types = require("./Types")

local LENS = "SwimBoost"

return function(SwimHandler)
	local fades: { [Sound]: Tween } = {}

	local function fade(sound: Sound, volume: number, over: number, thenStop: boolean)
		if fades[sound] then
			fades[sound]:Cancel()
		end

		local tween = TweenService:Create(sound, TweenInfo.new(over, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Volume = volume })
		fades[sound] = tween

		tween.Completed:Once(function(state)
			if fades[sound] == tween then
				fades[sound] = nil
			end

			if thenStop and state == Enum.PlaybackState.Completed then
				sound:Stop()
			end
		end)

		tween:Play()
	end

	local function cancel(sound: Sound)
		if fades[sound] then
			fades[sound]:Cancel()
			fades[sound] = nil
		end
	end

	function SwimHandler:_fetchEffect()
		local settings = self.Settings

		task.spawn(function()
			local found: Instance? = ReplicatedStorage

			for _, segment in settings.Effect do
				found = found and found:WaitForChild(segment, settings.EffectTimeout)
			end

			if found and found:IsA("Attachment") then
				self.EffectTemplate = found
			else
				warn(`[SwimHandler] No {table.concat(settings.Effect, ".")} attachment, so swimming leaves no wake`)
			end
		end)
	end

	function SwimHandler:_visual(path: string, info: { [string]: any })
		local payload = { Effect = path, Info = info, SkipSender = true }

		Jloader.GlobalFunctions.AttackService:PlayLocal(payload)

		local relay = Jloader.GetService("EffectService")

		if relay then
			relay.CreateVisual:Fire("SpawnVisual", payload)
		end
	end

	function SwimHandler:_body(on: boolean)
		local character = self.Character
		if not character or self.BodyOn == on or (not on and not self.BodyOn) then return end

		self.BodyOn = on
		self:_visual(self.Settings.BodyEffect, { Character = character, On = on })
	end

	function SwimHandler:_splash(point: Vector3)
		self:_visual(self.Settings.SplashEffect, { Position = point })
	end

	function SwimHandler:_diveSplash(point: Vector3, speed: number)
		local settings = self.Settings
		if settings.DiveSplashEffect == "" then return end

		self:_visual(settings.DiveSplashEffect, {
			Position = point,
			Scale = math.min(speed / settings.DiveSplashSpeed, settings.DiveSplashMax),
		})
	end

	function SwimHandler:_worn(): Types.Worn?
		local worn: Types.Worn? = self.Worn
		local root = self.Root

		if worn and worn.Root == root and worn.Attachment.Parent == root then
			return worn
		end

		self:_strip(true)

		local template = self.EffectTemplate
		if not template or not root then return nil end

		local attachment = template:Clone()
		local emitters, sounds = {}, {}

		for _, child in attachment:GetDescendants() do
			if child:IsA("ParticleEmitter") and not self.Settings.WakeParticles then
				child:Destroy()
			elseif child:IsA("ParticleEmitter") and child.Enabled then
				child.Enabled = false
				table.insert(emitters, child)
			elseif child:IsA("Sound") then
				table.insert(sounds, { Sound = child, Volume = child.Volume })
				child.Volume = 0
			end
		end

		attachment.Parent = root

		local made: Types.Worn = {
			Root = root,
			Attachment = attachment,
			Rest = attachment.Position,
			Emitters = emitters,
			Sounds = sounds,
			Active = false,
		}

		self.Worn = made

		return made
	end

	function SwimHandler:_effect(on: boolean)
		local worn: Types.Worn? = if on then self:_worn() else self.Worn
		if not worn or worn.Active == on then return end

		local settings = self.Settings
		worn.Active = on

		for _, emitter in worn.Emitters do
			emitter.Enabled = on
		end

		for _, entry in worn.Sounds do
			if on then
				if not entry.Sound.IsPlaying then
					entry.Sound:Play()
				end

				fade(entry.Sound, entry.Volume, settings.EffectFadeIn, false)
			else
				fade(entry.Sound, 0, settings.EffectFadeOut, true)
			end
		end
	end

	function SwimHandler:_placeEffect(surface: number)
		local worn: Types.Worn? = self.Worn
		if not worn or not worn.Active then return end

		worn.Attachment.Position = Vector3.new(worn.Rest.X, surface - worn.Root.Position.Y, worn.Rest.Z)
	end

	function SwimHandler:_lens(open: boolean, delta: number)
		local settings = self.Settings
		local at = self.Lens or 0
		if not open and at <= 0 then return end

		local time = if open then settings.BoostLensTime else settings.BoostLensBack
		local step = if time > 0 then delta / time else 1

		at = if open then math.min(at + step, 1) else math.max(at - step, 0)

		if at <= 0 then
			self:_closeLens()
			return
		end

		self.Lens = at

		local camera = Jloader.GetHandler("CameraHandler")

		if camera and camera.HoldFov then
			local eased = TweenService:GetValue(at, settings.BoostLensStyle, settings.BoostLensDirection)
			camera:HoldFov(LENS, settings.BoostFieldOfView * eased)
		end
	end

	function SwimHandler:_closeLens()
		local camera = Jloader.GetHandler("CameraHandler")

		if camera and camera.HoldFov then
			camera:HoldFov(LENS, nil)
		end

		self.Lens = nil
	end

	function SwimHandler:_strip(immediate: boolean?)
		local worn: Types.Worn? = self.Worn
		if not worn then return end

		if immediate then
			self.Worn = nil

			for _, entry in worn.Sounds do
				cancel(entry.Sound)
			end

			worn.Attachment:Destroy()
			return
		end

		self:_effect(false)
		self.Worn = nil

		task.delay(self.Settings.EffectFadeOut, function()
			worn.Attachment:Destroy()
		end)
	end
end
