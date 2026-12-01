return {
	Attributes = { --@ On the character; the server writes them, every client reads them
		Count = "QuiverArrows", --@ Arrows in the quiver; missing means the character's arrows aren't counted
		Capacity = "QuiverCapacity", --@ Most the quiver holds
		Drawn = "QuiverDrawn", --@ Goes up each time a reload takes an arrow out of the quiver
		Nocked = "ProjectileNocked", --@ Whether an arrow is on the string
	},

	Worn = "Quiver", --@ Model inside the character holding the worn quiver
	Slot = "QuiverArrow", --@ Worn arrow names, followed by their slot number; the highest filled slot is drawn first
}
