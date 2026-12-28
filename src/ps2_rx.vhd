
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity ps2_rx is
    Port (
        clk       : in  STD_LOGIC;
        rst       : in  STD_LOGIC;
        ps2_clk   : in  STD_LOGIC;
        ps2_data  : in  STD_LOGIC;
        scan_code : out STD_LOGIC_VECTOR(7 downto 0);
        valid     : out STD_LOGIC
    );
end ps2_rx;

architecture Behavioral of ps2_rx is

    signal clk_sync  : STD_LOGIC_VECTOR(2 downto 0)
                       := "111";

    signal data_sync : STD_LOGIC_VECTOR(1 downto 0)
                       := "11";

    signal bit_count : integer range 0 to 10 := 0;

    signal rx_data   : STD_LOGIC_VECTOR(7 downto 0)
                       := (others => '0');

    signal parity    : STD_LOGIC := '0';

    signal timeout_count : integer range 0 to 200000
                           := 0;

begin

    process(clk)
    begin
        if rising_edge(clk) then

            -- Dong bo tin hieu PS/2
            clk_sync <= clk_sync(1 downto 0) & ps2_clk;
            data_sync <= data_sync(0) & ps2_data;

            valid <= '0';

            if rst = '1' then

                clk_sync      <= "111";
                data_sync     <= "11";
                bit_count     <= 0;
                rx_data       <= (others => '0');
                scan_code     <= (others => '0');
                parity        <= '0';
                timeout_count <= 0;

            -- Phat hien canh xuong PS/2 Clock
            elsif clk_sync(2 downto 1) = "10" then

                timeout_count <= 0;

                case bit_count is

                    -- Start bit
                    when 0 =>
                        if data_sync(1) = '0' then
                            bit_count <= 1;
                            parity <= '0';
                        end if;

                    -- 8 bit du lieu
                    when 1 to 8 =>
                        rx_data(bit_count - 1)
                            <= data_sync(1);

                        parity <= parity xor data_sync(1);

                        bit_count <= bit_count + 1;

                    -- Parity bit
                    when 9 =>
                        parity <= parity xor data_sync(1);
                        bit_count <= 10;

                    -- Stop bit
                    when 10 =>
                        if data_sync(1) = '1'
                           and parity = '1' then

                            scan_code <= rx_data;
                            valid <= '1';

                        end if;

                        bit_count <= 0;

                    when others =>
                        bit_count <= 0;

                end case;

            elsif bit_count /= 0 then

                -- Reset neu khung du lieu bi gian doan
                if timeout_count = 199999 then
                    bit_count <= 0;
                    timeout_count <= 0;
                else
                    timeout_count <= timeout_count + 1;
                end if;

            else
                timeout_count <= 0;
            end if;

        end if;
    end process;

end Behavioral;
