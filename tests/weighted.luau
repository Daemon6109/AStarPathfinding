local fs = require("@lune/fs")
local luau = require("@lune/luau")
local base = "rbxts/runtime/"
local root = { path = base .. "init.luau" }
root.Classes = { Parent = root }
root.Utils = { Parent = root }
root.Types = { Parent = root, path = base .. "Types.luau" }
for _, name in { "Node", "Grid", "AStar" } do
 root.Classes[name] = { Parent = root.Classes, path = base .. "Classes/" .. name .. ".luau" }
end
for _, name in { "containsNode", "getHeuristic" } do
 root.Utils[name] = { Parent = root.Utils, path = base .. "Utils/" .. name .. ".luau" }
end
local cache = {}
local loadModule
loadModule = function(module)
 if cache[module] then return cache[module] end
 local env = setmetatable({ script = module, require = loadModule }, { __index = getfenv() })
 local fn = luau.load(fs.readFile(module.path), { environment = env, debugName = module.path })
 local result = fn()
 cache[module] = result
 return result
end
local lib = loadModule(root)
local grid = lib.Grid({width=3,height=2,blockProbability=0})
local getNeighbors = grid.getNeighbors
function grid:getNeighbors(node)
 local result={}
 for _,n in getNeighbors(self,node) do if math.abs(n.x-node.x)+math.abs(n.y-node.y)==1 then table.insert(result,n) end end
 return result
end
local path = lib.AStar({grid=grid, stepCost=function(a,b) return if b.x==2 and b.y==1 then 10 else 1 end}):findPath(1,1,3,1)
assert(path and #path==5, 'weighted route must take the cheaper four-step detour')
print('weighted route PASS')

local blocked=lib.AStar({grid=grid,stepCost=function(a,b) if b.x==2 then return nil end return 1 end}):findPath(1,1,3,1)
assert(blocked==nil, 'nil blocks a directed edge')
local fractional=lib.AStar({grid=grid,stepCost=function(a,b) return if b.y==2 then 0.1 else 1 end}):findPath(1,1,3,1)
assert(fractional and #fractional==5, 'fractional costs must not overestimate')
local legacy=lib.AStar({grid=grid}):findPath(1,1,3,1)
assert(legacy and #legacy==3, 'default remains unit cost')
print('weighted, fractional, blocked and legacy PASS')
