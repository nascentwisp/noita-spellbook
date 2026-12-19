-- Favourite spells. Every spell's slot of the page shown in the spell row has a star at its
-- top-right corner, partly outside the slot (up and to the right): not drawn until the mouse is on the slot (white, faint; full white with the
-- mouse on the star itself). A click on it makes the spell a favourite: its star is amber, and
-- drawn wherever the mouse is (see-through until the mouse is on its
-- slot). A click again and it is no favourite. The favourites are kept
-- in a mod setting, so for every run. The panel's box "Favorites only" (under "Show unowned"),
-- ticked, leaves only the favourite spells on the pages.
dofile("tests/support/stubs.lua")
add_tag(WAND, "wand")
effects.EDIT_WANDS_EVERYWHERE = 1
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
print = function() end
local W = SB.widgets
local function ok(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local STAR = "mods/spellbook/files/gfx/star.png"
local FAVES, ONLY = "spellbook.faves", "spellbook.only_faves"
step()
SB.add("LIGHT_BULLET", -1, 2); SB.add("BOMB", 3, 1); SB.add("DAMAGE", -1, 1)
inventory_open = true; step(3)
ok(SB.shown == "0:1" and row_str() == "LIGHT_BULLET#-1 BOMB#3", "Projectiles 0 in the row: " .. row_str())

-- the stars drawn, by slot; a slot's box (18 x 18) and its star (the picture 9 x 9, 3 up and
-- 3 right of the box's top-right corner: the star's own 7 x 7 reaches 1 into the next card's
-- background on the right, and starts 1 above the card's own)
local function stars()
  local by_slot, n = {}, 0
  for _, w in ipairs(gui_log) do
    if w[1] == "image" and w[2] == STAR then by_slot[w[6] - W.ID.STAR] = w; n = n + 1 end
  end
  return by_slot, n
end
local function box(slot) return 191 + (slot - 1) * 20, 21 end
local function at_star(slot) local x, y = box(slot); return x + 12, y - 3 end
local function drawn(slot, alpha, color)
  local s = stars()[slot]
  local x, y = at_star(slot)
  if not (s and s[3] == x and s[4] == y and s[5] == alpha and s.z == W.Z_HUD - 2 and s.sx == 1) then return false end
  if color == nil then return s.color == nil end
  return s.color ~= nil and s.color[1] == color[1] and s.color[2] == color[2] and s.color[3] == color[3]
end
-- the mouse on a slot away from its star, and on its star; a slot's card under the mouse, as the
-- game has it (the star is on the card)
local function mouse_on_slot(slot) local x, y = box(slot); hover_slot(slot); mouse_at_ui(x + 4, y + 13) end
local function mouse_on_star(slot, dx) local x, y = at_star(slot); hover_slot(slot); mouse_at_ui(x + 4 + (dx or 0), y + 4) end
local function mouse_away() hover_none(); mouse_at_ui(100, 300) end
local function click_star(slot) mouse_on_star(slot); step(); mouse_down = true; step(); mouse_down = false; step(2) end
-- (the sounds played: a favourite marked or unmarked has one of its own each way)
local played = {}
local banks = {}
GamePlaySound = function(bank, event) played[#played + 1] = event; banks[event] = bank end

-- not drawn until the mouse is on the slot
mouse_away(); step()
ok(select(2, stars()) == 0, "the mouse elsewhere: no star is drawn")
mouse_on_slot(1); step()
ok(drawn(1, 0.5) and select(2, stars()) == 1, "the mouse on a spell's slot: its star in the slot's top-right corner, white and faint; no other")
mouse_on_star(1); step()
ok(drawn(1, 1) and select(2, stars()) == 1, "the mouse on the star: white, not faint")
-- the star's part outside the slot's box, where no card is under the mouse
local sx1, sy1 = at_star(1)
hover_none(); mouse_at_ui(sx1 + 4, sy1 + 1); step()
ok(sy1 + 1 < 21 and drawn(1, 1) and select(2, stars()) == 1, "the mouse on the star's part above the slot: the star, white")
mouse_at_ui(sx1 + 7, sy1 + 4); step()
ok(sx1 + 7 >= 191 + 18 and drawn(1, 1) and select(2, stars()) == 1, "and on its part right of the slot")
mouse_at_ui(sx1 + 8, sy1 + 8); step()
ok(drawn(1, 1), "its picture's last column and row: on the star")
mouse_at_ui(sx1 - 1, sy1 - 1); hover_none(); step()
ok(select(2, stars()) == 0, "1 left of its picture, above the slot: no star")
mouse_at_ui(sx1 + 4, sy1 - 1); step()
ok(select(2, stars()) == 0, "just above the star: no star")
for _, w in ipairs(gui_log) do ok(not (w[1] == "tooltip" and tostring(w[2]):lower():find("fav")), "(no tooltip for it)") end
mouse_on_slot(2); step()
ok(drawn(2, 0.5) and not stars()[1], "the mouse on the next slot: that slot's star, the first one's gone")

-- a click on it: a favourite, amber, kept in the mod's settings; the row as it was
local before = row_str()
mouse_on_star(1); step(); mouse_down = true; step(3)
ok(drawn(1, 1) and (settings[FAVES] or "") == "", "the button pressed on the star and held: nothing yet")
mouse_down = false; step(2)
ok(settings[FAVES] == "LIGHT_BULLET" and next_settings[FAVES] == "LIGHT_BULLET" and SB.is_fave("LIGHT_BULLET") and not SB.is_fave("BOMB"),
  "let go: Spark bolt is a favourite (kept in the mod's settings)")
ok(drawn(1, 1, W.AMBER), "its star amber")
ok(row_str() == before and group("LIGHT_BULLET", -1).count == 2 and not SB.dragging, "the row as it was, the card not taken as dragged")
mouse_away(); step(2)
ok(drawn(1, 0.5, W.AMBER) and select(2, stars()) == 1, "the mouse away: the star stays, amber and see-through; the other slot has none")
mouse_on_slot(2); step()
ok(drawn(1, 0.5, W.AMBER) and drawn(2, 0.5), "the mouse on the other slot: its star white, the favourite's amber, both see-through")
local heard = #played
click_star(2)
ok(settings[FAVES] == "BOMB,LIGHT_BULLET" and drawn(2, 1, W.AMBER), "the second spell's star clicked: both favourites (kept in the order of their IDs)")
ok(table.concat(played, ",", heard + 1) == "event_cues/goldnugget/create", "with the game's sound for gold picked up: " .. table.concat(played, ",", heard + 1))
heard = #played

-- a click on a favourite's star: no longer one
click_star(1)
ok(settings[FAVES] == "BOMB" and not SB.is_fave("LIGHT_BULLET") and drawn(1, 1) and drawn(2, 0.5, W.AMBER),
  "a favourite's star clicked: no favourite, its star white under the mouse; the other still amber")
ok(table.concat(played, ",", heard + 1) == "player_projectiles/fizzle/create", "with the game's sound for a spell fizzling out: " .. table.concat(played, ",", heard + 1))
heard = #played
mouse_away(); step()
ok(not stars()[1] and drawn(2, 0.5, W.AMBER), "the mouse away: not drawn")

-- only a click: the button pressed and let go on the star, the mouse not moved as far as lifts
-- the card (3)
mouse_on_star(1); step(); mouse_down = true; step()
mouse_on_star(1, 2); step()
mouse_down = false; step(2)
ok(SB.is_fave("LIGHT_BULLET"), "the mouse moved 2 between press and release: a click")
mouse_on_star(1, -3); step(); mouse_down = true; step()
mouse_on_star(1, 0); step()
ok(drawn(1, 1, W.AMBER), "(pressed on the star and moved 3 along it)")
mouse_down = false; step(2)
ok(SB.is_fave("LIGHT_BULLET"), "the mouse moved 3, still on the star: the card was dragged, no click")
mouse_on_star(1); step(); mouse_down = true; step()
mouse_on_slot(1); step(); mouse_down = false; step(2)
ok(SB.is_fave("LIGHT_BULLET"), "pressed on the star, let go beside it: no click")
mouse_on_slot(1); step(); mouse_down = true; step()
local sx, sy = at_star(1); mouse_at_ui(sx + 1, sy + 8); step(); mouse_down = false; step(2)
ok(SB.is_fave("LIGHT_BULLET"), "pressed beside the star, let go on it: no click")
mouse_at_ui(sx, sy + 4); step(); mouse_down = true; step()
mouse_at_ui(sx - 1, sy + 4); step(); mouse_down = false; step(2)
ok(SB.is_fave("LIGHT_BULLET"), "pressed on the star's left edge, let go 1 left of it: no click")
ok(table.concat(played, ",", heard + 1) == "event_cues/goldnugget/create", "a sound only for the click that marked it: " .. table.concat(played, ",", heard + 1))
ok(banks["event_cues/goldnugget/create"] == "data/audio/Desktop/event_cues.bank" and banks["player_projectiles/fizzle/create"] == "data/audio/Desktop/projectiles.bank", "each from the game's bank that has it")
click_star(1)
ok(not SB.is_fave("LIGHT_BULLET") and settings[FAVES] == "BOMB", "(a click: no favourite again)")
hover_none(); mouse_at_ui(sx1 + 4, sy1 + 1); step(); mouse_down = true; step(); mouse_down = false; step(2)
ok(SB.is_fave("LIGHT_BULLET") and drawn(1, 1, W.AMBER), "a click on the star's part above the slot: a favourite")
click_star(1)
ok(not SB.is_fave("LIGHT_BULLET") and settings[FAVES] == "BOMB", "(and no favourite again)")

-- with Left Shift held a click on a card is the game's Shift-click, which moves the spell to a
-- wand: it isn't a click on the star too (seen in play: it took the spell out of the
-- favourites as well). Right Shift isn't the game's key for it
keys_down[225] = true; click_star(2); click_star(1); keys_down[225] = nil; step()
ok(SB.is_fave("BOMB") and not SB.is_fave("LIGHT_BULLET") and settings[FAVES] == "BOMB",
  "the stars clicked with Left Shift held: the favourite stays one, the other spell isn't made one")
mouse_on_star(2); step(); mouse_down = true; step(); keys_down[225] = true; step(); mouse_down = false; step(2); keys_down[225] = nil
ok(SB.is_fave("BOMB"), "Left Shift pressed between the press and the release: no click either")
keys_down[229] = true; click_star(1); keys_down[229] = nil; step()
ok(SB.is_fave("LIGHT_BULLET"), "with Right Shift held: a click as usual")
click_star(1)
ok(not SB.is_fave("LIGHT_BULLET") and settings[FAVES] == "BOMB", "(and no favourite again)")
ok(row_str() == before and where("LIGHT_BULLET").total == 2 and where("BOMB").total == 1, "the row and the copies as they were")

-- while a button is held, no star appears under the mouse (a card is being dragged over the slot)
mouse_on_slot(2); step(); mouse_down = true; step()
mouse_on_slot(1); step()
ok(not stars()[1] and drawn(2, 0.5, W.AMBER), "a button held, the mouse moved onto another slot: no star there")
mouse_on_slot(2); step(); mouse_down = false; step(3)
ok(row_str() == before, "(let go where it was pressed)")

-- slots with no spell have none: an empty slot, the open slot, an item's
local sampo = new_entity("sampo", INV_FULL)
add_comp(sampo, "ItemComponent", { uses_remaining = -1, inventory_slot = { 14, 0 } })
step(4)
for _, slot in ipairs({ 3, 15, 16 }) do
  mouse_on_slot(slot); hover_none(); step()
  ok(not stars()[slot], "the mouse on slot " .. slot .. " (" .. (slot == 3 and "empty" or slot == 15 and "an item" or "the open slot") .. "): no star")
end
EntityKill(sampo); step(4)

-- a faded spell (one you have none of) has it too
SB.set_show_unowned(PLAYER, true); step(3)
local function slot_of(id)
  for i, en in ipairs(SB.page(SB.shown).entries) do if en.id == id then return i end end
end
local acid = slot_of("ACID_TRAIL")
ok(acid and not row()[acid], "unowned spells shown: Acid trail faded in slot " .. tostring(acid) .. ": " .. page_str(SB.shown))
mouse_on_slot(acid); hover_none(); step()
ok(drawn(acid, 0.5), "the mouse on the faded spell: its star")
mouse_on_star(acid); hover_none(); step(); mouse_down = true; step(); mouse_down = false; step(2)
ok(settings[FAVES] == "ACID_TRAIL,BOMB" and drawn(acid, 1, W.AMBER), "clicked: a spell you have none of is a favourite")
-- its star too is see-through while the mouse is elsewhere, and full
-- with the mouse on its slot or on the star
mouse_away(); step()
ok(drawn(acid, 0.5, W.AMBER) and drawn(2, 0.5, W.AMBER), "the mouse away: the faded spell's star is amber and see-through, as a favourite's you have is")
mouse_on_slot(acid); hover_none(); step()
ok(drawn(acid, 1, W.AMBER), "the mouse on the faded spell's slot: its star full amber")
local ax, ay = at_star(acid)
mouse_at_ui(ax + 4, ay + 1); step()
ok(drawn(acid, 1, W.AMBER), "the mouse on the star's part above the slot: full amber")
mouse_on_slot(2); step()
ok(drawn(acid, 0.5, W.AMBER), "the mouse on another slot: faded again")
mouse_away(); step()

-- a page looked at by resting the mouse on its name: that page's stars
SB.add("TELEPORT_PROJECTILE", -1, 1); step(3)
ok(select(2, stars()) == 2, "(two favourites on this page: two stars)")
SB.switch_page(PLAYER, "6:1"); step(4)
ok(SB.shown == "6:1" and select(2, stars()) == 0, "another page, with no favourite: no stars")
SB.switch_page(PLAYER, "0:1"); step(4)

-- the inventory closed: nothing drawn
inventory_open = false; step(2)
ok(select(2, stars()) == 0, "the inventory closed: no stars")
inventory_open = true; step(3)
ok(select(2, stars()) == 2, "open again: the favourites' stars")

-- the box "Favorites only", under "Show unowned": unticked to begin with
local show, only, merge = find("button", "[x] Show unowned"), find("button", "[ ] Favorites only"), find("button", "[ ] Merge chapters")
ok(show and only and merge and only[3] == show[3] and only[4] > show[4] and only[4] < merge[4] and settings[ONLY] ~= true,
  "the box Favorites only, unticked, under Show unowned and above Merge chapters")
ok(page_str("0:1"):find("LIGHT_BULLET#-1", 1, true) and page_str("2:1") == "DAMAGE#-1", "(every spell is listed: " .. page_str("0:1") .. ")")
click = { match = "[ ] Favorites only" }; step(4)
ok(settings[ONLY] == true and next_settings[ONLY] == true and find("button", "[x] Favorites only"), "clicked: ticked (kept in the setting)")
ok(page_str("0:1") == "BOMB#3 -ACID_TRAIL" and row_str() == "BOMB#3", "only the favourites are left, owned or not: " .. page_str("0:1"))
ok(not SB.layout().by_type[2][1] and not SB.layout().by_type[6][1] and not find_label("Proj. modifiers") and not find_label("Projectile modifiers"),
  "a chapter with no favourite isn't listed")
ok(where("LIGHT_BULLET").total == 2 and where("DAMAGE").total == 1 and group("LIGHT_BULLET", -1).count == 2, "the other spells' copies are still in the spellbook")
ok(drawn(1, 0.5, W.AMBER) and drawn(2, 0.5, W.AMBER), "both slots' stars amber (see-through: the mouse is elsewhere)")

-- a spell stored meanwhile that is no favourite: stored, on no page
in_wand("DAMAGE", -1, 0)
SB.from_wands(PLAYER, "all"); step(4)
ok(group("DAMAGE", -1).count == 2 and page_str("0:1") == "BOMB#3 -ACID_TRAIL" and SB.shown == "0:1", "a spell that is no favourite stored from a wand: counted, on no page")

-- with the box ticked, a favourite's star clicked: its slot goes
click_star(2)
ok(settings[FAVES] == "BOMB" and page_str("0:1") == "BOMB#3" and row_str() == "BOMB#3", "the faded favourite's star clicked: its slot is gone")
click_star(1); step(3)   -- (the row waits a moment for a card that was pressed)
ok(settings[FAVES] == "" and row_str() == "" and where("BOMB").total == 1 and group("BOMB", 3).count == 1,
  "the last favourite's star clicked: no spell is left on the pages; its copy is in the spellbook")
ok(find_text("^All spells hidden$") and find("text", "All pages hidden"), "All spells hidden; Page: All pages hidden")
step(3)
ok(select(2, stars()) == 0 and row_str() == "", "no stars")

-- unticked: every spell again
click = { match = "[x] Favorites only" }; step(4)
ok(settings[ONLY] == false and page_str("0:1"):find("LIGHT_BULLET#-1 BOMB#3", 1, true) and page_str("2:1") == "DAMAGE#-1",
  "unticked: every spell is listed again: " .. page_str("0:1"))

-- with the other controls: the filter's text and "Merge chapters" apply to the favourites
SB.set_fave(PLAYER, "LIGHT_BULLET", true); SB.set_fave(PLAYER, "DAMAGE", true); SB.set_fave(PLAYER, "ACID_TRAIL", true)
SB.set_only_faves(PLAYER, true); step(4)
ok(page_str("0:1") == "LIGHT_BULLET#-1 -ACID_TRAIL" and page_str("2:1") == "DAMAGE#-1", "three favourites, the box ticked: " .. page_str("0:1") .. "; " .. page_str("2:1"))
SB.set_merge_categories(PLAYER, true); step(4)
ok(page_str(SB.ALL .. ":1") == "LIGHT_BULLET#-1 DAMAGE#-1 -ACID_TRAIL" or page_str(SB.ALL .. ":1") == "LIGHT_BULLET#-1 -ACID_TRAIL DAMAGE#-1",
  "Merge chapters: the favourites in one chapter: " .. page_str(SB.ALL .. ":1"))
SB.set_merge_categories(PLAYER, false); step(4)
SB.set_show_unowned(PLAYER, false); step(4)
ok(page_str("0:1") == "LIGHT_BULLET#-1", "Show unowned unticked: only the favourites you have")
SB.set_search(PLAYER, "dam"); step(4)
ok(not SB.layout().by_type[0][1] and page_str("2:1") == "DAMAGE#-1", "the filter box's text: the favourites it names")
SB.set_search(PLAYER, ""); step(4)

-- the box has rows of its own: a click between it and its neighbours ticks one box only
SB.set_only_faves(PLAYER, false); SB.set_show_unowned(PLAYER, true); step(4)
only = find("button", "[ ] Favorites only")
for dy = 0, 9 do
  local was_only, was_show, was_merge = SB.only_faves(), SB.show_unowned(), not SB.categorize()
  hover_none(); mouse_at_ui(only[3] + 20, only[4] + dy); step(2)
  click = { at_mouse = true }; step(2); click = nil
  local changed = (SB.only_faves() ~= was_only and 1 or 0) + (SB.show_unowned() ~= was_show and 1 or 0) + ((not SB.categorize()) ~= was_merge and 1 or 0)
  ok(changed <= 1, "a click " .. dy .. " under the top of its text changes one box at most")
end
mouse_away(); step(2)

-- the setting and the shortcut
SB.set_only_faves(PLAYER, false); step(2)
settings["spellbook.key_only_faves"] = "9"   -- (F)
keys_down[9] = true; step(); keys_down[9] = nil; step(2)
ok(settings[ONLY] == true and find("button", "[x] Favorites only"), "the shortcut Favorites only: ticked")
keys_down[9] = true; step(); keys_down[9] = nil; step(2)
ok(settings[ONLY] == false, "again: unticked")
load_settings()
local by_id = {}
for _, st in ipairs(mod_settings) do if st.id then by_id[st.id] = st end end
ok(by_id.only_faves and by_id.only_faves.ui_name == "Favorites only" and by_id.only_faves.value_default == false and not by_id.only_faves.hidden,
  "the mod settings have it: Favorites only, unticked to begin with")
for line in (by_id.only_faves.ui_description .. "\n"):gmatch("(.-)\n") do ok(#line <= 74, "its tooltip's line fits (" .. #line .. ")") end
ok(by_id.faves and by_id.faves.hidden and by_id.faves.value_default == "", "the favourites are a setting the menu doesn't show, none to begin with")
ok(by_id.key_only_faves and by_id.key_only_faves.ui_name == "Favorites only", "and a shortcut's line, Favorites only")

-- the favourites aren't saved with the run: a new run has them
ok(settings[FAVES] == "ACID_TRAIL,DAMAGE,LIGHT_BULLET", "the favourites, in the mod's settings: " .. tostring(settings[FAVES]))
for k, v in pairs(globals) do ok(not tostring(v):find("ACID_TRAIL,DAMAGE", 1, true), "(not in the run's saved values: " .. k .. ")") end

io.write("\nall checks passed\n")
