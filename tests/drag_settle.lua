-- A card dragged from the row onto a wand. The game puts it in the wand as the button is let go,
-- but it still has its slot of the row then, and gets the slot it was dropped on a moment later
-- (seen in the log: let go on a wand's first slot, the card was in the wand with slot 7, and a
-- refresh of the inventory on that frame left it there). So the spellbook waits until a card that
-- left the row has been in the same place three frames running before it does anything; the
-- card's slot in the row goes on showing the next copy meanwhile.
dofile("tests/support/stubs.lua")
add_tag(WAND, "wand")
add_comp(WAND, "ItemComponent", { inventory_slot = { 0, 0 } })
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
print = function() end
local W = SB.widgets
local function wand_slot(e) return (ComponentGetValue2(EntityGetFirstComponentIncludingDisabled(e, "ItemComponent"), "inventory_slot")) end
local function next_copy_drawn() return find("image", "bomb.png") ~= nil and find("image", "bomb.png")[6] == W.ID.DRAG_ICON end
step()
SB.add("LIGHT_BULLET", -1, 1); SB.add("BOMB", 3, 2)
inventory_open = true; step(3)
local card = row()[2].e
check(row()[2].id == "BOMB" and group("BOMB", 3).count == 2, "Bomb in slot 2, 2 copies")

-- pressed, dragged, let go on the wand's first slot: this frame the game has put it in the wand,
-- still with slot 2
press_on(2); mouse_at_ui(40, 90); step(2)
comps[INV2].f.mForceRefresh = false
mouse_down = false; set_parent(card, WAND); step()
check(EntityGetParent(card) == WAND and wand_slot(card) == 1, "let go: the card is in the wand, with its slot of the row")
check(group("BOMB", 3).count == 2 and not row()[2] and comps[INV2].f.mForceRefresh == false, "the spellbook waits: nothing counted, no card placed, no refresh")
check(next_copy_drawn(), "its slot still shows the next copy")

-- the game gives it the slot it was dropped on
comps[EntityGetFirstComponentIncludingDisabled(card, "ItemComponent")].f.inventory_slot = { 0, 0 }
step()
check(group("BOMB", 3).count == 2 and comps[INV2].f.mForceRefresh == false and next_copy_drawn(), "the game moves it to slot 1: still waiting")
step()
check(group("BOMB", 3).count == 2 and comps[INV2].f.mForceRefresh == false, "the second frame there: still waiting")
step()
check(group("BOMB", 3).count == 1 and row()[2] and row()[2].id == "BOMB" and row()[2].e ~= card, "the third: one copy taken, the next card placed")
check(comps[INV2].f.mForceRefresh == true, "and the game is asked to show it (a refresh)")
check(EntityGetParent(card) == WAND and wand_slot(card) == 0 and where("BOMB").total == 2, "the card stays in the wand's first slot; every copy counted once")
step(2)
check(not next_copy_drawn(), "and nothing more is drawn over the slot")

-- thrown out of the inventory: the same wait, then one copy less
local last = row()[2].e
press_on(2); mouse_at_ui(400, 300); step(2)
mouse_down = false; set_parent(last, nil); step()
check(group("BOMB", 3) and group("BOMB", 3).count == 1, "thrown: not counted on the frame it is let go")
step(3)
check(not group("BOMB", 3) and where("BOMB").ground == 1 and where("BOMB").total == 2, "then it is: the last copy has left the spellbook")

-- the inventory closed while waiting: the copy is taken off at once
local lb = row()[1].e
press_on(1); mouse_at_ui(40, 90); step(2)
mouse_down = false; set_parent(lb, WAND); step()
check(group("LIGHT_BULLET", -1) ~= nil, "a card just dropped on the wand: waiting")
inventory_open = false; step(2)
check(not group("LIGHT_BULLET", -1) and where("LIGHT_BULLET").total == 1 and EntityGetParent(lb) == WAND, "the inventory closed meanwhile: it is the wand's, counted once")

-- A card that changes slot with no button held (a script, another mod): the row isn't quiet
-- until it has read the same twice, so no other page is shown over it meanwhile.
SB.add("BOMB", -1, 2)
inventory_open = true; hover_none(); step(4)
check(SB.row_quiet() and row()[1] and row()[1].id == "BOMB", "the row at rest: quiet")
local bombs = where("BOMB").total
set_slot(row()[1].e, 5); step()
check(not SB.row_quiet(), "a card in another slot than a frame ago: not quiet")
step(4)
check(SB.row_quiet() and where("BOMB").total == bombs, "settled: quiet again, every copy counted once")
io.write("\nall checks passed\n")
