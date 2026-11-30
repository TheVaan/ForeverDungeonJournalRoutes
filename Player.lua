-- Shows the player's own position on the Dungeon Journal map.
--
-- The position comes from Forever Dungeon Routes (FDR): inside dungeons the game gives addons no coordinates,
-- so FDR works them out itself (its Locator, from the distances to flight masters). FDR then converts the
-- world position to the coordinates of its floors, which are the same 0..1 coordinates as the route and the
-- journal map, so the marker is placed exactly like a route stop.
--
-- FDR's Locator only measures while one of FDR's own map windows is open. While the journal map is shown
-- this file lets it measure as well (InstallLocatorHook). If FDR changes and the pieces are missing, the
-- marker simply never gets a position.
local _, NS = ...
local Player = {}
NS.Player = Player

local MEDIA = "Interface\\AddOns\\ForeverDungeonRoutes\\media\\"
local TICK = 0.2          -- seconds between position updates
local HELD_ALPHA = 0.45   -- FDR keeps the last place faint while the player moves or fights
local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end

local FDR
local ctx                 -- { holder, key, floor, size, enabled } of the map shown; nil: nothing to show
local frame, marker       -- container over the map art, and the marker in it
local sinceTick = 0

-- Marker ------------------------------------------------------------------------------------

local function EnsureMarker(holder)
	if not frame then
		frame = CreateFrame("Frame", nil, holder)
		marker = CreateFrame("Frame", nil, frame)
		marker.dot = marker:CreateTexture(nil, "ARTWORK")
		marker.dot:SetAllPoints()
		marker.dot:SetTexture(MEDIA .. "circle")
		marker.dot:SetVertexColor(1, 0.84, 0.36, 1)
		marker.ring = marker:CreateTexture(nil, "OVERLAY")
		marker.ring:SetAllPoints()
		marker.ring:SetTexture(MEDIA .. "ring")
		marker.ring:SetVertexColor(0.05, 0.04, 0.03, 1)
		marker.arrow = marker:CreateTexture(nil, "OVERLAY", nil, 1)
		marker.arrow:SetAllPoints()
		marker.arrow:SetTexture(MEDIA .. "player")
		frame:SetScript("OnUpdate", function(_, elapsed)
			sinceTick = sinceTick + elapsed
			if sinceTick >= TICK then
				sinceTick = 0
				Player.Update()
			end
		end)
	elseif frame:GetParent() ~= holder then
		frame:SetParent(holder)
	end
	frame:ClearAllPoints()
	frame:SetAllPoints(holder)
	-- Above the route pins (layer + 3), below the journal's own controls.
	frame:SetFrameLevel(holder:GetFrameLevel() + 14)
	return frame
end

-- The way the arrow points (radians, up is 0, turning against the clock like the game's facing), or nil.
local function Heading(floor, x, y, width, height)
	local facing = FDR.GetPlayerFacing and FDR:GetPlayerFacing()
	if type(facing) == "number" then return facing end
	local locator = FDR.Locator
	if not (locator and locator.Heading and FDR.WorldToFloor) then return nil end
	local ok, hx, hy = pcall(locator.Heading, locator)
	if not (ok and hx and hy) then return nil end
	local u1, v1 = FDR:WorldToFloor(floor, x, y)
	local u2, v2 = FDR:WorldToFloor(floor, x + hx * 10, y + hy * 10)
	if not (u1 and u2) then return nil end
	local dx, dy = (u2 - u1) * width, (v2 - v1) * height
	if dx * dx + dy * dy < 1e-12 then return nil end
	return atan2(-dx, -dy)
end

local function Hide()
	if marker then marker:Hide() end
end

-- Public -----------------------------------------------------------------------------------

-- Called on every map render: which FDR dungeon and floor the journal shows (key nil: none, or switched off).
function Player.Set(FDRAddon, holder, key, floor, size)
	FDR = FDRAddon
	if not (holder and key and floor) then
		ctx = nil
		Hide()
		if frame then frame:Hide() end
		return
	end
	ctx = { holder = holder, key = key, floor = floor, size = size }
	EnsureMarker(holder)
	frame:Show()
	Player.Update()
end

-- Whether the journal map shows the player's position at the moment (FDR's Locator asks).
function Player.Wanted()
	return ctx ~= nil and ctx.holder:IsVisible()
end

function Player.Update()
	if not (ctx and FDR and FDR.LocatePlayer) then return Hide() end
	local holder = ctx.holder
	local width, height = holder:GetSize()
	if not width or width <= 0 or height <= 0 then return Hide() end
	local ok, key, floor, u, v = pcall(FDR.LocatePlayer, FDR, ctx.floor)
	if not (ok and key == ctx.key and floor == ctx.floor and u and v) then return Hide() end

	local x, y
	if FDR.GetUnitWorldPosition then x, y = FDR:GetUnitWorldPosition("player") end
	local angle = x and Heading(floor, x, y, width, height)

	marker:SetSize(ctx.size, ctx.size)
	marker.arrow:SetShown(angle ~= nil)
	marker.dot:SetShown(angle == nil)
	marker.ring:SetShown(angle == nil)
	if angle then marker.arrow:SetRotation(angle) end
	local locator = FDR.Locator
	local held = locator and locator.Held and locator:Held()
	marker:SetAlpha(held and HELD_ALPHA or 1)
	marker:ClearAllPoints()
	marker:SetPoint("CENTER", frame, "TOPLEFT", u * width, -v * height)
	marker:Show()
end

-- Lets FDR's Locator measure while the journal map is shown. It only does so while an FDR window is open;
-- for the length of that one question the answer is "yes" when we need it. Returns false if FDR looks different.
function Player.InstallLocatorHook(FDRAddon)
	local locator, window = FDRAddon.Locator, FDRAddon.Window
	if not (locator and type(locator.Wanted) == "function" and window and type(window.IsShown) == "function") then
		return false
	end
	if locator.fdjrHooked then return true end
	local original = locator.Wanted
	locator.Wanted = function(self, ...)
		local wanted = original(self, ...)
		if wanted or not Player.Wanted() then return wanted end
		local shown = window.IsShown
		window.IsShown = function() return true end
		local ok, result = pcall(original, self, ...)
		window.IsShown = shown
		return ok and result or false
	end
	locator.fdjrHooked = true
	return true
end
