
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity ps2_top is
    Port (
        clk      : in  STD_LOGIC;
        rst      : in  STD_LOGIC;
        ps2_clk  : in  STD_LOGIC;
        ps2_data : in  STD_LOGIC;
        led      : out STD_LOGIC_VECTOR(3 downto 0)
    );
end ps2_top;

architecture Behavioral of ps2_top is

    signal scan_code : STD_LOGIC_VECTOR(7 downto 0);
    signal valid     : STD_LOGIC;

    signal break_code : STD_LOGIC := '0';
    signal extended   : STD_LOGIC := '0';

    signal key_value : STD_LOGIC_VECTOR(3 downto 0)
                       := "0000";

begin

    -- Khoi nhan du lieu PS/2
    U1: entity work.ps2_rx
        port map (
            clk       => clk,
            rst       => rst,
            ps2_clk   => ps2_clk,
            ps2_data  => ps2_data,
            scan_code => scan_code,
            valid     => valid
        );

    -- Khoi giai ma phim
    process(clk)
    begin
        if rising_edge(clk) then

            if rst = '1' then

                key_value  <= "0000";
                break_code <= '0';
                extended   <= '0';

            elsif valid = '1' then

                if scan_code = x"E0" then

                    extended <= '1';

                elsif scan_code = x"F0" then

                    break_code <= '1';

                elsif break_code = '1' then

                    -- Bo qua su kien nha phim
                    break_code <= '0';
                    extended   <= '0';

                else

                    if extended = '1' then

                        case scan_code is

                            -- Numpad /
                            when x"4A" =>
                                key_value <= x"D";

                            -- Numpad Enter
                            when x"5A" =>
                                key_value <= x"E";

                            when others =>
                                null;

                        end case;

                    else

                        case scan_code is

                            when x"45" | x"70" =>
                                key_value <= x"0";

                            when x"16" | x"69" =>
                                key_value <= x"1";

                            when x"1E" | x"72" =>
                                key_value <= x"2";

                            when x"26" | x"7A" =>
                                key_value <= x"3";

                            when x"25" | x"6B" =>
                                key_value <= x"4";

                            when x"2E" | x"73" =>
                                key_value <= x"5";

                            when x"36" | x"74" =>
                                key_value <= x"6";

                            when x"3D" | x"6C" =>
                                key_value <= x"7";

                            when x"3E" | x"75" =>
                                key_value <= x"8";

                            when x"46" | x"7D" =>
                                key_value <= x"9";

                            -- Phep cong
                            when x"79" =>
                                key_value <= x"A";

                            -- Phep tru
                            when x"7B" | x"4E" =>
                                key_value <= x"B";

                            -- Phep nhan
                            when x"7C" =>
                                key_value <= x"C";

                            -- Phep chia
                            when x"4A" =>
                                key_value <= x"D";

                            -- Enter hoac dau bang
                            when x"5A" | x"55" =>
                                key_value <= x"E";

                            -- ESC
                            when x"76" =>
                                key_value <= x"0";

                            -- Backspace
                            when x"66" =>
                                key_value <= x"F";

                            when others =>
                                null;

                        end case;

                    end if;

                    extended <= '0';

                end if;

            end if;

        end if;
    end process;

    led <= key_value;

end Behavioral;
