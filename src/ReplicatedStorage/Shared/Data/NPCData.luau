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
			Cost = 200,
		},

		[2] = {
			Model = "White Collar Dog",
			Rarity = "Common",
			Chance = 1 / 4,
			Power = 25,
			Cooldown = 1,
			Cost = 250,
		},

		[3] = {
			Model = "Mr. Toilet",
			Rarity = "Common",
			Chance = 1 / 5,
			Power = 25,
			Cooldown = 1,
			Cost = 350,
		},

		[4] = {
			Model = "Dilophosaurus",
			Rarity = "Common",
			Chance = 1 / 5,
			Power = 50,
			Cooldown = 1.2,
			Cost = 400,
		},
	},
}

return NPCData
