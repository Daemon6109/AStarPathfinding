local Types = require(script.Parent.Parent.Types)

type AStar = Types.AStar
type Grid = Types.Grid
type Node = Types.Node
type Path = Types.Path

local containsNode = require(script.Parent.Parent.Utils.containsNode)
local GridClass = require(script.Parent.Grid)
-- Coordinate distance is safe only for the built-in adjacent-neighbor grid.
-- Custom grids may contain shortcuts and therefore need a zero heuristic.

local function pathHeuristic(grid: Grid, node: Node, endNode: Node): number
	if grid.getNeighbors == GridClass.getNeighbors then
		return math.max(math.abs(node.x - endNode.x), math.abs(node.y - endNode.y))
	end
	return 0
end

--[=[
    AStar represents an A* pathfinding algorithm that operates on a grid of nodes.
    @class AStar
]=]
local AStar = {}
AStar.__index = AStar

type AStarInternal = {
	grid: Grid,
	openList: Path,
	closedList: Path,
	stepCost: ((Node, Node) -> number?)?
}

--[=[
    Props for creating a new AStar instance.

    @within AStar
    @interface AStarProps
    .grid Grid -- The grid to perform pathfinding on.
    .stepCost ((Node, Node) -> number?)? -- Optional positive finite edge cost; nil blocks the edge. Uses Dijkstra for optimal weighted paths.
]=]
type AStarProps = {
	grid: Grid,
	stepCost: ((Node, Node) -> number?)?
}

--[=[
    Create a new AStar instance with the given properties.

    @within AStar
    @param props AStarProps -- The properties for the new AStar instance.
    @return AStar -- The new AStar instance.

    ```lua
    local astar = AStar.new({
        grid = grid,
    })
    ```
]=]
function AStar.new(props: AStarProps): AStar
	local self = setmetatable({}, AStar)
	self.grid = props.grid
	self.stepCost = props.stepCost
	self.openList = {}
	self.closedList = {}
	return (self :: any) :: AStar
end

--[=[
    Find a path from the start coordinates to the end coordinates using the A* algorithm.

    @method findPath
    @within AStar
    @param startX number -- The x-coordinate of the start node.
    @param startY number -- The y-coordinate of the start node.
    @param endX number -- The x-coordinate of the end node.
    @param endY number -- The y-coordinate of the end node.
    @return Path | nil -- A table of nodes representing the path, or nil if no path was found.

    ```lua
    local path = astar:findPath(1, 1, 10, 10)
    ```
]=]
function AStar.findPath(self: AStarInternal, startX: number, startY: number, endX: number, endY: number): Path | nil
	local startNode = self.grid:getNode(startX, startY)
	local endNode = self.grid:getNode(endX, endY)

	if not startNode or not endNode or not startNode.walkable or not endNode.walkable then
		return nil -- No valid start or end node
	end

	-- Reset tracking lists
	self.openList = {}
	self.closedList = {}

	-- Reset start node values
	startNode.gCost = 0
	startNode.hCost = if self.stepCost then 0 else pathHeuristic(self.grid, startNode, endNode)
	startNode.parent = nil

	table.insert(self.openList, startNode)

	-- Add safeguards against infinite loops
	local MAX_ITERATIONS = 2000 -- Limit maximum number of nodes to process
	local iterations = 0

	while #self.openList > 0 do
		iterations += 1
		if not self.stepCost and iterations > MAX_ITERATIONS then
			print(
				string.format(
					"A* path finding exceeded maximum iterations (%d) from (%d, %d) to (%d, %d)",
					MAX_ITERATIONS,
					startX,
					startY,
					endX,
					endY
				)
			)
			return nil
		end

		-- Find the node with lowest fCost more efficiently
		local lowestIndex = 1
		local lowestF = self.openList[1]:getFCost()
		local lowestH = self.openList[1].hCost

		for i = 2, #self.openList do
			local nodeFCost = self.openList[i]:getFCost()
			if nodeFCost < lowestF or (nodeFCost == lowestF and self.openList[i].hCost < lowestH) then
				lowestIndex = i
				lowestF = nodeFCost
				lowestH = self.openList[i].hCost
			end
		end

		local currentNode = table.remove(self.openList, lowestIndex)
		assert(currentNode, "Current node should not be nil")

		for _, node in self.openList do
			if
				node:getFCost() < currentNode:getFCost()
				or (node:getFCost() == currentNode:getFCost() and node.hCost < currentNode.hCost)
			then
				currentNode = node
			end
		end

		table.insert(self.closedList, currentNode)

		-- If we reached the end node, reconstruct the path
		if currentNode == endNode then
			local path = {}
			local current = currentNode
			while current do
				table.insert(path, 1, current)
				current = current.parent
			end
			return path
		end

		-- Process neighbors
		local neighbors = self.grid:getNeighbors(currentNode)
		for _, neighbor in neighbors do
			if not containsNode(self.closedList, neighbor) then
				local cost = if self.stepCost then self.stepCost(currentNode, neighbor) else 1
				if type(cost) ~= "number" or cost ~= cost or cost <= 0 or cost == math.huge then continue end
				local tentativeGCost = currentNode.gCost + cost
				if not containsNode(self.openList, neighbor) or tentativeGCost < neighbor.gCost then
					neighbor.gCost = tentativeGCost
					neighbor.hCost = if self.stepCost then 0 else pathHeuristic(self.grid, neighbor, endNode)
					neighbor.parent = currentNode

					if not containsNode(self.openList, neighbor) then
						table.insert(self.openList, neighbor)
					end
				end
			end
		end
	end

	return nil -- No path found
end

return AStar
