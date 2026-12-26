--[[@
	**Head**: the everyday mouse, the worn head of an arrow with its point on the exact spot
	- **Over something** that can be used it grows a little, and shrinks while the mouse is pressed
	- **Until its image has loaded** (`Ready`) the system's own mouse stands in
]]
local Ink = require("@game/ReplicatedStorage/JLoader/Shared/GlobalFunctions/Interface/Ink")

local Config = require("./Config")
local Motion = require("./Motion")
local Types = require("./Types")

local Head = {}
Head.__index = Head

function Head.new(parent: Instance): any
	local look = Config.Head
	local picture = Ink.Picture(parent, "Head", look.Image)
	picture.Label.AnchorPoint = look.Tip / look.Size

	local head = setmetatable({ Picture = picture, Scale = 1, Ready = false }, Head)

	task.spawn(function()
		head.Ready = Ink.Load({ look.Image })
	end)

	return head
end

function Head.Draw(self: any, frame: Types.HeadFrame)
	local look = Config.Head
	local scale = if frame.Pressed then look.Pressed elseif frame.Hovering then look.Over else 1

	self.Scale = Motion.Ease(self.Scale, scale, look.Rate, frame.Delta)

	local size = look.Size * self.Scale * Motion.Lerp(look.Small, 1, frame.Shown) * math.max(frame.Unit, look.Least)

	Ink.SetPicture(self.Picture, size.X, size.Y, Ink.Palette.White, if self.Ready then frame.Shown else 0)
end

return Head
