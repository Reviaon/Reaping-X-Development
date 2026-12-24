--@ Start
local Jloader = require("@game/ReplicatedStorage/JLoader")
local MovementHandler = Jloader.CreateHandler({Name = script.Name})

--@ Services
local RunService = game:GetService("RunService")

--@ Imports
local GlobalFunctions = Jloader.GlobalFunctions
local InputHandler = GlobalFunctions.InputHandler
local GarbageCollection = GlobalFunctions.Trove
local ClientController = GlobalFunctions.ClientController
local Posture = require("@self/Posture")

--@ Movement Controller Constants:
MovementHandler.components = {};
MovementHandler.Trove = GarbageCollection.new()

MovementHandler.components = Jloader.GlobalFunctions.Components.Load(script)

local inputConnections = {};

local inputActions = {
	Began = {
		[Enum.KeyCode.Q] = {
			canHold = false,
			action = function(controller)
				MovementHandler.components["DiveComponent"]:Activate(controller)
			end,
		},
		[Enum.KeyCode.LeftShift] = {
			canHold = true,
			action = function(controller)
				Posture.Hold(controller, MovementHandler.components, "Sprint")
			end,
		},
		[Enum.KeyCode.C] = {
			canHold = true,
			action = function(controller)
				Posture.Hold(controller, MovementHandler.components, "Crouch")
			end,
		},
	},
	Ended = {
		[Enum.KeyCode.C] = {
			canHold = false;
			action = function(controller)
				Posture.Release(controller, MovementHandler.components, "Crouch")
			end;
		},
		[Enum.KeyCode.LeftShift] = {
			canHold = true,
			action = function(controller)
				Posture.Release(controller, MovementHandler.components, "Sprint")
			end,
		},
	}
}

local studioHolds = {
	DevSprint = "Sprint",
	DevCrouch = "Crouch",
}

local STUDIO_MOVE = "DevMove"

local function bindStudioHolds(controller)
	if not RunService:IsStudio() then return end

	local Character = controller.Character
	local Humanoid = controller.Humanoid

	RunService:BindToRenderStep(STUDIO_MOVE, Enum.RenderPriority.Input.Value + 1, function()
		local direction = Character:GetAttribute(STUDIO_MOVE)

		if Humanoid and typeof(direction) == "Vector3" and direction.Magnitude > 0 then
			Humanoid:Move(direction, false)
		end
	end)

	MovementHandler.Trove:Add(function()
		RunService:UnbindFromRenderStep(STUDIO_MOVE)
	end)

	for attribute, name in studioHolds do
		MovementHandler.Trove:Connect(Character:GetAttributeChangedSignal(attribute), function()
			if Character:GetAttribute(attribute) == true then
				Posture.Hold(controller, MovementHandler.components, name)
			else
				Posture.Release(controller, MovementHandler.components, name)
			end
		end)
	end
end

--@ Bind Input
function MovementHandler:Init()
	InputHandler.Init();
	InputHandler.BindInput(inputActions, inputConnections, ClientController);
end

function MovementHandler:InitCharacter(controller)
	MovementHandler.Trove:Destroy()
	MovementHandler.Trove = GarbageCollection.new()

	if controller.Humanoid then
		controller.CharacterService.DisableFlingStates(controller.Humanoid)
	end

	Posture.Reset(controller)

	MovementHandler.components["PaceComponent"]:Init(controller, function()
		Posture.Refresh(controller, MovementHandler.components)
	end)
	MovementHandler.components["LeanComponent"]:Init(controller)
	MovementHandler.components["StrafeComponent"]:Init(controller)
	MovementHandler.components["RunJumpComponent"]:Init(controller)
	MovementHandler.components["LandComponent"]:Init(controller)
	MovementHandler.components["JumpComponent"]:Init(controller)

	MovementHandler.Trove:Connect(RunService.RenderStepped, function(DeltaTime)
		MovementHandler.components["LeanComponent"]:Update(controller, DeltaTime, MovementHandler.components["StrafeComponent"].Turn(controller))
	end)

	local Character = controller.Character

	bindStudioHolds(controller)

	MovementHandler.Trove:Connect(Character.AncestryChanged, function()
		if not Character:IsDescendantOf(game) and controller.Character == Character then
			controller:ClearCharacter()
		end
	end)
end

function MovementHandler:Clean() 
	MovementHandler.Trove:Destroy()
end

return MovementHandler