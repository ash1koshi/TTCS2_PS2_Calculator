
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity font_rom is
    port (
        char_code : in  std_logic_vector(7 downto 0);
        row_addr  : in  std_logic_vector(2 downto 0);
        font_data : out std_logic_vector(7 downto 0)
    );
end font_rom;

architecture Behavioral of font_rom is

    type font_type is array (0 to 7)
        of std_logic_vector(7 downto 0);

    signal glyph : font_type;

begin

    process(char_code)
    begin
        case char_code is

            -- Number 0
            when x"30" =>
                glyph <= (x"3C", x"66", x"6E", x"76",
                          x"66", x"66", x"3C", x"00");

            -- Number 1
            when x"31" =>
                glyph <= (x"18", x"38", x"18", x"18",
                          x"18", x"18", x"7E", x"00");

            -- Number 2
            when x"32" =>
                glyph <= (x"3C", x"66", x"06", x"0C",
                          x"30", x"60", x"7E", x"00");

            -- Number 3
            when x"33" =>
                glyph <= (x"3C", x"66", x"06", x"1C",
                          x"06", x"66", x"3C", x"00");

            -- Number 4
            when x"34" =>
                glyph <= (x"0C", x"1C", x"3C", x"6C",
                          x"7E", x"0C", x"0C", x"00");

            -- Number 5
            when x"35" =>
                glyph <= (x"7E", x"60", x"7C", x"06",
                          x"06", x"66", x"3C", x"00");

            -- Number 6
            when x"36" =>
                glyph <= (x"1C", x"30", x"60", x"7C",
                          x"66", x"66", x"3C", x"00");

            -- Number 7
            when x"37" =>
                glyph <= (x"7E", x"06", x"0C", x"18",
                          x"30", x"30", x"30", x"00");

            -- Number 8
            when x"38" =>
                glyph <= (x"3C", x"66", x"66", x"3C",
                          x"66", x"66", x"3C", x"00");

            -- Number 9
            when x"39" =>
                glyph <= (x"3C", x"66", x"66", x"3E",
                          x"06", x"0C", x"38", x"00");

            -- Plus
            when x"2B" =>
                glyph <= (x"00", x"18", x"18", x"7E",
                          x"18", x"18", x"00", x"00");

            -- Minus
            when x"2D" =>
                glyph <= (x"00", x"00", x"00", x"7E",
                          x"00", x"00", x"00", x"00");

            -- Multiply
            when x"2A" =>
                glyph <= (x"00", x"66", x"3C", x"18",
                          x"3C", x"66", x"00", x"00");

            -- Divide
            when x"2F" =>
                glyph <= (x"02", x"06", x"0C", x"18",
                          x"30", x"60", x"40", x"00");

            -- Equal
            when x"3D" =>
                glyph <= (x"00", x"00", x"7E", x"00",
                          x"7E", x"00", x"00", x"00");

            -- Letter A
            when x"41" =>
                glyph <= (x"18", x"3C", x"66", x"66",
                          x"7E", x"66", x"66", x"00");

            -- Letter B
            when x"42" =>
                glyph <= (x"7C", x"66", x"66", x"7C",
                          x"66", x"66", x"7C", x"00");

            -- Letter C
            when x"43" =>
                glyph <= (x"3C", x"66", x"60", x"60",
                          x"60", x"66", x"3C", x"00");

            -- Letter D
            when x"44" =>
                glyph <= (x"78", x"6C", x"66", x"66",
                          x"66", x"6C", x"78", x"00");

            -- Letter E
            when x"45" =>
                glyph <= (x"7E", x"60", x"60", x"7C",
                          x"60", x"60", x"7E", x"00");

            -- Letter F
            when x"46" =>
                glyph <= (x"7E", x"60", x"60", x"7C",
                          x"60", x"60", x"60", x"00");

            -- Letter G
            when x"47" =>
                glyph <= (x"3C", x"66", x"60", x"6E",
                          x"66", x"66", x"3E", x"00");

            -- Letter H
            when x"48" =>
                glyph <= (x"66", x"66", x"66", x"7E",
                          x"66", x"66", x"66", x"00");

            -- Letter I
            when x"49" =>
                glyph <= (x"3C", x"18", x"18", x"18",
                          x"18", x"18", x"3C", x"00");

            -- Letter J
            when x"4A" =>
                glyph <= (x"1E", x"0C", x"0C", x"0C",
                          x"0C", x"6C", x"38", x"00");

            -- Letter K
            when x"4B" =>
                glyph <= (x"66", x"6C", x"78", x"70",
                          x"78", x"6C", x"66", x"00");

            -- Letter L
            when x"4C" =>
                glyph <= (x"60", x"60", x"60", x"60",
                          x"60", x"60", x"7E", x"00");

            -- Letter M
            when x"4D" =>
                glyph <= (x"63", x"77", x"7F", x"6B",
                          x"63", x"63", x"63", x"00");

            -- Letter N
            when x"4E" =>
                glyph <= (x"66", x"76", x"7E", x"7E",
                          x"6E", x"66", x"66", x"00");

            -- Letter O
            when x"4F" =>
                glyph <= (x"3C", x"66", x"66", x"66",
                          x"66", x"66", x"3C", x"00");

            -- Letter P
            when x"50" =>
                glyph <= (x"7C", x"66", x"66", x"7C",
                          x"60", x"60", x"60", x"00");

            -- Letter Q
            when x"51" =>
                glyph <= (x"3C", x"66", x"66", x"66",
                          x"6A", x"6C", x"36", x"00");

            -- Letter R
            when x"52" =>
                glyph <= (x"7C", x"66", x"66", x"7C",
                          x"6C", x"66", x"66", x"00");

            -- Letter S
            when x"53" =>
                glyph <= (x"3C", x"66", x"60", x"3C",
                          x"06", x"66", x"3C", x"00");

            -- Letter T
            when x"54" =>
                glyph <= (x"7E", x"18", x"18", x"18",
                          x"18", x"18", x"18", x"00");

            -- Letter U
            when x"55" =>
                glyph <= (x"66", x"66", x"66", x"66",
                          x"66", x"66", x"3C", x"00");

            -- Letter V
            when x"56" =>
                glyph <= (x"66", x"66", x"66", x"66",
                          x"66", x"3C", x"18", x"00");

            -- Letter W
            when x"57" =>
                glyph <= (x"63", x"63", x"63", x"6B",
                          x"7F", x"77", x"63", x"00");

            -- Letter X
            when x"58" =>
                glyph <= (x"00", x"66", x"3C", x"18",
                          x"3C", x"66", x"00", x"00");

            -- Letter Y
            when x"59" =>
                glyph <= (x"66", x"66", x"66", x"3C",
                          x"18", x"18", x"18", x"00");

            -- Letter Z
            when x"5A" =>
                glyph <= (x"7E", x"06", x"0C", x"18",
                          x"30", x"60", x"7E", x"00");

            -- Colon
            when x"3A" =>
                glyph <= (x"00", x"18", x"18", x"00",
                          x"18", x"18", x"00", x"00");

            -- Decimal point
            when x"2E" =>
                glyph <= (x"00", x"00", x"00", x"00",
                          x"00", x"18", x"18", x"00");

            -- Space
            when x"20" =>
                glyph <= (others => x"00");

            -- Unsupported characters
            when others =>
                glyph <= (others => x"00");

        end case;
    end process;

    font_data <= glyph(to_integer(unsigned(row_addr)));

end Behavioral;
