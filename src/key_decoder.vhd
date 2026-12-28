library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity key_decoder is
    port (
        clk       : in  std_logic;
        rst       : in  std_logic;
        scan_code : in  std_logic_vector(7 downto 0);
        valid     : in  std_logic;
        key_value : out std_logic_vector(3 downto 0);
        key_valid : out std_logic;
        clear_all : out std_logic
    );
end key_decoder;

architecture rtl of key_decoder is
    signal extended, releasing : std_logic := '0';
begin
    process(clk)
        variable value : std_logic_vector(3 downto 0);
        variable recognized : boolean;
    begin
        if rising_edge(clk) then
            key_valid <= '0';
            clear_all <= '0';

            if rst = '1' then
                key_value <= x"0";
                extended <= '0';
                releasing <= '0';
            elsif valid = '1' then
                if scan_code = x"E0" then
                    extended <= '1';
                elsif scan_code = x"F0" then
                    releasing <= '1';
                else
                    -- Ket thuc chuoi ma, ke ca E0 F0 xx.
                    extended <= '0';
                    releasing <= '0';
                    if releasing = '0' then
                        recognized := true;
                        value := x"0";
                        if extended = '1' then
                            case scan_code is
                                when x"4A" => value := x"D"; -- Numpad /
                                when x"5A" => value := x"E"; -- Numpad Enter
                                when others => recognized := false;
                            end case;
                        else
                            case scan_code is
                                when x"45" | x"70" => value := x"0";
                                when x"16" | x"69" => value := x"1";
                                when x"1E" | x"72" => value := x"2";
                                when x"26" | x"7A" => value := x"3";
                                when x"25" | x"6B" => value := x"4";
                                when x"2E" | x"73" => value := x"5";
                                when x"36" | x"74" => value := x"6";
                                when x"3D" | x"6C" => value := x"7";
                                when x"3E" | x"75" => value := x"8";
                                when x"46" | x"7D" => value := x"9";
                                when x"79" => value := x"A"; -- +
                                when x"7B" | x"4E" => value := x"B"; -- -
                                when x"7C" => value := x"C"; -- *
                                when x"4A" => value := x"D"; -- /
                                when x"5A" | x"55" => value := x"E"; -- Enter, =
                                when x"66" => value := x"F"; -- Backspace
                                when x"76" =>
                                    clear_all <= '1'; -- ESC
                                    key_value <= x"0";
                                    recognized := false;
                                when others => recognized := false;
                            end case;
                        end if;
                        if recognized then
                            key_value <= value;
                            key_valid <= '1';
                        end if;
                    end if;
                end if;
            end if;
        end if;
    end process;
end rtl;
