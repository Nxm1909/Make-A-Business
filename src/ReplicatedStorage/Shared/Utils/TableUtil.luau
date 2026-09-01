local TableUtil = {}

function TableUtil.DeepCopy<T>(originTable: T): T
	if type(originTable) ~= "table" then
		return originTable
	end

	local copyTable = {}
	for key, value in pairs(originTable :: any) do
		copyTable[key] = TableUtil.DeepCopy(value) --Sử dụng đệ quy để duyệt hết multi table con
	end

	return copyTable :: any
end

return TableUtil
