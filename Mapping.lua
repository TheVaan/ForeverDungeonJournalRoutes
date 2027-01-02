-- Maps a Dungeon Journal (FDJ) map page to a Forever Dungeon Routes (FDR) dungeon key and floor.
--
-- Both addons draw the same map art with the same normalised 0..1 coordinates (origin top-left),
-- so no coordinate conversion is needed, only the floor identification:
--   * FDJ floors with a uiMapID use the client's own map; FDR uses that uiMapID as its floor id.
--     (Some floors have both a uiMapID and a texture: the uiMapID wins.)
--   * FDJ floors with only a custom picture (the new Forever dungeons and raids, Zul'Farrak, Sunken
--     Temple, Lower Blackrock Spire, Onyxia's Lair) are identified by the base name of their texture file, see PICTURES below. This does not
--     depend on the floor order, so FDJ may insert or repeat floors without breaking the mapping.
--   * FDJ's "both levels" view (a composite of several floors) is described by Mapping.View.
local _, NS = ...
local Mapping = {}
NS.Mapping = Mapping

-- [texture file base name, lower case] = FDR floor id
-- Not mapped on purpose: UpperBlackrockSpireMap. FDJ has one picture for the whole dungeon,
-- FDR has three levels with other coordinates, so the routes would not line up.
local PICTURES = {
	hallofthanesmap                 = 1030651,
	ruinsoflordaeronmap             = 1029991,
	dalaranunderbellymap            = 1029592,
	dalarancitymap                  = 1029591,
	drownedcitymap                  = 1029701,
	drownedcityatalbyzalmap         = 1029702,
	blackmawholdgrovemap            = 1029741,
	blackmawholdfesteringgrottomap  = 1029742,
	blackmawholdfallengrovemap      = 1029743,
	blackmawholdeldersmap           = 1029744,
	blackmawholdburrowmap           = 1029745,
	blackmawholdforbiddenmagicmap   = 1029746,
	kroldokmap                      = 1030391,
	alcazprisonmap                  = 1029941,
	alcazprisonmap2                 = 1029942,
	shapersterracemap               = 1030011,
	excavationsitemap               = 1029981,
	zulfarrakmap                    = 219,
	sunkentemplemap                 = 220,
	-- Raids
	barrowdeepsmap                  = 1030521,
	barrowdeepsvordanaarprisonmap   = 1030522,
	barrowdeepsshadowexpansemap     = 1030523,
	hyjalsummitmap                  = 1029811,
	hyjalsummitundergrovemap        = 1029812,
	hyjalsummitemeraldantechambermap = 1029813, -- "The Rootspire" in FDR, same picture
	hyjalsummitdreamboundpinnaclemap = 1029814,
	onyxiaslairmap                  = 248,     -- FDR uses the client's map, FDJ a copy of it
	-- Lower Blackrock Spire: FDJ's file numbers and order do not match the client's floor ids,
	-- these pairs were matched by comparing the map art.
	lowerblackrockspireentrance     = 252,
	lowerblackrockspire3            = 251,
	lowerblackrockspire4            = 250,
	lowerblackrockspireurok         = 253,
	lowerblackrockspire5            = 254,
	lowerblackrockspire6            = 255,
}

-- The FDR floor id for an FDJ floor table, or nil.
local function FloorId(floorData)
	if type(floorData) ~= "table" then return nil end
	if floorData.uiMapID then return floorData.uiMapID end
	local texture = floorData.texture
	if type(texture) ~= "string" then return nil end
	local base = texture:match("([^\\/]+)$")
	if not base then return nil end
	-- FDJ writes some paths with the file extension and some without.
	return PICTURES[(base:lower():gsub("%.blp$", ""))]
end

local nameByData
local unknown = setmetatable({}, { __mode = "k" }) -- data tables the reverse table has no name for

-- FDJ keeps the selected dungeon in a file local, so find the dungeon name from its map data table.
-- Also accepts the composite table of the "both levels" view.
function Mapping.DungeonName(FDJ, data)
	if not (FDJ and FDJ.DUNGEON_MAPS and data) then return nil end
	data = data.fdjSource or data
	if not nameByData then
		nameByData = {}
		for name, mapData in pairs(FDJ.DUNGEON_MAPS) do nameByData[mapData] = name end
	end
	local name = nameByData[data]
	if name == nil and not unknown[data] then
		-- Maybe FDJ added dungeons since: rebuild once, then remember the miss.
		nameByData = {}
		for dungeonName, mapData in pairs(FDJ.DUNGEON_MAPS) do nameByData[mapData] = dungeonName end
		name = nameByData[data]
		if name == nil then unknown[data] = true end
	end
	return name
end

-- Returns the FDR dungeon key and FDR floor id for FDJ floor `floorIndex` of `data`, or nil.
-- `data` may also be the composite table of the "both levels" view (its fdjSource is used).
function Mapping.Resolve(FDJ, FDR, data, floorIndex)
	if not (FDR and data) then return nil end
	data = data.fdjSource or data
	local floors = data.floors
	local fdrFloor = FloorId(floors and floors[floorIndex])
	if not fdrFloor then return nil end
	local key = FDR:GetKeyForFloor(fdrFloor)
	if not key then return nil end
	return key, fdrFloor
end

-- The FDJ floor index that shows FDR floor `fdrFloor`, or nil when FDJ has no such floor.
-- Several FDJ floors can show the same FDR floor. Without `nearIndex` the first match is returned.
-- With `nearIndex` the match closest to it is returned (nearIndex itself only when there is no
-- other match); on a tie the higher index wins, or the lower one when `forward == false`.
function Mapping.FloorIndex(FDJ, FDR, data, fdrFloor, nearIndex, forward)
	if not data or not fdrFloor then return nil end
	data = data.fdjSource or data
	local floors = data.floors
	if not floors then return nil end
	local best, bestDistance
	local selfMatch = false
	for i = 1, #floors do
		local _, floor = Mapping.Resolve(FDJ, FDR, data, i)
		if floor == fdrFloor then
			if not nearIndex then return i end
			if i == nearIndex then
				selfMatch = true
			else
				local distance = math.abs(i - nearIndex)
				if not best or distance < bestDistance
					or (distance == bestDistance and ((forward ~= false and i > best) or (forward == false and i < best))) then
					best, bestDistance = i, distance
				end
			end
		end
	end
	if best then return best end
	if selfMatch then return nearIndex end
	return nil
end

-- Describes what the journal map currently shows.
--   Mapping.View(FDJ, FDR, data, floorIndex) -> key, parts, both   (or nil)
-- `data` is the normal map data table (callers pass `data.fdjSource or data`), `floorIndex` the FDJ
-- floor index shown. Returns the FDR dungeon key, the list `parts` and `both`.
-- `parts` is a fresh list, one entry per FDR floor drawn on the map:
--   { fdrFloor = <FDR floor id>, floorIndex = <FDJ floor index>, map = <function or nil> }
--   * Normal view: a single part without `map` (route coordinates 0..1 are map coordinates), both = false.
--   * Both-levels view (FDJ.dungeonMapBoth is the composite of `data`): one part per FDJ floor of the
--     composite that resolves to the same dungeon, both = true. `map(x, y)` converts a floor
--     coordinate (0..1) to the composite coordinate and returns `u, v`, or nil when x, y lies
--     outside the part's crop or the conversion fails.
-- Returns nil when nothing resolves.
function Mapping.View(FDJ, FDR, data, floorIndex)
	if not (FDJ and FDR and data) then return nil end
	local both = FDJ.dungeonMapBoth
	if type(both) == "table" and both.fdjSource == data and type(both.fdjParts) == "table"
		and type(FDJ.BothLevelsRemap) == "function" then
		local key
		local parts = {}
		for _, part in ipairs(both.fdjParts) do
			local partKey, fdrFloor = Mapping.Resolve(FDJ, FDR, data, part.floor)
			if partKey and (not key or partKey == key) then
				key = partKey
				local crop = part.crop
				local partFloor = part.floor
				parts[#parts + 1] = {
					fdrFloor = fdrFloor,
					floorIndex = partFloor,
					map = function(x, y)
						if type(crop) == "table" and (x < crop[1] or x > crop[3] or y < crop[2] or y > crop[4]) then
							return nil
						end
						local ok, u, v = pcall(FDJ.BothLevelsRemap, both, partFloor, x, y)
						if ok and u and v then return u, v end
						return nil
					end,
				}
			end
		end
		if not key then return nil end
		return key, parts, true
	end

	local key, fdrFloor = Mapping.Resolve(FDJ, FDR, data, floorIndex)
	if not key then return nil end
	return key, { { fdrFloor = fdrFloor, floorIndex = floorIndex } }, false
end
