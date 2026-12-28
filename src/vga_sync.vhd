library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity vga_sync is
    port (
        clk        : in  std_logic; -- 100 MHz tren Arty A7
        rst        : in  std_logic; -- Reset muc cao

        hsync      : out std_logic;
        vsync      : out std_logic;
        video_on   : out std_logic;
        pixel_tick : out std_logic;
        pixel_x    : out unsigned(9 downto 0);
        pixel_y    : out unsigned(9 downto 0);
        frame_tick : out std_logic
    );
end vga_sync;

architecture rtl of vga_sync is

    -- VGA 640 x 480, pixel rate 25 MHz (gan 60 Hz).
    constant H_VISIBLE : integer := 640;
    constant H_FRONT   : integer := 16;
    constant H_SYNC    : integer := 96;
    constant H_BACK    : integer := 48;
    constant H_TOTAL   : integer := H_VISIBLE + H_FRONT + H_SYNC + H_BACK;

    constant V_VISIBLE : integer := 480;
    constant V_FRONT   : integer := 10;
    constant V_SYNC    : integer := 2;
    constant V_BACK    : integer := 33;
    constant V_TOTAL   : integer := V_VISIBLE + V_FRONT + V_SYNC + V_BACK;

    signal div_count : integer range 0 to 3 := 0;
    signal h_count   : integer range 0 to H_TOTAL - 1 := 0;
    signal v_count   : integer range 0 to V_TOTAL - 1 := 0;

begin

    -- Clock enable: tang toa do moi 4 xung 100 MHz.
    -- Toan bo logic van hoat dong trong cung mien clock 100 MHz.
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                div_count <= 0;
                h_count <= 0;
                v_count <= 0;
            else
                if div_count = 3 then
                    div_count <= 0;

                    -- Ket thuc dong: quay ve cot 0, tang chi so dong.
                    if h_count = H_TOTAL - 1 then
                        h_count <= 0;

                        -- Ket thuc khung: quay ve dong 0.
                        if v_count = V_TOTAL - 1 then
                            v_count <= 0;
                        else
                            v_count <= v_count + 1;
                        end if;
                    else
                        h_count <= h_count + 1;
                    end if;
                else
                    div_count <= div_count + 1;
                end if;
            end if;
        end if;
    end process;

    pixel_tick <= '1' when div_count = 3 and rst = '0' else '0';

    pixel_x <= to_unsigned(h_count, pixel_x'length);
    pixel_y <= to_unsigned(v_count, pixel_y'length);

    -- Xung dong bo ngang va doc tich cuc muc thap.
    hsync <= '0' when h_count >= H_VISIBLE + H_FRONT
                   and h_count < H_VISIBLE + H_FRONT + H_SYNC
                   and rst = '0' else '1';

    vsync <= '0' when v_count >= V_VISIBLE + V_FRONT
                   and v_count < V_VISIBLE + V_FRONT + V_SYNC
                   and rst = '0' else '1';

    -- Chi hien thi RGB trong vung 640 x 480.
    video_on <= '1' when h_count < H_VISIBLE and v_count < V_VISIBLE
                      and rst = '0' else '0';

    -- Xung 1 chu ky 100 MHz ngay truoc khi chuyen sang khung moi.
    frame_tick <= '1' when h_count = H_TOTAL - 1
                       and v_count = V_TOTAL - 1
                       and div_count = 3 and rst = '0' else '0';

end rtl;
