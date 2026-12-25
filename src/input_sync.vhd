library ieee;
use ieee.std_logic_1164.all;

-- Two flip-flops in a row. The button and the night switch are not
-- related to our clock, so they pass through here first.
entity input_sync is
    port (
        Clk      : in  std_logic;
        nRst     : in  std_logic;
        AsyncIn  : in  std_logic;
        SyncOut  : out std_logic
    );
end entity;

architecture rtl of input_sync is
    signal Stage1 : std_logic := '0';
begin

    process(Clk) is
    begin
        if rising_edge(Clk) then
            if nRst = '0' then
                Stage1  <= '0';
                SyncOut <= '0';
            else
                Stage1  <= AsyncIn;
                SyncOut <= Stage1;
            end if;
        end if;
    end process;

end architecture;
