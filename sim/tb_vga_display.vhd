library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_vga_display is
end tb_vga_display;

architecture sim of tb_vga_display is
    signal pixel_x, pixel_y : unsigned(9 downto 0) := (others => '0');
    signal video_on : std_logic := '1';
    signal bcd_a, bcd_b, bcd_value : std_logic_vector(31 downto 0) := (others => '0');
    signal negative_a, negative_b, negative_value : std_logic := '0';
    signal op_code : std_logic_vector(3 downto 0) := x"0";
    signal result_valid, busy : std_logic := '0';
    signal error_code : std_logic_vector(1 downto 0) := "00";
    signal font_char, font_bits : std_logic_vector(7 downto 0);
    signal font_row : unsigned(2 downto 0);
    signal vga_r, vga_g, vga_b : std_logic_vector(3 downto 0);
    signal rgb : std_logic_vector(11 downto 0);
    signal test_id : integer := 0;
    signal done : boolean := false;
begin
    dut : entity work.vga_display
        port map (
            pixel_x => pixel_x, pixel_y => pixel_y, video_on => video_on,
            bcd_a => bcd_a, bcd_b => bcd_b, bcd_value => bcd_value,
            negative_a => negative_a, negative_b => negative_b,
            negative_value => negative_value, op_code => op_code,
            result_valid => result_valid, busy => busy, error_code => error_code,
            font_char => font_char, font_row => font_row, font_bits => font_bits,
            vga_r => vga_r, vga_g => vga_g, vga_b => vga_b
        );

    rgb <= vga_r & vga_g & vga_b;

    -- Test font: first bit of row 0 and last bit of row 1 are on.
    -- This isolates the renderer from the existing font_rom implementation.
    font_bits <= x"00" when font_char = x"20" else
                 x"80" when font_row = "000" else
                 x"01" when font_row = "001" else x"00";

    stimulus : process
        procedure probe(constant x, y : in natural;
                        constant ch : in character;
                        constant row_n : in natural;
                        constant color : in std_logic_vector(11 downto 0)) is
        begin
            pixel_x <= to_unsigned(x, 10);
            pixel_y <= to_unsigned(y, 10);
            wait for 10 ns;
            assert font_char = std_logic_vector(to_unsigned(character'pos(ch), 8))
                report "Wrong character, test " & integer'image(test_id) &
                       " at (" & integer'image(x) & "," & integer'image(y) & ")"
                severity failure;
            assert font_row = to_unsigned(row_n, 3)
                report "Wrong glyph row, test " & integer'image(test_id)
                severity failure;
            assert rgb = color
                report "Wrong RGB, test " & integer'image(test_id) &
                       " at (" & integer'image(x) & "," & integer'image(y) & ")"
                severity failure;
        end procedure;
        procedure check_text(constant s : in string;
                             constant x, y, scale : in natural;
                             constant color : in std_logic_vector(11 downto 0)) is
        begin
            for i in s'range loop
                if s(i) = ' ' then
                    probe(x+(i-s'low)*8*scale, y, ' ', 0, x"234");
                else
                    probe(x+(i-s'low)*8*scale, y, s(i), 0, color);
                end if;
            end loop;
        end procedure;
    begin
        test_id <= 1;
        probe(0, 60, ' ', 0, x"123"); -- background
        probe(32, 72, ' ', 0, x"468"); -- panel border
        probe(33, 73, ' ', 0, x"234"); -- inside panel
        probe(32, 20, 'P', 0, x"4CF");
        probe(33, 21, 'P', 0, x"4CF"); -- scale 2
        probe(34, 20, 'P', 0, x"234"); -- next glyph bit off
        probe(46, 22, 'P', 1, x"4CF"); -- bit 0 is rightmost
        probe(640, 20, ' ', 0, x"000"); -- outside visible area

        test_id <= 2;
        check_text("0", 48, 116, 2, x"FFF");
        check_text("INPUT", 48, 208, 2, x"9AB");
        check_text("0", 48, 248, 4, x"FFF");

        test_id <= 3;
        bcd_a <= x"00000012"; bcd_b <= x"00000034";
        bcd_value <= x"00000034"; op_code <= x"A";
        wait for 10 ns;
        check_text("12 + 34", 48, 116, 2, x"FFF");
        check_text("34", 48, 248, 4, x"FFF");

        test_id <= 4;
        bcd_value <= x"00000046"; result_valid <= '1';
        wait for 10 ns;
        check_text("RESULT", 48, 208, 2, x"9AB");
        check_text("46", 48, 248, 4, x"5F8");
        probe(51, 251, '4', 0, x"5F8");
        probe(52, 248, '4', 0, x"234");
        probe(76, 252, '4', 1, x"5F8");

        test_id <= 5;
        bcd_a <= x"00000015"; bcd_b <= x"00000020";
        bcd_value <= x"00000005"; negative_value <= '1'; op_code <= x"B";
        wait for 10 ns;
        check_text("15 - 20", 48, 116, 2, x"FFF");
        check_text("-5", 48, 248, 4, x"5F8");

        test_id <= 6;
        bcd_a <= x"99999999"; bcd_b <= x"99999999";
        negative_a <= '1'; negative_b <= '1'; op_code <= x"C";
        bcd_value <= x"99999999";
        wait for 10 ns;
        check_text("-99999999 * -99999999", 48, 116, 2, x"FFF");
        check_text("-99999999", 48, 248, 4, x"5F8");

        test_id <= 7;
        op_code <= x"D"; error_code <= "01"; result_valid <= '0';
        wait for 10 ns;
        check_text("ERROR", 48, 208, 2, x"9AB");
        check_text("DIV BY ZERO", 48, 248, 4, x"F55");

        test_id <= 8;
        error_code <= "10";
        wait for 10 ns;
        check_text("OVERFLOW", 48, 248, 4, x"F55");

        test_id <= 9;
        error_code <= "00"; busy <= '1';
        wait for 10 ns;
        check_text("BUSY", 48, 208, 2, x"9AB");
        check_text("WAIT...", 48, 248, 4, x"FFF");

        test_id <= 10;
        busy <= '0'; video_on <= '0';
        wait for 10 ns;
        probe(48, 248, ' ', 0, x"000");
        probe(32, 20, ' ', 0, x"000");

        test_id <= 11;
        video_on <= '1'; bcd_a <= x"00000000"; bcd_value <= x"00000000";
        negative_a <= '1'; negative_value <= '1'; op_code <= x"0";
        wait for 10 ns;
        check_text("0 ", 48, 116, 2, x"FFF");
        check_text("0 ", 48, 248, 4, x"FFF");

        done <= true;
        report "PASS: vga_display - 11 test groups" severity note;
        wait;
    end process;
end sim;
