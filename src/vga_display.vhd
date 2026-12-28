library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Combinational VGA character renderer, 640 x 480.
-- Connect font_char -> font_rom.char_code, font_row -> row_index,
-- and font_rom.row_bits -> font_bits (bit 7 is the leftmost pixel).
-- Feed BCD digits and their signs from binary_to_bcd.
entity vga_display is
    port (
        pixel_x      : in  unsigned(9 downto 0);
        pixel_y      : in  unsigned(9 downto 0);
        video_on     : in  std_logic;
        bcd_a        : in  std_logic_vector(31 downto 0);
        bcd_b        : in  std_logic_vector(31 downto 0);
        bcd_value    : in  std_logic_vector(31 downto 0);
        negative_a   : in  std_logic;
        negative_b   : in  std_logic;
        negative_value : in std_logic;
        op_code      : in  std_logic_vector(3 downto 0);
        result_valid : in  std_logic;
        busy         : in  std_logic;
        error_code   : in  std_logic_vector(1 downto 0);
        font_char    : out std_logic_vector(7 downto 0);
        font_row     : out unsigned(2 downto 0);
        font_bits    : in  std_logic_vector(7 downto 0);
        vga_r        : out std_logic_vector(3 downto 0);
        vga_g        : out std_logic_vector(3 downto 0);
        vga_b        : out std_logic_vector(3 downto 0)
    );
end vga_display;

architecture rtl of vga_display is
    subtype rgb_t is std_logic_vector(11 downto 0);
    subtype number_text_t is string(1 to 9);
    subtype line_text_t is string(1 to 32);
    constant BACKGROUND_C : rgb_t := x"123";
    constant PANEL    : rgb_t := x"234";
    constant BORDER_C : rgb_t := x"468";
    constant WHITE_C  : rgb_t := x"FFF";
    constant CYAN_C   : rgb_t := x"4CF";
    constant GREEN_C  : rgb_t := x"5F8";
    constant RED_C    : rgb_t := x"F55";
    constant MUTED    : rgb_t := x"9AB";

    signal bg_color, fg_color : rgb_t;
    signal text_enable : std_logic;
    signal glyph_col : integer range 0 to 7;
    signal rgb : rgb_t;

    -- BCD packed MS digit in bits 31:28, LS digit in bits 3:0.
    -- Suppress leading zeros but preserve zero itself.
    function number_text(digits : std_logic_vector(31 downto 0);
                         neg : std_logic) return number_text_t is
        variable s : number_text_t := (others => ' ');
        variable p : integer range 1 to 10 := 1;
        variable started : boolean := false;
        variable d : integer range 0 to 15;
    begin
        if neg = '1' and digits /= x"00000000" then
            s(p) := '-';
            p := p + 1;
        end if;
        for i in 7 downto 0 loop
            d := to_integer(unsigned(digits(i*4+3 downto i*4)));
            if d /= 0 or started or i = 0 then
                if d <= 9 then
                    s(p) := character'val(character'pos('0') + d);
                else
                    s(p) := '?';
                end if;
                p := p + 1;
                started := true;
            end if;
        end loop;
        return s;
    end function;

    function operator_char(op : std_logic_vector(3 downto 0))
        return character is
    begin
        case op is
            when x"A" => return '+';
            when x"B" => return '-';
            when x"C" => return '*';
            when x"D" => return '/';
            when others => return ' ';
        end case;
    end function;

    -- Build a compact expression, with spaces around the operator.
    function expression_text(a, b : number_text_t;
                             op : std_logic_vector(3 downto 0))
        return line_text_t is
        variable s : line_text_t := (others => ' ');
        variable p : integer range 1 to 33 := 1;
        variable c : character;
    begin
        for i in 1 to 9 loop
            if a(i) /= ' ' then
                s(p) := a(i);
                p := p + 1;
            end if;
        end loop;
        c := operator_char(op);
        if c /= ' ' then
            p := p + 1;
            s(p) := c;
            p := p + 2;
            for i in 1 to 9 loop
                if b(i) /= ' ' then
                    s(p) := b(i);
                    p := p + 1;
                end if;
            end loop;
        end if;
        return s;
    end function;

begin
    -- Select a character and its 8x8 glyph coordinate from pixel position.
    -- Text is scaled 2x (16x16) or 4x (32x32).
    -- No additional clock or register: sync and RGB remain aligned.
    process(pixel_x, pixel_y, video_on, bcd_a, bcd_b, bcd_value,
            negative_a, negative_b, negative_value, op_code,
            result_valid, busy, error_code)
        variable x, y : integer range 0 to 1023;
        variable c : character;
        variable row_n, col_n : integer range 0 to 7;
        variable idx : integer;
        variable fg, bg : rgb_t;
        variable en : std_logic;
        variable expr, value_line, label_line : line_text_t;

        procedure put_text(constant s : in string;
                           constant x0, y0, scale : in integer;
                           constant color : in rgb_t) is
        begin
            if x >= x0 and x < x0 + s'length*8*scale and
               y >= y0 and y < y0 + 8*scale then
                idx := (x-x0)/(8*scale);
                c := s(s'low + idx);
                row_n := ((y-y0)/scale) mod 8;
                col_n := ((x-x0)/scale) mod 8;
                fg := color;
                if c /= ' ' then
                    en := '1';
                else
                    en := '0';
                end if;
            end if;
        end procedure;
    begin
        x := to_integer(pixel_x);
        y := to_integer(pixel_y);
        c := ' ';
        row_n := 0;
        col_n := 0;
        fg := WHITE_C;
        bg := BACKGROUND_C;
        en := '0';
        expr := expression_text(number_text(bcd_a, negative_a),
                                number_text(bcd_b, negative_b), op_code);
        value_line := (others => ' ');
        label_line := (others => ' ');

        if error_code = "01" then
            label_line(1 to 5) := "ERROR";
            value_line(1 to 11) := "DIV BY ZERO";
        elsif error_code = "10" then
            label_line(1 to 5) := "ERROR";
            value_line(1 to 8) := "OVERFLOW";
        elsif error_code /= "00" then
            label_line(1 to 5) := "ERROR";
            value_line(1 to 7) := "UNKNOWN";
        elsif busy = '1' then
            label_line(1 to 4) := "BUSY";
            value_line(1 to 7) := "WAIT...";
        elsif result_valid = '1' then
            label_line(1 to 6) := "RESULT";
            value_line(1 to 9) := number_text(bcd_value, negative_value);
        else
            label_line(1 to 5) := "INPUT";
            value_line(1 to 9) := number_text(bcd_value, negative_value);
        end if;

        if video_on = '1' and x < 640 and y < 480 then
            -- Header and two panels.
            if y < 56 then
                bg := PANEL;
            elsif x >= 32 and x < 608 and y >= 72 and y < 160 then
                if x = 32 or x = 607 or y = 72 or y = 159 then
                    bg := BORDER_C;
                else
                    bg := PANEL;
                end if;
            elsif x >= 32 and x < 608 and y >= 192 and y < 320 then
                if x = 32 or x = 607 or y = 192 or y = 319 then
                    bg := BORDER_C;
                else
                    bg := PANEL;
                end if;
            end if;

            put_text("PS2 CALCULATOR", 32, 20, 2, CYAN_C);
            put_text("EXPRESSION", 48, 84, 2, MUTED);
            -- At most 21 characters: two signed 8-digit numbers + operator.
            put_text(expr(1 to 21), 48, 116, 2, WHITE_C);
            put_text(label_line(1 to 6), 48, 208, 2, MUTED);
            if error_code /= "00" then
                put_text(value_line(1 to 11), 48, 248, 4, RED_C);
            elsif result_valid = '1' and busy = '0' then
                put_text(value_line(1 to 11), 48, 248, 4, GREEN_C);
            else
                put_text(value_line(1 to 11), 48, 248, 4, WHITE_C);
            end if;
            put_text("ESC: CLEAR", 32, 368, 2, MUTED);
            put_text("ENTER: CALCULATE", 32, 400, 2, MUTED);
            put_text("BACKSPACE: DELETE", 32, 432, 2, MUTED);
        else
            bg := x"000";
            en := '0';
        end if;

        font_char <= std_logic_vector(to_unsigned(character'pos(c), 8));
        font_row <= to_unsigned(row_n, 3);
        glyph_col <= col_n;
        text_enable <= en;
        bg_color <= bg;
        fg_color <= fg;
    end process;

    -- A glyph bit selects foreground versus background.
    rgb <= fg_color when text_enable = '1' and font_bits(7-glyph_col) = '1'
           else bg_color;
    vga_r <= rgb(11 downto 8);
    vga_g <= rgb(7 downto 4);
    vga_b <= rgb(3 downto 0);
end rtl;
