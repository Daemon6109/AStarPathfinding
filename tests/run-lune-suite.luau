-- Run the existing pure-Luau Jest specs in Lune with their small matcher subset.
-- This is not a replacement for the Roblox/Jest integration runner.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local project = {
	Node = require("../src/Classes/Node").new,
	Grid = require("../src/Classes/Grid").new,
	AStar = require("../src/Classes/AStar").new,
	containsNode = require("../src/Utils/containsNode"),
	getHeuristic = require("../src/Utils/getHeuristic"),
}
local count = 0
local globals = {}
function globals.describe(_name, callback) callback() end
function globals.it(name, callback)
	local ok, err = pcall(callback)
	assert(ok, `{name}: {err}`)
	count += 1
end
function globals.expect(actual)
	return { toBe = function(expected)
		assert(actual == expected, `expected {tostring(expected)}, got {tostring(actual)}`)
	end }
end
local env = setmetatable({ require = function(name)
	if name == "@Project/AStarPathfinding" then return project end
	if name == "@Packages/JestGlobals" then return globals end
	error(`unexpected require: {name}`)
end }, { __index = getfenv() })
local spec = luau.load(fs.readFile("src/__tests__/AStarPathfinding.spec.luau"), { environment = env })
spec()
print(`Lune compatibility runner: {count} existing specs passed`)
