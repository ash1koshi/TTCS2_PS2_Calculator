library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_calculator is
end tb_calculator;

architecture sim of tb_calculator is

    signal clk : std_logic := '0';
    signal rst : std_logic := '1';
    signal key_value : std_logic_vector(3 downto 0) := x"0";
    signal key_valid, clear_all : std_logic := '0';

    signal display_value, operand_a, operand_b : signed(31 downto 0);
    signal op_code : std_logic_vector(3 downto 0);
    signal result_valid, busy : std_logic;
    signal error_code : std_logic_vector(1 downto 0);

    signal test_id : integer := 0;
    signal done : boolean := false;

begin

    clk <= not clk after 5 ns when not done else '0';

    DUT: entity work.calculator
        port map (
            clk           => clk,
            rst           => rst,
            key_value     => key_value,
            key_valid     => key_valid,
            clear_all     => clear_all,
            display_value => display_value,
            operand_a     => operand_a,
            operand_b     => operand_b,
            op_code       => op_code,
            result_valid  => result_valid,
            error_code    => error_code,
            busy          => busy
        );

    stimulus: process

        -- Gia lap 1 xung key_valid tu key_decoder.
        procedure press(k : std_logic_vector(3 downto 0)) is
        begin
            key_value <= k;
            key_valid <= '1';
            wait until falling_edge(clk);
            key_valid <= '0';
            wait until falling_edge(clk);
        end procedure;

        procedure number(s : string) is
        begin
            for i in s'range loop
                press(std_logic_vector(to_unsigned(
                    character'pos(s(i)) - character'pos('0'), 4)));
            end loop;
        end procedure;

        procedure clear_calc is
        begin
            clear_all <= '1';
            wait until falling_edge(clk);
            clear_all <= '0';
            wait until falling_edge(clk);

            assert display_value = to_signed(0, 32)
                and error_code = "00" and result_valid = '0' and busy = '0'
                and operand_a = to_signed(0, 32) and operand_b = to_signed(0, 32)
                and op_code = x"0"
                report "ESC failed" severity failure;
        end procedure;

        procedure check_display(expected : integer) is
        begin
            assert display_value = to_signed(expected, 32)
                report "Display mismatch in test " & integer'image(test_id)
                    & ", expected " & integer'image(expected)
                    & ", got " & integer'image(to_integer(display_value))
                severity failure;
        end procedure;

        procedure wait_calculation is
        begin
            -- Phep chia can nhieu chu ky hon cong/tru/nhan.
            for i in 0 to 63 loop
                exit when busy = '0';
                wait until falling_edge(clk);
            end loop;
            assert busy = '0' report "Calculation timeout" severity failure;
        end procedure;

        procedure check_result(expected : integer) is
        begin
            wait_calculation;
            assert result_valid = '1' and error_code = "00"
                report "Expected valid result in test " & integer'image(test_id)
                severity failure;
            check_display(expected);
            report "PASS test " & integer'image(test_id)
                & ": result = " & integer'image(expected) severity note;
            wait for 80 ns;
        end procedure;

        procedure check_error(expected : std_logic_vector(1 downto 0)) is
        begin
            wait_calculation;
            assert error_code = expected and result_valid = '0'
                report "Wrong error in test " & integer'image(test_id)
                severity failure;
            report "PASS error test " & integer'image(test_id) severity note;
            wait for 80 ns;
        end procedure;

    begin
        wait until falling_edge(clk);
        rst <= '0';

        -- 1. 12 + 34 = 46
        test_id <= 1;
        number("12"); press(x"A"); number("34"); press(x"E");
        check_result(46);
        assert operand_a = to_signed(12, 32) and operand_b = to_signed(34, 32)
            and op_code = x"A" severity failure;

        -- 2. 15 - 20 = -5
        clear_calc;
        test_id <= 2;
        number("15"); press(x"B"); number("20"); press(x"E");
        check_result(-5);

        -- 3. Tinh tiep voi ket qua am: -5 / 2 = -2
        test_id <= 3;
        press(x"D"); number("2"); press(x"E");
        check_result(-2);

        -- 4. 12 * 5 = 60
        clear_calc;
        test_id <= 4;
        number("12"); press(x"C"); number("5"); press(x"E");
        check_result(60);

        -- 5. 100 / 4 = 25
        clear_calc;
        test_id <= 5;
        number("100"); press(x"D"); number("4"); press(x"E");
        check_result(25);

        -- 6. 7 / 2 = 3 (chia nguyen)
        clear_calc;
        test_id <= 6;
        number("7"); press(x"D"); number("2"); press(x"E");
        check_result(3);

        -- 7. 15 / 0 -> loi 01
        clear_calc;
        test_id <= 7;
        number("15"); press(x"D"); number("0"); press(x"E");
        check_error("01");

        -- 8. Backspace: 123 -> 12, sau do + 45 -> + 4 = 16
        clear_calc;
        test_id <= 8;
        number("123"); press(x"F"); check_display(12);
        press(x"A"); number("45"); press(x"F"); check_display(4);
        press(x"E"); check_result(16);

        -- 9. Bien tren: 99999998 + 1 = 99999999
        clear_calc;
        test_id <= 9;
        number("99999998"); press(x"A"); number("1"); press(x"E");
        check_result(99999999);

        -- 10. Tiep tuc + 1 -> tran so cong
        test_id <= 10;
        press(x"A"); number("1"); press(x"E"); check_error("10");

        -- 11. Tran so nhan
        clear_calc;
        test_id <= 11;
        number("12345"); press(x"C"); number("12345"); press(x"E");
        check_error("10");

        -- 12. Nhap qua 8 chu so
        clear_calc;
        test_id <= 12;
        number("123456789"); check_error("10");

        -- 13. Doi toan tu khi chua nhap B; Enter som bi bo qua.
        clear_calc;
        test_id <= 13;
        number("8"); press(x"A"); press(x"C"); press(x"E");
        assert result_valid = '0' and op_code = x"C" severity failure;
        number("3"); press(x"E"); check_result(24);

        -- 14. Bam so moi sau khi da co ket qua.
        test_id <= 14;
        number("7"); check_display(7);
        assert result_valid = '0' and op_code = x"0" severity failure;
        press(x"A"); number("2"); press(x"E"); check_result(9);

        -- 15. So bi chia nho hon so chia.
        clear_calc;
        test_id <= 15;
        number("2"); press(x"D"); number("7"); press(x"E");
        check_result(0);

        -- 16. ESC mat phep tinh dang chia.
        clear_calc;
        test_id <= 16;
        number("12345678"); press(x"D"); number("3"); press(x"E");
        assert busy = '1' severity failure;
        clear_calc;
        report "PASS test 16: clear while busy" severity note;

        -- 17. Tran so am.
        test_id <= 17;
        number("0"); press(x"B"); number("99999999"); press(x"E");
        check_result(-99999999);
        press(x"B"); number("1"); press(x"E"); check_error("10");

        clear_calc;
        report "PASS: calculator - all 17 test cases" severity note;
        done <= true;
        wait;
    end process;

end sim;
