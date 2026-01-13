----------------------------------------------------------------------------------
-- Module Name:    GameStateMachine - Behavioral
-- Description:
--    Implements 3-state FSM (IDLE, PLAYING, COMPLETED) for tilt maze game.
--    Handles button debouncing and state-dependent enable signals.
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity GameStateMachine is
    Generic (
        CLK_FREQ_HZ      : integer := 108000000;
        DEBOUNCE_MS      : integer := 5  -- Button debounce period in milliseconds
    );
    Port (
        CLK              : in  std_logic;
        RST              : in  std_logic;

        -- Button input
        BTN_START_RESET  : in  std_logic;  -- Center button (btnc_i)

        -- Goal reached signal (from collision detector)
        GOAL_REACHED     : in  std_logic;

        -- State outputs
        STATE_IDLE       : out std_logic;
        STATE_PLAYING    : out std_logic;
        STATE_COMPLETED  : out std_logic;

        -- Control signals
        PHYSICS_ENABLE   : out std_logic;
        TIMER_ENABLE     : out std_logic;
        RESET_POSITION   : out std_logic;

        -- Debug outputs
        BTN_STABLE_O     : out std_logic;
        BTN_PRESSED_O    : out std_logic;
        BTN_SYNC_O       : out std_logic
    );
end GameStateMachine;

architecture Behavioral of GameStateMachine is

    -- State type
    type game_state is (IDLE, PLAYING, COMPLETED);
    signal state : game_state := IDLE;

    -- Button debouncer
    constant DEBOUNCE_CYCLES : integer := (CLK_FREQ_HZ / 1000) * DEBOUNCE_MS;
    signal btn_stable : std_logic := '0';
    signal btn_prev : std_logic := '0';
    signal btn_pressed : std_logic := '0';  -- Single-cycle pulse on stable press
    signal debounce_counter : integer range 0 to DEBOUNCE_CYCLES-1 := 0;
    signal btn_sync1 : std_logic := '0';
    signal btn_sync2 : std_logic := '0';

begin

    -- Output state indicators
    STATE_IDLE      <= '1' when state = IDLE      else '0';
    STATE_PLAYING   <= '1' when state = PLAYING   else '0';
    STATE_COMPLETED <= '1' when state = COMPLETED else '0';

    -- State-dependent control signals
    PHYSICS_ENABLE  <= '1' when state = PLAYING   else '0';
    TIMER_ENABLE    <= '1' when state = PLAYING   else '0';
    RESET_POSITION  <= '1' when state = IDLE      else '0';

    -- Button synchronizer and debouncer
    process(CLK)
    begin
        if rising_edge(CLK) then
            if RST = '1' then
                btn_sync1 <= '0';
                btn_sync2 <= '0';
                btn_stable <= '0';
                btn_prev <= '0';
                btn_pressed <= '0';
                debounce_counter <= 0;

            else
                -- Two-stage synchronizer to avoid metastability
                btn_sync1 <= BTN_START_RESET;
                btn_sync2 <= btn_sync1;

                -- Debouncer
                if btn_sync2 /= btn_stable then
                    -- Button state changing, restart debounce timer
                    debounce_counter <= 0;
                elsif debounce_counter < DEBOUNCE_CYCLES-1 then
                    -- Counting debounce period
                    debounce_counter <= debounce_counter + 1;
                else
                    -- Debounce period elapsed, update stable state
                    btn_stable <= btn_sync2;
                end if;

                -- Edge detector for button press (rising edge of stable signal)
                btn_prev <= btn_stable;
                if btn_stable = '1' and btn_prev = '0' then
                    btn_pressed <= '1';
                else
                    btn_pressed <= '0';
                end if;

            end if;
        end if;
    end process;

    -- State machine
    process(CLK)
    begin
        if rising_edge(CLK) then
            if RST = '1' then
                state <= IDLE;

            else
                case state is
                    when IDLE =>
                        if btn_pressed = '1' then
                            state <= PLAYING;
                        end if;

                    when PLAYING =>
                        if GOAL_REACHED = '1' then
                            state <= COMPLETED;
                        end if;

                    when COMPLETED =>
                        if btn_pressed = '1' then
                            state <= IDLE;
                        end if;

                end case;
            end if;
        end if;
    end process;

    -- Debug outputs
    BTN_STABLE_O <= btn_stable;
    BTN_PRESSED_O <= btn_pressed;
    BTN_SYNC_O <= btn_sync2;

end Behavioral;
