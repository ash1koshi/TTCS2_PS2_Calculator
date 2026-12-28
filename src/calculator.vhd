library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity calculator is
    port (
        clk           : in  std_logic;
        rst           : in  std_logic;
        key_value     : in  std_logic_vector(3 downto 0);
        key_valid     : in  std_logic;
        clear_all     : in  std_logic;

        display_value : out signed(31 downto 0);
        operand_a     : out signed(31 downto 0);
        operand_b     : out signed(31 downto 0);
        op_code       : out std_logic_vector(3 downto 0);
        result_valid  : out std_logic;
        error_code    : out std_logic_vector(1 downto 0);
        busy          : out std_logic
    );
end calculator;

architecture rtl of calculator is

    -- So nguyen toi da 8 chu so, co ho tro ket qua am.
    subtype number_t is signed(27 downto 0);
    subtype wide_t is signed(55 downto 0);
    constant MAX_VALUE : wide_t := to_signed(99999999, 56);
    constant MIN_VALUE : wide_t := to_signed(-99999999, 56);

    type state_t is (ENTER_A, ENTER_B, EXECUTE_OP, CHECK_RESULT,
                     DIVIDE_OP, SHOW_RESULT, SHOW_ERROR);

    signal state : state_t := ENTER_A;

    signal a_reg, b_reg, result_reg : number_t := (others => '0');
    signal wide_result : wide_t := (others => '0');
    signal op_reg : std_logic_vector(3 downto 0) := x"0";
    signal err_reg : std_logic_vector(1 downto 0) := "00";

    -- Luu gia tri truoc moi chu so de Backspace khong can bo chia 10.
    type history_t is array (0 to 7) of number_t;
    signal history : history_t := (others => (others => '0'));
    signal digit_count : integer range 0 to 8 := 0;

    -- Bo chia nguyen thuc hien theo tung bit trong 28 chu ky.
    signal div_q   : unsigned(27 downto 0) := (others => '0');
    signal div_d   : unsigned(27 downto 0) := (others => '0');
    signal div_r   : unsigned(28 downto 0) := (others => '0');
    signal div_neg : std_logic := '0';
    signal div_count : integer range 0 to 27 := 0;

begin

    operand_a <= resize(a_reg, 32);
    operand_b <= resize(b_reg, 32);
    op_code <= op_reg;
    error_code <= err_reg;

    result_valid <= '1' when state = SHOW_RESULT else '0';

    busy <= '1' when state = EXECUTE_OP or state = CHECK_RESULT
                  or state = DIVIDE_OP else '0';

    with state select
        display_value <= resize(a_reg, 32)      when ENTER_A,
                         resize(result_reg, 32) when SHOW_RESULT,
                         to_signed(0, 32)       when SHOW_ERROR,
                         resize(b_reg, 32)      when others;

    process(clk)
        variable digit : number_t;
        variable q_next : unsigned(27 downto 0);
        variable r_next : unsigned(28 downto 0);
    begin
        if rising_edge(clk) then

            -- BTN0 hoac ESC: xoa toan bo, ke ca khi dang tinh.
            if rst = '1' or clear_all = '1' then
                state <= ENTER_A;
                a_reg <= (others => '0');
                b_reg <= (others => '0');
                result_reg <= (others => '0');
                wide_result <= (others => '0');
                op_reg <= x"0";
                err_reg <= "00";
                digit_count <= 0;
                div_q <= (others => '0');
                div_d <= (others => '0');
                div_r <= (others => '0');
                div_neg <= '0';
                div_count <= 0;

            else
                case state is

                    -- Nhap toan hang A hoac B.
                    when ENTER_A | ENTER_B =>
                        if key_valid = '1' then
                            digit := signed(resize(unsigned(key_value), 28));

                            if unsigned(key_value) <= to_unsigned(9, 4) then
                                if digit_count = 8 then
                                    err_reg <= "10"; -- Tran so / qua 8 chu so
                                    state <= SHOW_ERROR;
                                else
                                    if state = ENTER_A then
                                        history(digit_count) <= a_reg;
                                        a_reg <= shift_left(a_reg, 3)
                                                 + shift_left(a_reg, 1) + digit;
                                    else
                                        history(digit_count) <= b_reg;
                                        b_reg <= shift_left(b_reg, 3)
                                                 + shift_left(b_reg, 1) + digit;
                                    end if;
                                    digit_count <= digit_count + 1;
                                end if;

                            elsif key_value = x"F" then
                                -- Backspace: tro ve gia tri truoc do.
                                if digit_count > 0 then
                                    if state = ENTER_A then
                                        a_reg <= history(digit_count - 1);
                                    else
                                        b_reg <= history(digit_count - 1);
                                    end if;
                                    digit_count <= digit_count - 1;
                                end if;

                            elsif key_value = x"A" or key_value = x"B"
                               or key_value = x"C" or key_value = x"D" then
                                if state = ENTER_A then
                                    op_reg <= key_value;
                                    b_reg <= (others => '0');
                                    digit_count <= 0;
                                    state <= ENTER_B;
                                elsif digit_count = 0 then
                                    -- Co the doi phep tinh khi chua nhap B.
                                    op_reg <= key_value;
                                end if;

                            elsif key_value = x"E" then
                                -- Enter / '=': bat dau tinh khi da nhap B.
                                if state = ENTER_B and digit_count > 0 then
                                    state <= EXECUTE_OP;
                                end if;
                            end if;
                        end if;

                    -- Thuc hien phep tinh.
                    when EXECUTE_OP =>
                        case op_reg is
                            when x"A" =>
                                wide_result <= resize(a_reg, 56) + resize(b_reg, 56);
                                state <= CHECK_RESULT;

                            when x"B" =>
                                wide_result <= resize(a_reg, 56) - resize(b_reg, 56);
                                state <= CHECK_RESULT;

                            when x"C" =>
                                wide_result <= a_reg * b_reg;
                                state <= CHECK_RESULT;

                            when x"D" =>
                                if b_reg = to_signed(0, 28) then
                                    err_reg <= "01"; -- Chia cho 0
                                    state <= SHOW_ERROR;
                                else
                                    div_q <= unsigned(abs(a_reg));
                                    div_d <= unsigned(abs(b_reg));
                                    div_r <= (others => '0');
                                    div_neg <= a_reg(27) xor b_reg(27);
                                    div_count <= 0;
                                    state <= DIVIDE_OP;
                                end if;

                            when others =>
                                state <= ENTER_A;
                        end case;

                    -- Chia lay phan nguyen, bo phan thap phan.
                    -- Khoi phuc so du, 1 bit thuong moi chu ky.
                    when DIVIDE_OP =>
                        r_next := shift_left(div_r, 1);
                        r_next(0) := div_q(27);
                        q_next := shift_left(div_q, 1);

                        if r_next >= resize(div_d, 29) then
                            r_next := r_next - resize(div_d, 29);
                            q_next(0) := '1';
                        end if;

                        div_r <= r_next;
                        div_q <= q_next;

                        if div_count = 27 then
                            if div_neg = '1' then
                                wide_result <= -signed(resize(q_next, 56));
                            else
                                wide_result <= signed(resize(q_next, 56));
                            end if;
                            state <= CHECK_RESULT;
                        else
                            div_count <= div_count + 1;
                        end if;

                    -- Kiem tra tran so truoc khi thu hep ve 28 bit.
                    when CHECK_RESULT =>
                        if wide_result > MAX_VALUE or wide_result < MIN_VALUE then
                            err_reg <= "10";
                            state <= SHOW_ERROR;
                        else
                            result_reg <= resize(wide_result, 28);
                            err_reg <= "00";
                            state <= SHOW_RESULT;
                        end if;

                    when SHOW_RESULT =>
                        if key_valid = '1' then
                            if unsigned(key_value) <= to_unsigned(9, 4) then
                                -- Bam so sau Enter: bat dau phep tinh moi.
                                history(0) <= (others => '0');
                                a_reg <= signed(resize(unsigned(key_value), 28));
                                b_reg <= (others => '0');
                                result_reg <= (others => '0');
                                op_reg <= x"0";
                                digit_count <= 1;
                                state <= ENTER_A;

                            elsif key_value = x"A" or key_value = x"B"
                               or key_value = x"C" or key_value = x"D" then
                                -- Dung ket qua truoc lam toan hang A.
                                a_reg <= result_reg;
                                b_reg <= (others => '0');
                                op_reg <= key_value;
                                digit_count <= 0;
                                state <= ENTER_B;
                            end if;
                        end if;

                    when SHOW_ERROR =>
                        -- Cho ESC hoac reset de xoa loi.
                        null;

                end case;
            end if;
        end if;
    end process;

end rtl;
