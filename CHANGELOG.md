# Changelog

## 1.2.1

- Fixed: no route on maps that DungeonJournal now names with a file extension, among them The Barrow Deeps, Hyjal Summit, Onyxia's Lair, the entrance of Lower Blackrock Spire and the Forever dungeons.
- Stratholme: the standard route now switches to the living or undead side by itself, matching the map shown. Own routes are not replaced.
- Tested with DungeonJournal 4.0.3 and Forever Dungeon Routes 1.9.0.

## 1.2.0

- New: routes on the maps that DungeonJournal 4 added: The Barrow Deeps, Hyjal Summit, Onyxia's Lair and Lower Blackrock Spire.
- Tested with DungeonJournal 4.0.3 and Forever Dungeon Routes 1.8.3.

## 1.1.1

- The own-position marker and the menu entry "Own position" are removed again. DungeonJournal 3.0 now shows your position on its dungeon maps itself. The two addons also no longer both measure the position while the journal map is open.
- Blackmaw Hold: DungeonJournal 3.0 has seven levels there (Blackmaw Grove appears twice). The route is on the right level again, including the last one, Depths of Forbidden Magic.
- Supports the new "Both levels" view of DungeonJournal (Dire Maul: East): the route is drawn on both levels side by side. Level change markers are not shown in that view.
- Level change markers now jump to the nearest matching level when a level appears more than once in DungeonJournal.
- If Forever Dungeon Routes is too old or has changed, the addon now switches itself off and tells you in the chat, instead of raising errors.
- Fixed a missing space in the chat messages of the addon.
- Tested with DungeonJournal 3.0.1 and Forever Dungeon Routes 1.5.5.

## 1.1.0

- Your own position is now shown on the DungeonJournal map inside a dungeon, as an arrow that points the way you last walked (or a dot while the direction is unknown). It is shown faint while you move or fight and updates when you stand still.
- The position comes from Forever Dungeon Routes' locator, which now also measures while the DungeonJournal map is open. It needs Forever Dungeon Routes 1.4.3 or newer, and its "show own position" setting on.
- New menu entry "Own position" to switch the marker off.

## 1.0.1

- The Drowned City: the route is now shown on the second level, Atal'Byzal, too (needs Forever Dungeon Routes 1.2.7 or newer).

## 1.0.0

- First release.
- Shows the active Forever Dungeon Routes route on the DungeonJournal dungeon maps: paths with direction arrows, numbered boss, rare and optional stops, notes and level changes.
- The route colors follow the distance along the route, like in Forever Dungeon Routes.
- Route menu and show/hide button on the map, `/fdjr` to toggle the route.
- Works on the journal's own map and on the world map inside a dungeon.
- RPG Mode of DungeonJournal is respected: undiscovered bosses stay "???".
