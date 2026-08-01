export type SetupInfo = {
	Order: number,
	Name: string,
	Price: number,
	Image: string,
}

local SetupData: { [string]: SetupInfo } = {
	Basic = {
		Order = 1,
		Name = "Basic Setup",
		Price = 0,
		MoneyMultiply = 1,
		CooldownReduction = 0,
		Image = "rbxassetid://87445064134184",
	},
	Minimalist = {
		Order = 2,
		Name = "Minimalist Setup",
		Price = 500,
		MoneyMultiply = 1.05,
		CooldownReduction = 10,
		Image = "rbxassetid://124326964382765",
	},
	ErgonomicDesk = {
		Order = 3,
		Name = "Ergonomic Desk Setup",
		Price = 2000,
		MoneyMultiply = 1.05,
		CooldownReduction = 10,
		Image = "rbxassetid://81160350849741",
	},
	ExecutiveSuite = {
		Order = 4,
		Name = "Pro Executive Suite Setup",
		Price = 5000,
		MoneyMultiply = 1.05,
		CooldownReduction = 10,
		Image = "rbxassetid://128230983204570",
	},
	BookshelfDesk = {
		Order = 5,
		Name = "Bookshelf Desk Setup",
		Price = 10000,
		MoneyMultiply = 1.05,
		CooldownReduction = 10,
		Image = "rbxassetid://135474847227672",
	},
}

return SetupData
