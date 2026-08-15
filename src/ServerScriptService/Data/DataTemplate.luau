export type SlotData = {
	Setup: string,
	Employee: string,
}

export type PlayerData = {
	Cash: number,
	SlotsOwned: number,

	OwnedSetups: { [string]: number }, --Index(su dung trong setupsData), quantity

	Slots: { [number]: SlotData },
	LastPlayed: number,
	UncollectedCash: number,
}

export type NPCRecord = {
	UUID: string,
	Index: number,
	Rarity: string,
	Level: number,
	Power: number,
	Cooldown: number,
	EquippedSlot: number,
	isEquipped: boolean,
}

return {
	Cash = 1000,
	SlotsOwned = 0,
	FloorOwned = 0,
	OwnedSetups = {},
	Slots = { --Luu thong tin ve vi tri moi slot
		--[[
		[1] = {
			Setup = "",
			Employee = ""
		},
		]]
	},
	NPCRecords = {},
	LastPlayed = 0,
	UncollectedCash = 0,
}
