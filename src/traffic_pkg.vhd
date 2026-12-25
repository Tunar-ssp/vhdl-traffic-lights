library ieee;
use ieee.std_logic_1164.all;

-- Things that the design and the testbench both need.
package traffic_pkg is

    -- Bit order is the same as on a real pole, top to bottom: Red, Yellow, Green
    subtype t_Lamps is std_logic_vector(2 downto 0);

    constant LAMP_OFF    : t_Lamps := "000";
    constant LAMP_RED    : t_Lamps := "100";
    constant LAMP_REDYEL : t_Lamps := "110";
    constant LAMP_YELLOW : t_Lamps := "010";
    constant LAMP_GREEN  : t_Lamps := "001";

    -- Phase lengths in seconds
    constant T_SHORT : integer := 5;   -- all red, red+yellow, yellow
    constant T_GREEN : integer := 60;
    constant T_WALK  : integer := 10;
    constant T_FLASH : integer := 1;   -- night mode, on time = off time

    function ToCycles(Seconds : integer; ClockHz : integer) return integer;

end package;

package body traffic_pkg is

    function ToCycles(Seconds : integer; ClockHz : integer) return integer is
    begin
        return Seconds * ClockHz;
    end function;

end package body;
