export type NPCConfig = {
	Model: string,
	Rarity: string,
	Chance: number,
	Power: number,
	Cooldown: number,
	Cost: number,
}

local NPCData = {
	Rarity = {
		{ name = "Common", rarity = 1 / 2 },
		--{name = "Rare", rarity = 1/10},
		--{name = "Epic", rarity = 1/25},
		--{name = "Legendary", rarity = 1/75},
		--{name = "Mythic", rarity = 1/250},
	},

	Common = {
		[1] = {
			Model = "Walking Fred",
			Rarity = "Common",
			Chance = 1 / 2,
			Power = 20,
			Cooldown = 1,
			MaxPower = 150,
			MaxCooldown = 1,
			Cost = 200,
			Image = "rbxassetid://135613255423296",
		},

		[2] = {
			Model = "White Collar Dog",
			Rarity = "Common",
			Chance = 1 / 4,
			Power = 25,
			Cooldown = 1,
			MaxPower = 150,
			MaxCooldown = 1.1,
			Cost = 250,
			Image = "rbxassetid://139515005477232",
		},

		[3] = {
			Model = "Mr.Toilet",
			Rarity = "Common",
			Chance = 1 / 5,
			Power = 25,
			Cooldown = 1,
			MaxPower = 165,
			MaxCooldown = 1.1,
			Cost = 350,
			Image = "rbxassetid://126342273400806",
		},

		[4] = {
			Model = "Dilophosaurus",
			Rarity = "Common",
			Chance = 1 / 5,
			Power = 50,
			Cooldown = 1.2,
			MaxPower = 190,
			MaxCooldown = 1,
			Cost = 400,
			Image = "rbxassetid://105201033840360",
		},
	},
}

return NPCData
