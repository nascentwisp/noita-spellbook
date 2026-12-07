-- The page list with the game's own spells (422, by type) and text widths, unowned spells shown,
-- the panel made as narrow as it goes:
-- the panel is narrow enough to clear a 26-slot wand at the screen's right edge, each type's page
-- numbers go on one or two rows beside its card, a line with too many for that has arrows
-- instead, which fit, and the list fits on the screen.
dofile("tests/support/stubs.lua")
dofile("tests/support/game_sizes.lua")   -- (the game's text widths and spell counts; label_y, page_numbers)
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
settings["spellbook.hide_unowned"] = false
settings["spellbook.panel_width"] = "0"     -- (dragged to its least width)
settings["spellbook.panel_height"] = "280"  -- (and tall enough for every line: the list doesn't scroll)
step(); inventory_open = true; step(3)
local pnl = find("panel")
local px, pw = pnl[2], pnl[4]
-- (with the padding as it usually is, 4: a card's frame and the text 56 wide, 4 around and between them)
check(pw == 84 and 640 - 2 - pw - 2 == 544 + 8,
  "at its least the panel is 84 wide (88 with its border): at the screen's right edge its border starts 8 after a 26-slot wand's last slot (which ends at x 544)")

local nums = page_numbers
local function inside(by_n)
  for _, w in pairs(by_n) do
    if w[3] < px or w[3] + GuiGetTextDimensions(nil, w[2]) > px + pw then return false end
  end
  return true
end

check(#SB.layout().by_type[0] == 9 and #SB.layout().by_type[2] == 10, "122 projectiles: 9 pages of 15; 143 modifiers: 10")
local proj, pn, pys = nums("Projectiles", "Static proj.")
local mod, mn, mys = nums("Proj. modifiers", "Multicasts")
check(proj == "0 1 2 3 4 5 6 | 7 8" and mod == "0 1 2 3 4 5 6 | 7 8 9", "their numbers on two rows, as many to a row as fit: " .. proj .. "; " .. mod)
check(nums("Static proj.", "Proj. modifiers") == "0 1 2" and nums("Other", "Utility") == "0 1 2" and nums("Passives") == "",
  "the shorter lines' numbers on one row; none for a line with one page (Passives)")
check(pys[1] == label_y("Projectiles") + 9 and pys[2] == pys[1] + 10 and pn[7][3] == pn[0][3] and inside(pn) and inside(mn),
  "the first row under the name, the second 10 below it (4 between their digits) and starting under the 0, every number inside the panel")
check(pn[1][3] - pn[0][3] == 6 + 3 and pn[8][3] - pn[7][3] == 6 + 3, "the numbers 3 apart")
-- (a card's frame is 16 tall, and 4 from the next: 20. Under a second row of numbers, 4 to the
-- next card's frame: 9 more)
check(label_y("Static proj.") - label_y("Projectiles") == 29 and label_y("Proj. modifiers") - label_y("Static proj.") == 20,
  "a line with two rows of numbers is 9 taller; the others 20")
check(pnl[3] + pnl[5] <= 358, "the list fits on the screen (the panel ends at " .. (pnl[3] + pnl[5]) .. ")")

-- the numbers' areas on a second row: its first number's reaches the panel's left edge, below
-- the card (beside the card's bottom edge the line is still its first page's); its last
-- number's, and the first row's, reach the right edge
local line_y = label_y("Projectiles")
hover_none(); mouse_at_ui(px + 3, pys[2] + 5); step(12)
check(pys[2] + 5 >= line_y + 20 and SB.shown == "0:8", "the mouse under the card, on the second row: the 7's page shown")
mouse_at_ui(px + 3, line_y + 19); step(2)
check(SB.shown == "0:1", "beside the card's bottom edge: the first page")
mouse_at_ui(px + pw - 2, pys[2] + 5); step(2)
check(SB.shown == "0:9", "at the panel's right edge on the second row: the 8's page")
mouse_at_ui(px + pw - 2, pys[1] + 4); step(2)
check(SB.shown == "0:7", "and on the first row: the 6's page")
mouse_at_ui(-1000, -1000); step(3)

click = { match = "Proj. modifiers" }; step(3)
local faded = 0
for _, w in ipairs(gui_log) do if w[1] == "image" and w[2] == "x.png" and w[5] < 1 then faded = faded + 1 end end
check(SB.selected == "2:1" and row_str() == "" and faded == 15, "Projectile modifiers 1, with none owned: 15 faded spells (the last slot is left open)")

-- with the Sampo in the row (14 spells to a page), the modifiers have 11 pages: the 10 goes on
-- the second row with the rest
local sampo = new_entity("sampo", INV_FULL)
add_comp(sampo, "ItemComponent", { uses_remaining = -1, inventory_slot = { 15, 0 } })
step(4)
mod, mn = nums("Proj. modifiers", "Multicasts")
check(#SB.layout().by_type[2] == 11 and mod == "0 1 2 3 4 5 6 | 7 8 9 10" and inside(mn),
  "the Sampo in the row: the 143 modifiers take 11 pages (14 to a page): " .. mod)

-- "Merge chapters": one line, All, with 31 pages (14 to a page): too many for two rows of numbers,
-- so it has the arrows and counter instead, which fit beside the card
click = { match = "[ ] Merge chapters" }; step(4)
pnl = find("panel")
local FIRST, LAST = "\194\171", "\194\187"
local first, last, total = find("text", FIRST), find("button", LAST), find("text", "/30")
check(#SB.layout().by_type[SB.ALL] == 31 and nums("All") == "" and total and find("text", "00") and find("button", ">"),
  "Merge chapters: the All line's 31 pages: no numbers, '< 00/30 >' instead")
check(first and last and first[3] == find("button", "All")[3] and last[3] + 6 == px + pw - 3
  and last[4] == label_y("All") + 9,
  "its arrows under the name, from the name's left edge to 4 from the border's line on the right")
check(find("text", "<")[3] - first[3] == 6 + 2, "at this width their parts are 2 apart (3 apart would not fit)")
settings["spellbook.panel_width"] = tostring(pw + 4); step(2)
check(find("text", "<")[3] - find("text", FIRST)[3] == 6 + 3 and find("button", LAST)[3] + 6 <= px + pw + 4 - 3, "4 wider: 3 apart")
settings["spellbook.panel_width"] = "0"; step(2)
check(pnl[4] == pw and pnl[3] + pnl[5] <= 358, "the panel as wide as before, and on the screen")

-- the search's line: "Search Results" is 1 wider than "Proj. modifiers", so at the least width it
-- reads "Search", and the panel is no wider for it
SB.set_search(PLAYER, "a"); step(3)
check(find("button", "Search") and not find("button", "Search Results") and find("panel")[4] == pw,
  "at the least width the search's line reads Search, and the panel is as wide as before")
settings["spellbook.panel_width"] = tostring(pw + 1); step(2)
check(find("button", "Search Results") and not find("button", "Search"), "1 wider: Search Results")
print("\nall checks passed")
