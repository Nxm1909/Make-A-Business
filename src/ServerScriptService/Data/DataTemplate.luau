export type SlotData = {
	Setup: string,
	Employee: string,
}

export type PlayerData = {
	Cash: number,
	SlotsOwned: number,

	OwnedSetups: { [string]: number }, --Index(su dung trong setupsData), quantity

	Slots: { [number]: SlotData },
}

return {
	Cash = 100,
	SlotsOwned = 0,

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
}
