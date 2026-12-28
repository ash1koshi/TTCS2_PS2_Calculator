library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_calculator_top is
end tb_calculator_top;

architecture sim of tb_calculator_top is
    signal clk : std_logic := '0';
    signal rst : std_logic := '1';
    signal ps2_clk, ps2_data : std_logic := '1';
    signal led : std_logic_vector(3 downto 0);
    signal hsync, vsync : std_logic;
    signal vga_r, vga_g, vga_b : std_logic_vector(3 downto 0);
    signal rgb : std_logic_vector(11 downto 0);
    signal ref_char : std_logic_vector(7 downto 0) := x"20";
    signal ref_row : std_logic_vector(2 downto 0) := "000";
    signal ref_bits : std_logic_vector(7 downto 0);
    signal test_id : integer := 0;
    signal done : boolean := false;
    constant HALF_PS2 : time := 30 us;
    constant PIXEL_TIME : time := 40 ns;
begin
    clk <= not clk after 5 ns when not done else '0';
    rgb <= vga_r & vga_g & vga_b;

    DUT : entity work.calculator_top
        port map (clk => clk, rst => rst, ps2_clk => ps2_clk, ps2_data => ps2_data,
            led => led, hsync => hsync, vsync => vsync,
            vga_r => vga_r, vga_g => vga_g, vga_b => vga_b);

    REF_FONT : entity work.font_rom
        port map (char_code => ref_char, row_addr => ref_row, font_data => ref_bits);

    stimulus : process
        procedure send_bit(constant value : in std_logic) is
        begin
            ps2_data <= value;
            wait for HALF_PS2;
            ps2_clk <= '0';
            wait for HALF_PS2;
            ps2_clk <= '1';
        end procedure;

        procedure send_byte(constant data : in std_logic_vector(7 downto 0)) is
            variable parity : std_logic := '1';
        begin
            ps2_clk <= '1';
            ps2_data <= '1';
            wait for 60 us;
            send_bit('0');
            for i in 0 to 7 loop
                send_bit(data(i));
                parity := parity xor data(i);
            end loop;
            send_bit(parity);
            send_bit('1');
            ps2_data <= '1';
            wait for 60 us;
        end procedure;

        procedure key(constant make_code : in std_logic_vector(7 downto 0);
                      constant expect_led : in std_logic_vector(3 downto 0)) is
        begin
            send_byte(make_code);
            assert led = expect_led report "PS2/key decode/LED mismatch"
                severity failure;
        end procedure;

        -- VSYNC rises at (0,492); next frame starts 33 lines later.
        -- Check every scaled glyph pixel at one sample per font cell bit,
        -- against the ROM for the expected text; colors must also match.
        procedure check_screen(constant s : in string;
                               constant foreground : in std_logic_vector(11 downto 0);
                               constant x0, y0, scale : in natural) is
            variable target, frame_start : time;
            variable expected : std_logic_vector(11 downto 0);
            type bool_array is array(natural range <>) of boolean;
            variable ink : bool_array(s'range) := (others => false);
        begin
            wait until rising_edge(vsync);
            frame_start := now + 33*800*PIXEL_TIME;
            for row_n in 0 to 7 loop
                for i in s'range loop
                    ref_char <= std_logic_vector(to_unsigned(character'pos(s(i)), 8));
                    ref_row <= std_logic_vector(to_unsigned(row_n, 3));
                    wait for 1 ns;
                    for col_n in 0 to 7 loop
                        target := frame_start
                            + ((y0+row_n*scale)*800 + x0
                            + (i-s'low)*8*scale + col_n*scale)*PIXEL_TIME
                            + 20 ns;
                        assert target > now report "Sampling schedule error"
                            severity failure;
                        wait for target-now;
                        if ref_bits(7-col_n) = '1' and s(i) /= ' ' then
                            expected := foreground;
                            ink(i) := true;
                        else
                            expected := x"234";
                        end if;
                        assert rgb = expected
                            report "Rendered text or color mismatch: test " &
                                   integer'image(test_id) & " char " & character'image(s(i)) &
                                   " row " & integer'image(row_n) & " col " & integer'image(col_n)
                            severity failure;
                    end loop;
                end loop;
            end loop;
            for i in s'range loop
                assert s(i) = ' ' or ink(i)
                    report "Font missing glyph " & character'image(s(i))
                    severity failure;
            end loop;
        end procedure;

    begin
        wait for 200 ns;
        assert led = x"0" report "Reset LED mismatch" severity failure;
        rst <= '0';
        wait for 100 us;

        -- Test 1: 12 + 34 = 46. Send raw PS/2 make and break codes.
        test_id <= 1;
        key(x"16", x"1");
        send_byte(x"F0"); send_byte(x"16");
        assert led = x"1" report "Release should not change LED" severity failure;
        key(x"1E", x"2");
        key(x"79", x"A");
        key(x"26", x"3");
        key(x"25", x"4");
        key(x"5A", x"E");
        check_screen("46", x"5F8", 48, 248, 4);
        report "PASS: 12 + 34 = 46" severity note;

        -- Test 2: ESC, then 15 - 20 = -5.
        test_id <= 2;
        key(x"76", x"0");
        key(x"16", x"1"); key(x"2E", x"5");
        key(x"7B", x"B");
        key(x"1E", x"2"); key(x"45", x"0");
        key(x"5A", x"E");
        check_screen("-5", x"5F8", 48, 248, 4);
        report "PASS: 15 - 20 = -5" severity note;

        -- Test 3: extended numpad division, division-by-zero error.
        test_id <= 3;
        key(x"76", x"0");
        key(x"3E", x"8");
        send_byte(x"E0"); key(x"4A", x"D");
        key(x"45", x"0");
        key(x"5A", x"E");
        check_screen("DIV BY ZERO", x"F55", 48, 248, 4);
        report "PASS: 8 / 0 -> DIV BY ZERO" severity note;

        -- Test 4: clear error and check initial display again.
        test_id <= 4;
        key(x"76", x"0");
        check_screen("0", x"FFF", 48, 248, 4);
        report "PASS: ESC clears error" severity note;

        report "PASS: calculator_top - 4 end-to-end test groups" severity note;
        done <= true;
        wait;
    end process;
end sim;
