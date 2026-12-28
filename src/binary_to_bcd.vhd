library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity binary_to_bcd is
    port (
        clk          : in  std_logic;
        rst          : in  std_logic;
        start        : in  std_logic;
        binary_value : in  signed(31 downto 0);

        bcd_digits   : out std_logic_vector(31 downto 0);
        negative     : out std_logic;
        busy         : out std_logic;
        valid        : out std_logic;
        overflow     : out std_logic
    );
end binary_to_bcd;

architecture rtl of binary_to_bcd is

    -- Calculator ho tro 8 chu so, tu -99999999 den 99999999.
    constant MAX_MAG : unsigned(32 downto 0) :=
        to_unsigned(99999999, 33);

    -- 27 bit du de luu tri tuyet doi cua 99999999.
    signal bin_work : unsigned(26 downto 0) := (others => '0');
    signal bcd_work : unsigned(31 downto 0) := (others => '0');
    signal sign_work : std_logic := '0';
    signal bit_count : integer range 0 to 26 := 0;

    signal busy_reg : std_logic := '0';

begin

    busy <= busy_reg;

    process(clk)
        variable mag : unsigned(32 downto 0);
        variable next_bcd : unsigned(31 downto 0);
    begin
        if rising_edge(clk) then

            -- valid chi bat trong mot chu ky khi co ket qua moi.
            valid <= '0';

            if rst = '1' then
                bin_work <= (others => '0');
                bcd_work <= (others => '0');
                sign_work <= '0';
                bit_count <= 0;
                busy_reg <= '0';
                bcd_digits <= (others => '0');
                negative <= '0';
                overflow <= '0';

            elsif busy_reg = '1' then

                -- Double dabble: cong 3 cho tung nibble BCD >= 5.
                next_bcd := bcd_work;
                for i in 0 to 7 loop
                    if next_bcd(i*4+3 downto i*4) >= to_unsigned(5, 4) then
                        next_bcd(i*4+3 downto i*4) :=
                            next_bcd(i*4+3 downto i*4) + to_unsigned(3, 4);
                    end if;
                end loop;

                -- Dich trai va nap bit nhi phan tiep theo (MSB truoc).
                next_bcd := shift_left(next_bcd, 1);
                next_bcd(0) := bin_work(26);

                bcd_work <= next_bcd;
                bin_work <= shift_left(bin_work, 1);

                if bit_count = 26 then
                    -- Xuat ca 8 chu so va dau cung mot luc.
                    bcd_digits <= std_logic_vector(next_bcd);
                    negative <= sign_work;
                    overflow <= '0';
                    busy_reg <= '0';
                    valid <= '1';
                else
                    bit_count <= bit_count + 1;
                end if;

            elsif start = '1' then

                -- Mo rong len 33 bit truoc khi lay tri tuyet doi,
                -- de khong tran voi gia tri signed 0x80000000.
                mag := unsigned(abs(resize(binary_value, 33)));

                if mag > MAX_MAG then
                    -- Vuot qua 8 chu so.
                    bcd_digits <= (others => '0');
                    negative <= '0';
                    overflow <= '1';
                    valid <= '1';
                else
                    -- Chot du lieu dau vao; bo qua start khi dang busy.
                    bin_work <= resize(mag, bin_work'length);
                    bcd_work <= (others => '0');
                    sign_work <= binary_value(31);
                    bit_count <= 0;
                    busy_reg <= '1';
                end if;
            end if;

        end if;
    end process;
end rtl;
