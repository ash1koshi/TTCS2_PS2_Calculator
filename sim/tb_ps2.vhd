library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_ps2 is
end tb_ps2;

architecture Behavioral of tb_ps2 is

    signal clk      : STD_LOGIC := '0';
    signal rst      : STD_LOGIC := '1';
    signal ps2_clk  : STD_LOGIC := '1';
    signal ps2_data : STD_LOGIC := '1';
    signal led      : STD_LOGIC_VECTOR(3 downto 0);

    constant CLK_PERIOD : time := 10 ns;
    constant PS2_PERIOD : time := 80 us;

    signal finished : boolean := false;

begin

    -- Khoi can kiem tra
    UUT: entity work.ps2_top
        port map (
            clk      => clk,
            rst      => rst,
            ps2_clk  => ps2_clk,
            ps2_data => ps2_data,
            led      => led
        );

    -- Tao clock he thong 100 MHz
    process
    begin
        while not finished loop
            clk <= '0';
            wait for CLK_PERIOD / 2;
            clk <= '1';
            wait for CLK_PERIOD / 2;
        end loop;
        wait;
    end process;

    process

        -- Gui mot bit PS/2
        procedure send_bit(
            constant data_bit : in STD_LOGIC
        ) is
        begin
            ps2_data <= data_bit;

            wait for PS2_PERIOD / 2;

            ps2_clk <= '0';

            wait for PS2_PERIOD / 2;

            ps2_clk <= '1';
        end procedure;

        -- Gui mot khung du lieu PS/2 gom 11 bit
        procedure send_byte(
            constant data_byte : in STD_LOGIC_VECTOR(7 downto 0)
        ) is
            variable parity : STD_LOGIC := '1';
        begin
            parity := '1';

            -- Start bit
            send_bit('0');

            -- 8 data bit, LSB first
            for i in 0 to 7 loop
                send_bit(data_byte(i));
                parity := parity xor data_byte(i);
            end loop;

            -- Odd parity bit
            send_bit(parity);

            -- Stop bit
            send_bit('1');

            ps2_data <= '1';
            ps2_clk  <= '1';

            wait for 100 us;
        end procedure;

    begin

        -- Reset he thong
        rst <= '1';
        wait for 200 ns;

        rst <= '0';
        wait for 100 us;

        -- Test phim 1
        send_byte(x"16");

        assert led = x"1"
            report "ERROR: Key 1"
            severity error;

        -- Test phim 2
        send_byte(x"1E");

        assert led = x"2"
            report "ERROR: Key 2"
            severity error;

        -- Test phim 5
        send_byte(x"2E");

        assert led = x"5"
            report "ERROR: Key 5"
            severity error;

        -- Nha phim 5
        send_byte(x"F0");
        send_byte(x"2E");

        assert led = x"5"
            report "ERROR: Break code"
            severity error;

        -- Test phim 7
        send_byte(x"3D");

        assert led = x"7"
            report "ERROR: Key 7"
            severity error;

        -- Test phim 9
        send_byte(x"46");

        assert led = x"9"
            report "ERROR: Key 9"
            severity error;

        -- Test phep cong
        send_byte(x"79");

        assert led = x"A"
            report "ERROR: Addition"
            severity error;

        -- Test phep tru
        send_byte(x"7B");

        assert led = x"B"
            report "ERROR: Subtraction"
            severity error;

        -- Test phep nhan
        send_byte(x"7C");

        assert led = x"C"
            report "ERROR: Multiplication"
            severity error;

        -- Test phep chia Numpad
        send_byte(x"E0");
        send_byte(x"4A");

        assert led = x"D"
            report "ERROR: Division"
            severity error;

        -- Test phim Enter
        send_byte(x"5A");

        assert led = x"E"
            report "ERROR: Enter"
            severity error;

        -- Test phim Backspace
        send_byte(x"66");

        assert led = x"F"
            report "ERROR: Backspace"
            severity error;

        -- Test phim ESC
        send_byte(x"76");

        assert led = x"0"
            report "ERROR: ESC"
            severity error;

        -- Ket thuc mo phong
        wait for 100 us;

        report "TESTBENCH COMPLETED"
            severity note;

        finished <= true;

        wait;

    end process;

end Behavioral;