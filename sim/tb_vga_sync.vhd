library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_vga_sync is
end tb_vga_sync;

architecture sim of tb_vga_sync is

    signal clk : std_logic := '0';
    signal rst : std_logic := '1';

    signal hsync, vsync, video_on, pixel_tick, frame_tick : std_logic;
    signal pixel_x, pixel_y : unsigned(9 downto 0);

    -- So lieu tong ket sau khi kiem tra du mot khung.
    signal checked_pixels   : integer := 0;
    signal active_pixels    : integer := 0;
    signal hsync_low_pixels : integer := 0;
    signal vsync_low_pixels : integer := 0;
    signal done : boolean := false;

begin

    clk <= not clk after 5 ns when not done else '0';

    DUT: entity work.vga_sync
        port map (
            clk        => clk,
            rst        => rst,
            hsync      => hsync,
            vsync      => vsync,
            video_on   => video_on,
            pixel_tick => pixel_tick,
            pixel_x    => pixel_x,
            pixel_y    => pixel_y,
            frame_tick => frame_tick
        );

    stimulus: process
        variable expected_h, expected_v, expected_video : std_logic;
        variable total_count, active_count : integer := 0;
        variable h_low_count, v_low_count : integer := 0;
        variable start_time : time;
    begin

        -- Reset trong vai chu ky clock.
        wait for 100 ns;
        wait until falling_edge(clk);
        assert pixel_x = to_unsigned(0, 10)
            and pixel_y = to_unsigned(0, 10)
            and hsync = '1' and vsync = '1'
            and pixel_tick = '0' and video_on = '0'
            and frame_tick = '0'
            report "Reset failed" severity failure;

        rst <= '0';
        wait for 1 ns;
        start_time := now;

        -- Kiem tra toan bo 800 x 525 vi tri trong mot khung.
        -- Moi pixel chinh xac 4 chu ky 100 MHz = 40 ns.
        for y in 0 to 524 loop
            for x in 0 to 799 loop

                expected_h := '1';
                expected_v := '1';
                expected_video := '0';

                if x >= 656 and x <= 751 then
                    expected_h := '0';
                end if;

                if y >= 490 and y <= 491 then
                    expected_v := '0';
                end if;

                if x < 640 and y < 480 then
                    expected_video := '1';
                end if;

                for phase in 0 to 3 loop
                    assert pixel_x = to_unsigned(x, 10)
                        and pixel_y = to_unsigned(y, 10)
                        report "Wrong pixel coordinate" severity failure;

                    assert hsync = expected_h
                        report "Wrong HSYNC" severity failure;

                    assert vsync = expected_v
                        report "Wrong VSYNC" severity failure;

                    assert video_on = expected_video
                        report "Wrong visible area" severity failure;

                    if phase = 3 then
                        assert pixel_tick = '1'
                            report "Missing pixel tick" severity failure;
                    else
                        assert pixel_tick = '0'
                            report "Extra pixel tick" severity failure;
                    end if;

                    if x = 799 and y = 524 and phase = 3 then
                        assert frame_tick = '1'
                            report "Missing frame tick" severity failure;
                    else
                        assert frame_tick = '0'
                            report "Extra frame tick" severity failure;
                    end if;

                    wait until falling_edge(clk);
                    wait for 1 ns;
                end loop;

                -- Dem so pixel theo gia tri da kiem tra.
                total_count := total_count + 1;
                if expected_video = '1' then
                    active_count := active_count + 1;
                end if;
                if expected_h = '0' then
                    h_low_count := h_low_count + 1;
                end if;
                if expected_v = '0' then
                    v_low_count := v_low_count + 1;
                end if;

            end loop;
        end loop;

        -- Kiem tra quay ve goc trai tren sau mot khung.
        assert pixel_x = to_unsigned(0, 10)
            and pixel_y = to_unsigned(0, 10)
            and frame_tick = '0' and video_on = '1'
            report "Frame wrap failed" severity failure;

        assert now - start_time = 16800 us
            report "Wrong frame period" severity failure;

        assert total_count = 420000
            and active_count = 307200
            and h_low_count = 50400
            and v_low_count = 1600
            report "Wrong frame totals" severity failure;

        checked_pixels   <= total_count;
        active_pixels    <= active_count;
        hsync_low_pixels <= h_low_count;
        vsync_low_pixels <= v_low_count;

        -- Dung clock sau khi hoan thanh.
        report "PASS: vga_sync - full 800x525 frame" severity note;
        report "Visible pixels = 307200, frame period = 16.8 ms" severity note;

        done <= true;
        wait;
    end process;

end sim;
