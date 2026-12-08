-- How wide the game draws a text: the widths of its font's letters (the `width` of each
-- character in the game's data/fonts/font_pixel.xml, characters 32 to 126), added up. That is
-- what GuiGetTextDimensions gives in the game: it agrees with the widths asked there
-- (tests/support/game_sizes.lua: "SPELLBOOK" 51, "[x] Merge chapters" 76, "Proj. modifiers" 56)
-- and with the bookmark's tooltip, whose longest line is 260 wide. A character the table
-- doesn't have counts 6, the font's widest.
-- Load after stubs.lua: this replaces its GuiGetTextDimensions.
local WIDTHS = {
  3, 3, 4, 6, 6, 6, 6, 2, 6, 6, 6, 6, 3, 6, 2, 6,                    --   ! " # $ % & ' ( ) * + , - . /
  6, 4, 6, 6, 6, 6, 6, 6, 6, 6, 2, 2, 6, 6, 6, 6,                    -- 0 1 2 3 4 5 6 7 8 9 : ; < = > ?
  6, 6, 6, 6, 6, 6, 6, 6, 6, 5, 6, 6, 5, 6, 6, 6,                    -- @ A B C D E F G H I J K L M N O
  5, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6,                    -- P Q R S T U V W X Y Z [ \ ] ^ _
  3, 4, 4, 4, 4, 4, 4, 4, 4, 2, 4, 4, 2, 6, 4, 4,                    -- ` a b c d e f g h i j k l m n o
  4, 4, 4, 4, 4, 4, 4, 6, 4, 4, 4, 6, 6, 6, 6,                       -- p q r s t u v w x y z { | } ~
}
function font_width(s)
  local w = 0
  for i = 1, #s do
    local b = s:byte(i)
    if b >= 32 and b <= 126 then
      w = w + WIDTHS[b - 31]
    elseif b >= 192 then
      w = w + 6   -- (the first byte of a character outside ASCII; its other bytes count nothing)
    end
  end
  return w
end
function GuiGetTextDimensions(g, s) return font_width(s), 9 end
