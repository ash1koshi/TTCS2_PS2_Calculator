
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_font_rom is
end tb_font_rom;

architecture sim of tb_font_rom is

    signal char_code : std_logic_vector(7 downto 0)
                       := x"30";

    signal row_addr  : std_logic_vector(2 downto 0)
                       := "000";

    signal font_data : std_logic_vector(7 downto 0);

    type font_type is array (0 to 7)
        of std_logic_vector(7 downto 0);

    constant FONT_0 : font_type :=
        (x"3C", x"66", x"6E", x"76",
         x"66", x"66", x"3C", x"00");

    constant FONT_1 : font_type :=
        (x"18", x"38", x"18", x"18",
         x"18", x"18", x"7E", x"00");

    constant FONT_PLUS : font_type :=
        (x"00", x"18", x"18", x"7E",
         x"18", x"18", x"00", x"00");

begin

    uut : entity work.font_rom
        port map (
            char_code => char_code,
            row_addr  => row_addr,
            font_data => font_data
        );

    stim_proc : process
    begin

        -- TEST 1: Number 0
        char_code <= x"30";

        for i in 0 to 7 loop
            row_addr <= std_logic_vector(to_unsigned(i,3));
            wait for 10 ns;

            assert font_data = FONT_0(i)
                report "FAIL: Number 0"
                severity failure;
        end loop;

        report "PASS: Number 0" severity note;

        -- TEST 2: Number 1
        char_code <= x"31";

        for i in 0 to 7 loop
            row_addr <= std_logic_vector(to_unsigned(i,3));
            wait for 10 ns;

            assert font_data = FONT_1(i)
                report "FAIL: Number 1"
                severity failure;
        end loop;

        report "PASS: Number 1" severity note;

        -- TEST 3: Plus
        char_code <= x"2B";

        for i in 0 to 7 loop
            row_addr <= std_logic_vector(to_unsigned(i,3));
            wait for 10 ns;

            assert font_data = FONT_PLUS(i)
                report "FAIL: Plus"
                severity failure;
        end loop;

        report "PASS: Plus" severity note;

        -- TEST 4: Space
        char_code <= x"20";

        for i in 0 to 7 loop
            row_addr <= std_logic_vector(to_unsigned(i,3));
            wait for 10 ns;

            assert font_data = x"00"
                report "FAIL: Space"
                severity failure;
        end loop;

        report "PASS: Space" severity note;

        report "ALL TESTS PASSED" severity note;

        wait;

    end process;

end sim;
