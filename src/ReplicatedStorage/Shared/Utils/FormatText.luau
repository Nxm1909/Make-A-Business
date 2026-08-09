local NumberSuffixes = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc", "Ud", "Dd" }

local FormatText = {}

--Visualize on showing only (leaderstats, moneypad), no use on data
function FormatText.FormatNumber(value: number)
	--Trong truong hop value la so loi hoac qua lon
	if value == math.huge then
		return "Infinity"
	end
	if value ~= value then
		return "NaN"
	end
	if value < 1000 then
		return tostring(math.floor(value))
	end

	local suffixIndex = math.floor(math.log10(value) / 3)
	local suffix = NumberSuffixes[suffixIndex + 1]

	--neu nhu ma vuot qua suffixes hien co trong array
	if not suffix then
		return tostring.format("%.2f", value)
	end

	--chia nho so ra toi hang don vi bat dau tu K
	local dividedValue = value / (10 ^ (suffixIndex * 3))

	--Lay 2 chu so thap phan
	local formattedString = string.format("%.2f", dividedValue)
	--Neu nhu trong 2 chu so thap phan do co so 0 o sau cung thi xoa di vd 1.50 -> 1.5
	formattedString = formattedString:gsub("%.00", "")

	return formattedString .. suffix
end
return FormatText
