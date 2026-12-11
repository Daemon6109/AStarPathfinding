local Grid = require("../src/Classes/Grid")
local AStar = require("../src/Classes/AStar")
local getHeuristic = require("../src/Utils/getHeuristic")

local grid = Grid.new({ width = 6, height = 6, blockProbability = 0 })
for y = 1, 6 do
	for x = 1, 6 do grid:getNode(x, y).walkable = true end
end
for _, point in { {1,3}, {1,6}, {3,3}, {3,5}, {3,6}, {4,5}, {5,5}, {6,2}, {6,4} } do
	grid:getNode(point[1], point[2]).walkable = false
end
local path = AStar.new({ grid = grid }):findPath(1, 1, 6, 6)
assert(path and #path - 1 == 6, `expected 6 diagonal-grid steps, got {if path then #path - 1 else "nil"}`)
assert(getHeuristic(grid:getNode(1, 1), grid:getNode(3, 4)) == 5, "public Manhattan heuristic changed")

-- A cardinal-only override must still return a shortest route.
local cardinal = Grid.new({ width = 4, height = 4, blockProbability = 0 })
for y = 1, 4 do for x = 1, 4 do cardinal:getNode(x, y).walkable = true end end
function cardinal:getNeighbors(node)
	local result = {}
	for _, delta in { {1,0}, {-1,0}, {0,1}, {0,-1} } do
		local neighbor = self:getNode(node.x + delta[1], node.y + delta[2])
		if neighbor and neighbor.walkable then table.insert(result, neighbor) end
	end
	return result
end
local cardinalPath = AStar.new({ grid = cardinal }):findPath(1, 1, 4, 4)
assert(cardinalPath and #cardinalPath - 1 == 6, "cardinal route must take 6 steps")

-- A custom grid can have nonlocal edges, for which coordinate heuristics are unsafe.
local Node = require("../src/Classes/Node")
local nodes = {}
for _, x in { 1, 2, 3, 4, 100 } do nodes[x] = Node.new({ x = x, y = 1, walkable = true }) end
local edges = { [1] = {2, 100}, [2] = {3}, [3] = {4}, [100] = {4}, [4] = {} }
local custom = {}
function custom:getNode(x, _y) return nodes[x] end
function custom:getNeighbors(node)
	local result = {}
	for _, x in edges[node.x] do table.insert(result, nodes[x]) end
	return result
end
local shortcut = AStar.new({ grid = custom }):findPath(1, 1, 4, 1)
assert(shortcut and #shortcut - 1 == 2 and shortcut[2] == nodes[100], "custom shortcut must be optimal")
print("legacy diagonal, cardinal, custom shortcut, and public heuristic: PASS")
