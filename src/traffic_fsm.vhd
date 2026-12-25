library ieee;
use ieee.std_logic_1164.all;

use work.traffic_pkg.all;

entity traffic_fsm is
    generic (ClockFrequencyHz : integer);
    port (
        Clk        : in  std_logic;
        nRst       : in  std_logic;  -- active low, synchronous
        PedButton  : in  std_logic;
        NightMode  : in  std_logic;
        NorthLamps : out t_Lamps;
        WestLamps  : out t_Lamps;
        WalkLamp   : out std_logic;  -- '1' = pedestrians may cross
        WaitLamp   : out std_logic   -- '1' = button press is remembered
    );
end entity;

architecture rtl of traffic_fsm is

    type t_State is (NorthNext, StartNorth, North, StopNorth,
                     WestNext,  StartWest,  West,  StopWest,
                     Walk, WalkClear, Night);

    signal State      : t_State := NorthNext;
    signal Counter    : natural := 0;       -- clock cycles spent in this state
    signal PedWaiting : std_logic := '0';
    signal FlashOn    : std_logic := '0';

begin

    -- 60 s * ClockFrequencyHz has to fit in a 32-bit integer
    assert ClockFrequencyHz <= integer'high / T_GREEN
        report "ClockFrequencyHz is too high, the green timer would overflow"
        severity failure;

    -- State register, timer and the pedestrian memory
    FSM_PROC : process(Clk) is

        -- Stay in the present state for Seconds, then go to NextState
        procedure ChangeStateAfter(Seconds : integer; NextState : t_State) is
        begin
            if Counter = ToCycles(Seconds, ClockFrequencyHz) - 1 then
                State   <= NextState;
                Counter <= 0;
            end if;
        end procedure;

    begin
        if rising_edge(Clk) then
            if nRst = '0' then
                State      <= NorthNext;
                Counter    <= 0;
                PedWaiting <= '0';
                FlashOn    <= '0';
            else

                Counter <= Counter + 1;  -- ChangeStateAfter may override this

                if State = Walk then
                    PedWaiting <= '0';
                elsif PedButton = '1' then
                    PedWaiting <= '1';
                end if;

                case State is

                    -- All red. The only place where the normal cycle can branch
                    when NorthNext =>
                        if PedWaiting = '1' then
                            ChangeStateAfter(T_SHORT, Walk);
                        elsif NightMode = '1' then
                            ChangeStateAfter(T_SHORT, Night);
                        else
                            ChangeStateAfter(T_SHORT, StartNorth);
                        end if;

                    when StartNorth => ChangeStateAfter(T_SHORT, North);
                    when North      => ChangeStateAfter(T_GREEN, StopNorth);
                    when StopNorth  => ChangeStateAfter(T_SHORT, WestNext);
                    when WestNext   => ChangeStateAfter(T_SHORT, StartWest);
                    when StartWest  => ChangeStateAfter(T_SHORT, West);
                    when West       => ChangeStateAfter(T_GREEN, StopWest);
                    when StopWest   => ChangeStateAfter(T_SHORT, NorthNext);

                    when Walk       => ChangeStateAfter(T_WALK, WalkClear);

                    -- All red again so slow walkers can finish crossing
                    when WalkClear =>
                        if NightMode = '1' then
                            ChangeStateAfter(T_SHORT, Night);
                        else
                            ChangeStateAfter(T_SHORT, StartNorth);
                        end if;

                    when Night =>
                        if NightMode = '0' or PedWaiting = '1' then
                            State   <= NorthNext;
                            Counter <= 0;
                            FlashOn <= '0';
                        elsif Counter = ToCycles(T_FLASH, ClockFrequencyHz) - 1 then
                            FlashOn <= not FlashOn;
                            Counter <= 0;
                        end if;

                end case;
            end if;
        end if;
    end process;

    -- Lamps depend only on the state (Moore machine)
    LAMP_PROC : process(State, FlashOn) is
    begin
        -- Safe values first, each state changes only what it needs
        NorthLamps <= LAMP_RED;
        WestLamps  <= LAMP_RED;
        WalkLamp   <= '0';

        case State is
            when StartNorth => NorthLamps <= LAMP_REDYEL;
            when North      => NorthLamps <= LAMP_GREEN;
            when StopNorth  => NorthLamps <= LAMP_YELLOW;
            when StartWest  => WestLamps  <= LAMP_REDYEL;
            when West       => WestLamps  <= LAMP_GREEN;
            when StopWest   => WestLamps  <= LAMP_YELLOW;
            when Walk       => WalkLamp   <= '1';
            when Night =>
                if FlashOn = '1' then
                    NorthLamps <= LAMP_YELLOW;
                    WestLamps  <= LAMP_YELLOW;
                else
                    NorthLamps <= LAMP_OFF;
                    WestLamps  <= LAMP_OFF;
                end if;
            when others => null;  -- NorthNext, WestNext, WalkClear: all red
        end case;
    end process;

    WaitLamp <= PedWaiting;

end architecture;
