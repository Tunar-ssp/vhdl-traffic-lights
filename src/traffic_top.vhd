library ieee;
use ieee.std_logic_1164.all;

use work.traffic_pkg.all;

entity traffic_top is
    generic (ClockFrequencyHz : integer);
    port (
        Clk         : in  std_logic;
        nRst        : in  std_logic;
        ButtonPin   : in  std_logic;
        NightPin    : in  std_logic;
        NorthLamps  : out t_Lamps;
        WestLamps   : out t_Lamps;
        WalkLamp    : out std_logic;
        WaitLamp    : out std_logic
    );
end entity;

architecture structure of traffic_top is
    signal PedButton : std_logic;
    signal NightMode : std_logic;
begin

    i_ButtonSync : entity work.input_sync(rtl)
        port map (Clk => Clk, nRst => nRst, AsyncIn => ButtonPin, SyncOut => PedButton);

    i_NightSync : entity work.input_sync(rtl)
        port map (Clk => Clk, nRst => nRst, AsyncIn => NightPin, SyncOut => NightMode);

    i_Fsm : entity work.traffic_fsm(rtl)
        generic map (ClockFrequencyHz => ClockFrequencyHz)
        port map (
            Clk        => Clk,
            nRst       => nRst,
            PedButton  => PedButton,
            NightMode  => NightMode,
            NorthLamps => NorthLamps,
            WestLamps  => WestLamps,
            WalkLamp   => WalkLamp,
            WaitLamp   => WaitLamp);

end architecture;
