-- A spell that isn't unlocked yet has a slot only with the setting "Show locked spells" (and
-- unowned spells shown), a faded one. Such a slot has a small lock at its bottom-left corner:
-- the picture is 9 x 9 as the favourite's star is, drawn as far out of the slot box's corner
-- (3 left and 3 down) and see-through as the star is at rest. It only shows: the mouse on the
-- slot doesn't change it. A locked spell you have a copy of has a card and no lock.
dofile("tests/support/stubs.lua")
add_tag(WAND, "wand")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
local W = SB.widgets
step()
SB.add("LIGHT_BULLET", -1, 1); SB.add("SPLITTER", -1, 2)
inventory_open = true; step(3)

local LOCK = "mods/spellbook/files/gfx/lock.png"
local function locks()
  local by_slot, n = {}, 0
  for _, w in ipairs(gui_log) do
    if w[1] == "image" and w[2] == LOCK then by_slot[w[6] - W.ID.LOCK] = w; n = n + 1 end
  end
  return by_slot, n
end
local function box(slot) return 191 + (slot - 1) * 20, 21 end
local function drawn(slot)
  local l = locks()[slot]
  local x, y = box(slot)
  return l ~= nil and l[3] == x - 3 and l[4] == y + 18 - 9 + 3 and l[5] == 0.5 and l.z == W.Z_HUD - 2 and l.sx == 1 and l.color == nil
end

-- unowned spells shown, locked ones not: Bomb has a faded slot, Nuke none
settings["spellbook.show_unowned"] = true; step(3)
check(page_str("0:1"):find("^LIGHT_BULLET#%-1 %-BOMB SPLITTER#%-1") ~= nil and select(2, locks()) == 0,
  "Show locked spells off: no slot for Nuke, and no lock anywhere")

-- locked ones shown: Nuke's faded slot (slot 3) has the lock, Bomb's (unlocked) has none
settings["spellbook.show_locked"] = true; step(3)
check(page_str("0:1"):find("^LIGHT_BULLET#%-1 %-BOMB %-NUKE SPLITTER#%-1") ~= nil, "Show locked spells on: Nuke has a slot: " .. page_str("0:1"))
check(drawn(3) and select(2, locks()) == 1, "its slot has a lock at its bottom-left corner, 3 left and 3 down of it, see-through; no other slot has")

-- the mouse on the slot: the lock as it was, and the slot's tooltip still there
hover_none(); mouse_at_ui(191 + 2 * 20 + 9, 30); step()
check(drawn(3), "the mouse on the slot: the lock is no brighter")
check(find_tip("NUKE", "Not unlocked yet$"), "and the slot's tooltip is still shown")
hover_none(); mouse_at_ui(5, 300); step()

-- a copy of the locked spell: a card, no lock
SB.add("NUKE", 1, 1); step(3)
check(row_str() == "LIGHT_BULLET#-1 . NUKE#1 SPLITTER#-1" and select(2, locks()) == 0, "a locked spell you have a copy of: its card, no lock: " .. row_str())

-- that copy dragged out (the last one): the slot shows the spell faded, as it will be, with the lock
mouse_at_ui(191 + 2 * 20 + 9, 30); press_on(3)
check(select(2, locks()) == 0, "pressed (the card not lifted yet): no lock")
mouse_at_ui(191 + 2 * 20 + 14, 30); step()
check(drawn(3) and select(2, locks()) == 1, "the last copy dragged out: the faded spell with its lock")
mouse_down = false; hover_none(); step(4)
check(select(2, locks()) == 0, "let go (the card put back): no lock")

-- unowned spells not shown: no faded slots, no lock
SB.relayout(PLAYER, function() SB.change_count(group("NUKE", 1), -1) end); step(3)
check(drawn(3), "the copy gone: the faded slot and its lock again")

-- the spell unlocked during the run: its faded slot stays, without the lock
persistent_flags["card_unlocked_nuke"] = true; step(3)
check(page_str("0:1"):find("^LIGHT_BULLET#%-1 %-BOMB %-NUKE SPLITTER#%-1") ~= nil and select(2, locks()) == 0,
  "the spell unlocked: its faded slot is still there, and the lock is gone")
check(find_tip("NUKE", "^You own no copies of this spell$"), "and its tooltip no longer says it is locked")
persistent_flags["card_unlocked_nuke"] = nil; step(3)
check(drawn(3), "(locked again: the lock is back)")
settings["spellbook.show_unowned"] = false; step(3)
check(select(2, locks()) == 0, "Show unowned unticked: no lock")
print("\nall checks passed")
