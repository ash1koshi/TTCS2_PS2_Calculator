library ieee;
use ieee.std_logic_1164.all;

entity vga_test is
    port (
        clk : in std_logic;
        rst : in std_logic;
        vga_r : out std_logic_vector(3 downto 0);
        vga_g : out std_logic_vector(3 downto 0);
        vga_b : out std_logic_vector(3 downto 0);
        vga_hs : out std_logic;
        vga_vs : out std_logic
    );
end entity;

architecture rtl of vga_test is
    signal div4 : integer range 0 to 3 := 0;
    signal x : integer range 0 to 799 := 0;
    signal y : integer range 0 to 524 := 0;
begin
    -- Pixel enable: 100 MHz / 4 = 25 MHz.
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                div4 <= 0;
                x <= 0;
                y <= 0;
            elsif div4 = 3 then
                div4 <= 0;
                if x = 799 then
                    x <= 0;
                    if y = 524 then
                        y <= 0;
                    else
                        y <= y + 1;
                    end if;
                else
                    x <= x + 1;
                end if;
            else
                div4 <= div4 + 1;
            end if;
        end if;
    end process;

    -- 640 x 480, negative sync polarity.
    vga_hs <= '0' when x >= 656 and x < 752 else '1';
    vga_vs <= '0' when y >= 490 and y < 492 else '1';

    process(x, y)
    begin
        vga_r <= "0000";
        vga_g <= "0000";
        vga_b <= "0000";
        if x < 640 and y < 480 then
            if x < 160 then
                vga_r <= "1111";
            elsif x < 320 then
                vga_g <= "1111";
            elsif x < 480 then
                vga_b <= "1111";
            else
                vga_r <= "1111";
                vga_g <= "1111";
                vga_b <= "1111";
            end if;
        end if;
    end process;
end architecture;