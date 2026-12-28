library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_binary_to_bcd is
end tb_binary_to_bcd;

architecture sim of tb_binary_to_bcd is

    signal clk : std_logic := '0';
    signal rst : std_logic := '1';
    signal start : std_logic := '0';
    signal binary_value : signed(31 downto 0) := (others => '0');

    signal bcd_digits : std_logic_vector(31 downto 0);
    signal negative, busy, valid, overflow : std_logic;

    signal test_id : integer := 0;
    signal done : boolean := false;

begin

    clk <= not clk after 5 ns when not done else '0';

    DUT: entity work.binary_to_bcd
        port map (
            clk          => clk,
            rst          => rst,
            start        => start,
            binary_value => binary_value,
            bcd_digits   => bcd_digits,
            negative     => negative,
            busy         => busy,
            valid        => valid,
            overflow     => overflow
        );

    stimulus: process
        procedure run_case (
            id : integer;
            input_value : signed(31 downto 0);
            expected_bcd : std_logic_vector(31 downto 0);
            expected_sign : std_logic;
            expected_overflow : std_logic := '0'
        ) is
            variable old_bcd : std_logic_vector(31 downto 0);
            variable old_sign, old_overflow : std_logic;
        begin
            test_id <= id;
            old_bcd := bcd_digits;
            old_sign := negative;
            old_overflow := overflow;

            binary_value <= input_value;
            start <= '1';

            wait until falling_edge(clk);
            start <= '0';

            if expected_overflow = '0' then
                assert busy = '1' and valid = '0'
                    report "Start handshake failed" severity failure;

                -- Doi du 27 buoc double dabble.
                for i in 1 to 27 loop
                    wait until falling_edge(clk);
                    if i < 27 then
                        assert busy = '1' and valid = '0'
                            and bcd_digits = old_bcd
                            and negative = old_sign
                            and overflow = old_overflow
                            report "Output changed before conversion completed"
                            severity failure;
                    end if;
                end loop;
            end if;

            assert valid = '1' and busy = '0'
                report "Conversion did not complete" severity failure;
            assert bcd_digits = expected_bcd
                report "Wrong BCD in test " & integer'image(id) severity failure;
            assert negative = expected_sign
                report "Wrong sign in test " & integer'image(id) severity failure;
            assert overflow = expected_overflow
                report "Wrong overflow in test " & integer'image(id) severity failure;

            report "PASS test " & integer'image(id) severity note;

            wait until falling_edge(clk);
            assert valid = '0' report "valid must be one clock" severity failure;

            -- Them khoang cach de de quan sat waveform.
            wait for 80 ns;
        end procedure;

    begin

        wait until falling_edge(clk);
        rst <= '0';
        assert bcd_digits = x"00000000" and busy = '0'
            and valid = '0' and negative = '0' and overflow = '0'
            report "Reset failed" severity failure;

        -- So 0 va cac ket qua tu Calculator.
        run_case(1, to_signed(0, 32),  x"00000000", '0');
        run_case(2, to_signed(46, 32), x"00000046", '0');
        run_case(3, to_signed(-5, 32), x"00000005", '1');
        run_case(4, to_signed(-2, 32), x"00000002", '1');
        run_case(5, to_signed(60, 32), x"00000060", '0');
        run_case(6, to_signed(25, 32), x"00000025", '0');

        -- So nhieu chu so, bao gom cac chu so 0 o giua.
        run_case(7, to_signed(12345678, 32), x"12345678", '0');
        run_case(8, to_signed(-1002003, 32), x"01002003", '1');
        run_case(9, to_signed(99999999, 32), x"99999999", '0');
        run_case(10, to_signed(-99999999, 32), x"99999999", '1');

        -- Vuot qua gioi han 8 chu so.
        run_case(11, to_signed(100000000, 32), x"00000000", '0', '1');
        run_case(12, to_signed(-100000000, 32), x"00000000", '0', '1');
        run_case(13, signed'(x"80000000"), x"00000000", '0', '1');
        run_case(14, signed'(x"7FFFFFFF"), x"00000000", '0', '1');

        -- Input hop le sau loi tran.
        run_case(15, to_signed(12, 32), x"00000012", '0');

        -- Reset trong luc dang chuyen doi.
        test_id <= 16;
        binary_value <= to_signed(12345678, 32);
        start <= '1';
        wait until falling_edge(clk);
        start <= '0';
        assert busy = '1' severity failure;
        wait until falling_edge(clk);
        rst <= '1';
        wait until falling_edge(clk);
        rst <= '0';
        assert busy = '0' and valid = '0' and overflow = '0'
            and bcd_digits = x"00000000" and negative = '0'
            report "Reset while busy failed" severity failure;
        report "PASS test 16: reset while busy" severity note;

        run_case(17, to_signed(-12345, 32), x"00012345", '1');

        report "PASS: binary_to_bcd - all 17 test cases" severity note;
        done <= true;
        wait;
    end process;
end sim;
