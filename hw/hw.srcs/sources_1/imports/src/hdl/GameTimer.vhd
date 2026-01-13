----------------------------------------------------------------------------------
-- Module Name:    GameTimer - Behavioral
-- Description:
--    Tracks elapsed game time in MM:SS.T format (minutes:seconds.tenths).
--    Outputs individual digits for VGA text overlay display.
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity GameTimer is
    Generic (
        CLK_FREQ_HZ      : integer := 108000000
    );
    Port (
        CLK              : in  std_logic;
        RST              : in  std_logic;

        -- Timer control
        TIMER_ENABLE     : in  std_logic;  -- Count when high, freeze when low

        -- Time outputs (BCD digits for display)
        MINUTES_TENS     : out std_logic_vector(3 downto 0);  -- 0-9
        MINUTES_ONES     : out std_logic_vector(3 downto 0);  -- 0-9
        SECONDS_TENS     : out std_logic_vector(3 downto 0);  -- 0-5
        SECONDS_ONES     : out std_logic_vector(3 downto 0);  -- 0-9
        TENTHS           : out std_logic_vector(3 downto 0)   -- 0-9
    );
end GameTimer;

architecture Behavioral of GameTimer is

    -- Clock divider constants
    constant CLKS_PER_TENTH : integer := CLK_FREQ_HZ / 10;  -- 100ms ticks

    -- Counters
    signal tick_counter : integer range 0 to CLKS_PER_TENTH-1 := 0;
    signal tenths_count : integer range 0 to 9 := 0;
    signal seconds_count : integer range 0 to 59 := 0;
    signal minutes_count : integer range 0 to 99 := 0;

    -- Tick generation
    signal tick_100ms : std_logic := '0';

begin

    -- Clock divider to generate 100ms ticks (10Hz)
    process(CLK)
    begin
        if rising_edge(CLK) then
            if RST = '1' then
                tick_counter <= 0;
                tick_100ms <= '0';

            elsif TIMER_ENABLE = '1' then
                if tick_counter < CLKS_PER_TENTH-1 then
                    tick_counter <= tick_counter + 1;
                    tick_100ms <= '0';
                else
                    tick_counter <= 0;
                    tick_100ms <= '1';
                end if;
            else
                -- Timer frozen
                tick_100ms <= '0';
            end if;
        end if;
    end process;

    -- Timer counter
    process(CLK)
    begin
        if rising_edge(CLK) then
            if RST = '1' or TIMER_ENABLE = '0' then
                -- Reset timer when not enabled
                if RST = '1' then
                    tenths_count <= 0;
                    seconds_count <= 0;
                    minutes_count <= 0;
                end if;

            elsif tick_100ms = '1' then
                -- Increment tenths
                if tenths_count < 9 then
                    tenths_count <= tenths_count + 1;
                else
                    tenths_count <= 0;

                    -- Increment seconds
                    if seconds_count < 59 then
                        seconds_count <= seconds_count + 1;
                    else
                        seconds_count <= 0;

                        -- Increment minutes
                        if minutes_count < 99 then
                            minutes_count <= minutes_count + 1;
                        else
                            -- Max out at 99:59.9
                            minutes_count <= 99;
                            seconds_count <= 59;
                            tenths_count <= 9;
                        end if;
                    end if;
                end if;
            end if;
        end if;
    end process;

    -- Convert to BCD digits for display
    process(CLK)
        variable mins : integer;
        variable secs : integer;
    begin
        if rising_edge(CLK) then
            mins := minutes_count;
            secs := seconds_count;

            -- Minutes
            MINUTES_TENS <= std_logic_vector(to_unsigned(mins / 10, 4));
            MINUTES_ONES <= std_logic_vector(to_unsigned(mins mod 10, 4));

            -- Seconds
            SECONDS_TENS <= std_logic_vector(to_unsigned(secs / 10, 4));
            SECONDS_ONES <= std_logic_vector(to_unsigned(secs mod 10, 4));

            -- Tenths
            TENTHS <= std_logic_vector(to_unsigned(tenths_count, 4));
        end if;
    end process;

end Behavioral;
