library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_key_decoder is
end entity;

architecture sim of tb_key_decoder is
    signal clk, valid, key_valid, clear_all : std_logic := '0';
    signal rst : std_logic := '1';
    signal scan_code : std_logic_vector(7 downto 0) := x"00";
    signal key_value : std_logic_vector(3 downto 0);
    signal done : boolean := false;
begin
    clk <= not clk after 5 ns when not done else '0';
    dut: entity work.key_decoder
port map (
    clk       => clk,
    rst       => rst,
    scan_code => scan_code,
    valid     => valid,
    key_value => key_value,
    key_valid => key_valid,
    clear_all => clear_all
);    process
        variable last_value : integer := 0;
        procedure send(code : std_logic_vector(7 downto 0);
                       expected : integer := -1; clear : std_logic := '0') is
        begin
            scan_code <= code;
            valid <= '1';
            wait until falling_edge(clk);
            valid <= '0';
            if expected >= 0 then
                last_value := expected;
                assert key_valid = '1' severity failure;
            else
                assert key_valid = '0' severity failure;
            end if;
            if clear = '1' then last_value := 0; end if;
            assert clear_all = clear severity failure;
            assert key_value = std_logic_vector(to_unsigned(last_value, 4)) severity failure;
            wait until falling_edge(clk);
            assert key_valid = '0' and clear_all = '0' severity failure;
        end procedure;
    begin
        wait until falling_edge(clk);
        rst <= '0';
        send(x"73",5); send(x"F0"); send(x"73");
        send(x"75",8); send(x"79",10); send(x"7A",3);
        send(x"E0"); send(x"4A",13);
        send(x"E0"); send(x"F0"); send(x"4A");
        send(x"E0"); send(x"5A",14);
        send(x"E0"); send(x"75"); -- Arrow up, not digit 8
        send(x"66",15); send(x"76",-1,'1');
        send(x"F0"); send(x"76"); send(x"45",0);
        send(x"7B",11); send(x"7C",12); send(x"55",14);
        report "PASS: key_decoder" severity note;
        done <= true;
        wait;
    end process;
end sim;
