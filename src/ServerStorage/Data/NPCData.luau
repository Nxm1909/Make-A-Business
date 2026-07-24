

local NPCData = {
	Rarity = {
		{name = "Common", rarity = 1/2},
		--{name = "Rare", rarity = 1/10},
		--{name = "Epic", rarity = 1/25},
		--{name = "Legendary", rarity = 1/75},
		--{name = "Mythic", rarity = 1/250},
	},
	
	Common = {
		WalkingFred = {
			Model = "Walking Fred",
			Rarity = "Common",
			Chance = 1/2,
			Power = 20,
			Cooldown = 1,
			Cost = 200,
		},
		
		WhiteCollarDog = {
			Model = "White Collar Dog",
			Rarity = "Common",
			Chance = 1/4,
			Power = 25,
			Cooldown = 1,
			Cost = 250,
		},
		
		MrToilet = {
			Model = "Mr. Toilet",
			Rarity = "Common",
			Chance = 1/5,
			Power = 25,
			Cooldown = 1,
			Cost = 350,
		},
		
		Dilophosaurus = {
			Model = "Dilophosaurus",
			Rarity = "Common",
			Chance = 1/5,
			Power = 50,
			Cooldown = 1.2,
			Cost = 400,
		},
	},
	
}

return NPCData
