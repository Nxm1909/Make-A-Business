--Points Folder
local pointFolder = game.Workspace.Paths

local NPCRoutes = {}

NPCRoutes.RoutePaths = {
	[pointFolder.TopLeft] = { pointFolder.TopRight, pointFolder.BottomLeft },
	[pointFolder.TopRight] = { pointFolder.TopLeft, pointFolder.BottomRight },
	[pointFolder.BottomRight] = { pointFolder.TopRight, pointFolder.BottomLeft },
	[pointFolder.BottomLeft] = { pointFolder.TopLeft, pointFolder.BottomRight}
}

NPCRoutes.StartNode = {
	pointFolder.TopLeft,
	pointFolder.TopRight,
}

NPCRoutes.EndNode = {
	[pointFolder.BottomRight] = true
}

return NPCRoutes
