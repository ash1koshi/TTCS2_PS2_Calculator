library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity calculator_top is
    port (
        clk      : in  std_logic; -- 100 MHz
        rst      : in  std_logic; -- active high
        ps2_clk  : in  std_logic;
        ps2_data : in  std_logic;
        led      : out std_logic_vector(3 downto 0);
        hsync    : out std_logic;
        vsync    : out std_logic;
        vga_r    : out std_logic_vector(3 downto 0);
        vga_g    : out std_logic_vector(3 downto 0);
        vga_b    : out std_logic_vector(3 downto 0)
    );
end calculator_top;

architecture rtl of calculator_top is
    signal scan_code : std_logic_vector(7 downto 0);
    signal scan_valid, key_valid, clear_all : std_logic;
    signal key_value : std_logic_vector(3 downto 0);
    signal operand_a, operand_b, display_value : signed(31 downto 0);
    signal op_code : std_logic_vector(3 downto 0);
    signal error_code : std_logic_vector(1 downto 0);
    signal result_valid, calc_busy : std_logic;

    type binary_snapshot_t is record
        a, b, v : signed(31 downto 0);
        op : std_logic_vector(3 downto 0);
        result_ok, busy : std_logic;
        err : std_logic_vector(1 downto 0);
    end record;
    constant BIN_ZERO : binary_snapshot_t := (
        a => (others => '0'), b => (others => '0'), v => (others => '0'),
        op => x"0", result_ok => '0', busy => '0', err => "00"
    );
    signal calc_now : binary_snapshot_t;
    signal captured : binary_snapshot_t := BIN_ZERO;

    type screen_t is record
        a, b, v : std_logic_vector(31 downto 0);
        na, nb, nv : std_logic;
        op : std_logic_vector(3 downto 0);
        result_ok, busy : std_logic;
        err : std_logic_vector(1 downto 0);
    end record;
    constant SCREEN_ZERO : screen_t := (
        a => (others => '0'), b => (others => '0'), v => (others => '0'),
        na => '0', nb => '0', nv => '0', op => x"0",
        result_ok => '0', busy => '0', err => "00"
    );
    signal ready_screen, frame_screen : screen_t := SCREEN_ZERO;
    type convert_state_t is (IDLE, LAUNCH, COLLECT);
    signal convert_state : convert_state_t := IDLE;
    signal bcd_start : std_logic;
    signal bcd_a, bcd_b, bcd_value : std_logic_vector(31 downto 0);
    signal neg_a, neg_b, neg_value : std_logic;
    signal bcd_valid_a, bcd_valid_b, bcd_valid_v : std_logic;
    signal bcd_ov_a, bcd_ov_b, bcd_ov_v : std_logic;
    signal received : std_logic_vector(2 downto 0) := (others => '0');

    signal pixel_x, pixel_y : unsigned(9 downto 0);
    signal pixel_tick, frame_tick, video_on : std_logic;
    signal font_char, font_bits : std_logic_vector(7 downto 0);
    signal font_row : unsigned(2 downto 0);
begin
    U_RX : entity work.ps2_rx
        port map (
            clk => clk, rst => rst, ps2_clk => ps2_clk,
            ps2_data => ps2_data, scan_code => scan_code, valid => scan_valid
        );

    U_KEY : entity work.key_decoder
        port map (
            clk => clk, rst => rst, scan_code => scan_code, valid => scan_valid,
            key_value => key_value, key_valid => key_valid, clear_all => clear_all
        );

    U_CALC : entity work.calculator
        port map (
            clk => clk, rst => rst, key_value => key_value,
            key_valid => key_valid, clear_all => clear_all,
            display_value => display_value, operand_a => operand_a,
            operand_b => operand_b, op_code => op_code,
            result_valid => result_valid, error_code => error_code, busy => calc_busy
        );

    -- LEDs retain last recognized key nibble; ESC clears LEDs.
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' or clear_all = '1' then
                led <= x"0";
            elsif key_valid = '1' then
                led <= key_value;
            end if;
        end if;
    end process;

    calc_now <= (a => operand_a, b => operand_b, v => display_value,
                 op => op_code, result_ok => result_valid, busy => calc_busy,
                 err => error_code);

    -- Capture all inputs together, then start each converter on the next clock.
    -- BCD results remain stable until the next conversion completes.
    bcd_start <= '1' when convert_state = LAUNCH else '0';

    U_BCD_A : entity work.binary_to_bcd
        port map (clk => clk, rst => rst, start => bcd_start,
            binary_value => captured.a, bcd_digits => bcd_a, negative => neg_a,
            busy => open, valid => bcd_valid_a, overflow => bcd_ov_a);
    U_BCD_B : entity work.binary_to_bcd
        port map (clk => clk, rst => rst, start => bcd_start,
            binary_value => captured.b, bcd_digits => bcd_b, negative => neg_b,
            busy => open, valid => bcd_valid_b, overflow => bcd_ov_b);
    U_BCD_V : entity work.binary_to_bcd
        port map (clk => clk, rst => rst, start => bcd_start,
            binary_value => captured.v, bcd_digits => bcd_value, negative => neg_value,
            busy => open, valid => bcd_valid_v, overflow => bcd_ov_v);

    process(clk)
        variable next_received : std_logic_vector(2 downto 0);
        variable next_screen : screen_t;
    begin
        if rising_edge(clk) then
            if rst = '1' then
                captured <= BIN_ZERO;
                ready_screen <= SCREEN_ZERO;
                frame_screen <= SCREEN_ZERO;
                convert_state <= IDLE;
                received <= "000";
            else
                case convert_state is
                    when IDLE =>
                        if calc_now /= captured then
                            captured <= calc_now;
                            received <= "000";
                            convert_state <= LAUNCH;
                        end if;

                    when LAUNCH =>
                        convert_state <= COLLECT;

                    when COLLECT =>
                        next_received := received or
                            (bcd_valid_a & bcd_valid_b & bcd_valid_v);
                        received <= next_received;
                        if next_received = "111" then
                            next_screen := (
                                a => bcd_a, b => bcd_b, v => bcd_value,
                                na => neg_a, nb => neg_b, nv => neg_value,
                                op => captured.op, result_ok => captured.result_ok,
                                busy => captured.busy, err => captured.err
                            );
                            if bcd_ov_a = '1' or bcd_ov_b = '1' or bcd_ov_v = '1' then
                                next_screen.err := "10";
                                next_screen.result_ok := '0';
                            end if;
                            ready_screen <= next_screen;
                            convert_state <= IDLE;
                        end if;
                end case;

                -- Change visible content only between complete VGA frames.
                if frame_tick = '1' then
                    frame_screen <= ready_screen;
                end if;
            end if;
        end if;
    end process;

    U_SYNC : entity work.vga_sync
        port map (clk => clk, rst => rst, hsync => hsync, vsync => vsync,
            video_on => video_on, pixel_tick => pixel_tick,
            pixel_x => pixel_x, pixel_y => pixel_y, frame_tick => frame_tick);

    -- Existing font uses char_code / row_addr / font_data.
    -- If row_addr in your existing entity is unsigned, use font_row directly.
    U_FONT : entity work.font_rom
        port map (char_code => font_char,
                  row_addr => std_logic_vector(font_row),
                  font_data => font_bits);

    U_DISPLAY : entity work.vga_display
        port map (
            pixel_x => pixel_x, pixel_y => pixel_y, video_on => video_on,
            bcd_a => frame_screen.a, bcd_b => frame_screen.b,
            bcd_value => frame_screen.v,
            negative_a => frame_screen.na, negative_b => frame_screen.nb,
            negative_value => frame_screen.nv, op_code => frame_screen.op,
            result_valid => frame_screen.result_ok, busy => frame_screen.busy,
            error_code => frame_screen.err,
            font_char => font_char, font_row => font_row, font_bits => font_bits,
            vga_r => vga_r, vga_g => vga_g, vga_b => vga_b
        );
end rtl;
