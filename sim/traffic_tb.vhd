library ieee;
use ieee.std_logic_1164.all;

use work.traffic_pkg.all;

entity traffic_tb is
end entity;

architecture sim of traffic_tb is

    -- 100 Hz instead of MHz, otherwise a few minutes would take forever
    constant ClockFrequencyHz : integer := 100;
    constant ClockPeriod      : time    := 1000 ms / ClockFrequencyHz;

    signal Clk       : std_logic := '1';
    signal nRst      : std_logic := '0';
    signal ButtonPin : std_logic := '0';
    signal NightPin  : std_logic := '0';

    signal NorthLamps, WestLamps : t_Lamps;
    signal WalkLamp, WaitLamp    : std_logic;

    -- Everything a person on the street can see, in one vector
    signal Seen : std_logic_vector(6 downto 0);

    signal CaseNo  : integer := 0;       -- add this to the wave window
    signal SimDone : boolean := false;

    constant ALL_RED : std_logic_vector(6 downto 0) := LAMP_RED & LAMP_RED & '0';

begin

    i_Dut : entity work.traffic_top(structure)
        generic map (ClockFrequencyHz => ClockFrequencyHz)
        port map (
            Clk => Clk, nRst => nRst,
            ButtonPin => ButtonPin, NightPin => NightPin,
            NorthLamps => NorthLamps, WestLamps => WestLamps,
            WalkLamp => WalkLamp, WaitLamp => WaitLamp);

    Clk  <= not Clk after ClockPeriod / 2 when not SimDone else '0';
    Seen <= NorthLamps & WestLamps & WalkLamp;

    -- Safety rules, checked on every clock edge for the whole simulation
    SAFETY_PROC : process(Clk) is
        variable NorthMoves, WestMoves : boolean;
    begin
        if rising_edge(Clk) then
            -- "moves" = red is not lit. Flashing yellow / dark is night mode.
            NorthMoves := NorthLamps(2) = '0';
            WestMoves  := WestLamps(2) = '0';

            assert not (NorthLamps = LAMP_GREEN and WestMoves)
                report "UNSAFE: north is green but west is not red" severity error;
            assert not (WestLamps = LAMP_GREEN and NorthMoves)
                report "UNSAFE: west is green but north is not red" severity error;
            assert not (WalkLamp = '1' and (NorthMoves or WestMoves))
                report "UNSAFE: walk lamp is on while cars can move" severity error;
        end if;
    end process;

    STIMULI_PROC : process is

        -- Check what is lit now, and that it stays lit for exactly Seconds
        procedure Expect(Name    : string;
                         N, W    : t_Lamps;
                         WalkOn  : std_logic;
                         Seconds : integer) is
            constant Start : time := now;
        begin
            assert Seen = N & W & WalkOn
                report Name & ": wrong lamps" severity error;
            wait on Seen for (Seconds + 1) * 1 sec;
            assert now - Start = Seconds * 1 sec
                report Name & ": wrong length " & time'image(now - Start)
                severity error;
            report Name & " lasted " & integer'image((now - Start) / 1 ms) & " ms";
        end procedure;

        procedure ExpectNorthHalf is
        begin
            Expect("North red+yellow", LAMP_REDYEL, LAMP_RED, '0', 5);
            Expect("North green",      LAMP_GREEN,  LAMP_RED, '0', 60);
            Expect("North yellow",     LAMP_YELLOW, LAMP_RED, '0', 5);
        end procedure;

        procedure ExpectWestHalf is
        begin
            Expect("All red",         LAMP_RED, LAMP_RED,    '0', 5);
            Expect("West red+yellow", LAMP_RED, LAMP_REDYEL, '0', 5);
            Expect("West green",      LAMP_RED, LAMP_GREEN,  '0', 60);
            Expect("West yellow",     LAMP_RED, LAMP_YELLOW, '0', 5);
        end procedure;

        procedure PressButton is
        begin
            ButtonPin <= '1';
            wait for 200 ms;
            ButtonPin <= '0';
        end procedure;

        variable PressTime : time;

    begin
        -------------------------------------------------------------
        CaseNo <= 1;  report "CASE 1: reset, then one normal cycle";
        wait until rising_edge(Clk);
        wait until rising_edge(Clk);
        assert Seen = ALL_RED report "Reset must give all red" severity error;
        nRst <= '1';
        Expect("All red", LAMP_RED, LAMP_RED, '0', 5);
        ExpectNorthHalf;
        ExpectWestHalf;

        -------------------------------------------------------------
        CaseNo <= 2;  report "CASE 2: button pressed during north green";
        Expect("All red", LAMP_RED, LAMP_RED, '0', 5);
        wait until NorthLamps = LAMP_GREEN;
        wait for 20 sec;
        PressTime := now;
        PressButton;
        assert WaitLamp = '1' report "Press was not remembered" severity error;
        assert NorthLamps = LAMP_GREEN
            report "The press must not cut the green" severity error;
        wait until WestLamps = LAMP_YELLOW;
        wait until Seen = ALL_RED;
        Expect("All red", LAMP_RED, LAMP_RED, '0', 5);
        report "Pedestrian waited "
            & integer'image((now - PressTime) / 1 sec) & " s";
        Expect("Walk",       LAMP_RED, LAMP_RED, '1', 10);
        assert WaitLamp = '0' report "Wait lamp is stuck" severity error;
        Expect("Walk clear", LAMP_RED, LAMP_RED, '0', 5);

        -------------------------------------------------------------
        CaseNo <= 3;  report "CASE 3: night mode";
        wait until NorthLamps = LAMP_GREEN;
        NightPin <= '1';                -- must finish the cycle first
        wait until NorthLamps = LAMP_YELLOW;
        wait until Seen = ALL_RED;
        ExpectWestHalf;
        Expect("All red",   LAMP_RED,    LAMP_RED,    '0', 5);
        Expect("Flash off", LAMP_OFF,    LAMP_OFF,    '0', 1);
        Expect("Flash on",  LAMP_YELLOW, LAMP_YELLOW, '0', 1);
        Expect("Flash off", LAMP_OFF,    LAMP_OFF,    '0', 1);
        Expect("Flash on",  LAMP_YELLOW, LAMP_YELLOW, '0', 1);

        -------------------------------------------------------------
        CaseNo <= 4;  report "CASE 4: button pressed at night";
        wait for 3300 ms;
        PressTime := now;
        PressButton;
        assert Seen = ALL_RED
            report "Night press must stop the cars" severity error;
        wait until Seen(0) = '1';       -- Seen, not WalkLamp: it is one delta later
        report "Pedestrian waited "
            & integer'image((now - PressTime) / 1 ms) & " ms";
        Expect("Walk",       LAMP_RED, LAMP_RED, '1', 10);
        Expect("Walk clear", LAMP_RED, LAMP_RED, '0', 5);
        Expect("Flash off",  LAMP_OFF, LAMP_OFF, '0', 1);
        wait for 5 sec;
        NightPin <= '0';                -- morning
        wait until Seen = ALL_RED;
        Expect("All red",    LAMP_RED, LAMP_RED, '0', 5);

        -------------------------------------------------------------
        CaseNo <= 5;  report "CASE 5: reset in the middle of green";
        wait until NorthLamps = LAMP_GREEN;
        wait for 12 sec;
        PressButton;
        wait until rising_edge(Clk);
        nRst <= '0';
        wait until rising_edge(Clk);
        wait until rising_edge(Clk);
        assert Seen = ALL_RED report "Reset must give all red" severity error;
        assert WaitLamp = '0' report "Reset must forget the press" severity error;
        nRst <= '1';
        Expect("All red", LAMP_RED, LAMP_RED, '0', 5);
        ExpectNorthHalf;

        report "ALL CASES FINISHED at " & integer'image(now / 1 sec) & " s";
        SimDone <= true;
        wait;
    end process;

end architecture;
