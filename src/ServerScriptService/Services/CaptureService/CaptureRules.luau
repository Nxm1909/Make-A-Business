--!strict
local Rules = {}

function Rules.RejectCapture(alive: boolean, netEquipped: boolean, distance: number, range: number): string?
	if not alive then return "NotAlive" end
	if not netEquipped then return "EquipNet" end
	if distance > range then return "TooFar" end
	return nil
end

function Rules.CrossedHome(from: Vector3, to: Vector3, boundary: CFrame, length: number, height: number): boolean
	local a, b = boundary:PointToObjectSpace(from), boundary:PointToObjectSpace(to)
	if a.X >= 0 or b.X < 0 then return false end
	local alpha = -a.X / (b.X - a.X)
	local crossing = a:Lerp(b, alpha)
	return math.abs(crossing.Z) <= length / 2 and crossing.Y >= -4 and crossing.Y <= height
end

return Rules
