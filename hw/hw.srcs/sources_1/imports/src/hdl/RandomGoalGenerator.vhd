----------------------------------------------------------------------------------
-- Module Name:    RandomGoalGenerator - Behavioral
-- Description:
--    Generates random goal positions using LFSR (Linear Feedback Shift Register)
--    for pseudo-random number generation. Validates positions to ensure they are
--    within bounds and not too close to the start position.
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity RandomGoalGenerator is
    Generic (
        -- Goal position boundaries
        MIN_X : integer := 200;      -- Minimum X coordinate (away from left edge)
        MAX_X : integer := 900;      -- Maximum X coordinate (away from right edge)
        MIN_Y : integer := 150;      -- Minimum Y coordinate (away from top edge)
        MAX_Y : integer := 650;      -- Maximum Y coordinate (away from bottom edge)

        -- Start position (to avoid placing goal too close)
        START_X : integer := 128;
        START_Y : integer := 64;

        -- Minimum distance from start position (ensures reachable challenge)
        MIN_DISTANCE_FROM_START : integer := 300
    );
    Port (
        CLK : in std_logic;
        RST : in std_logic;

        -- Control signals
        GENERATE_NEW : in std_logic;     -- Pulse to generate new position

        -- Goal position outputs
        GOAL_X : out integer range 0 to 1023 := 512;
        GOAL_Y : out integer range 0 to 1023 := 384;
        GOAL_READY : out std_logic := '0'
    );
end RandomGoalGenerator;

architecture Behavioral of RandomGoalGenerator is

    -- State machine
    type gen_state is (IDLE, GENERATING, READY);
    signal state : gen_state := IDLE;

    -- LFSR for X coordinate (16-bit)
    -- Polynomial: x^16 + x^15 + x^13 + x^4 + 1 (maximal-length)
    signal lfsr_x : std_logic_vector(15 downto 0) := x"ACE1";  -- Non-zero seed

    -- LFSR for Y coordinate (16-bit)
    -- Different polynomial and seed for better independence
    signal lfsr_y : std_logic_vector(15 downto 0) := x"B5A7";  -- Non-zero seed

    -- Candidate position
    signal candidate_x : integer range 0 to 1023 := 512;
    signal candidate_y : integer range 0 to 1023 := 384;

    -- Attempt counter (to avoid infinite loops if constraints are too strict)
    signal attempt_counter : integer range 0 to 31 := 0;
    constant MAX_ATTEMPTS : integer := 16;

    -- Registered outputs
    signal goal_x_reg : integer range 0 to 1023 := 512;
    signal goal_y_reg : integer range 0 to 1023 := 384;

    -- Function to advance LFSR with maximal-length polynomial
    function advance_lfsr_x(lfsr : std_logic_vector(15 downto 0)) return std_logic_vector is
        variable feedback : std_logic;
    begin
        -- Polynomial: x^16 + x^15 + x^13 + x^4 + 1
        -- Feedback taps: bits 15, 14, 12, 3
        feedback := lfsr(15) xor lfsr(14) xor lfsr(12) xor lfsr(3);
        return feedback & lfsr(15 downto 1);  -- Shift right and insert feedback
    end function;

    function advance_lfsr_y(lfsr : std_logic_vector(15 downto 0)) return std_logic_vector is
        variable feedback : std_logic;
    begin
        -- Different polynomial for Y: x^16 + x^14 + x^13 + x^11 + 1
        -- Feedback taps: bits 15, 13, 12, 10
        feedback := lfsr(15) xor lfsr(13) xor lfsr(12) xor lfsr(10);
        return feedback & lfsr(15 downto 1);
    end function;

begin

    -- Output assignment
    GOAL_X <= goal_x_reg;
    GOAL_Y <= goal_y_reg;

    -- Random position generation process
    process(CLK)
        variable dx : integer;
        variable dy : integer;
        variable dist_sq : integer;
        variable lfsr_x_int : integer;
        variable lfsr_y_int : integer;
    begin
        if rising_edge(CLK) then
            if RST = '1' then
                state <= IDLE;
                attempt_counter <= 0;
                lfsr_x <= x"ACE1";  -- Reset to seed
                lfsr_y <= x"B5A7";  -- Reset to seed
                goal_x_reg <= 512;  -- Default position (center-right)
                goal_y_reg <= 384;  -- Default position (center)
                GOAL_READY <= '0';

            else
                case state is
                    when IDLE =>
                        GOAL_READY <= '0';
                        if GENERATE_NEW = '1' then
                            state <= GENERATING;
                            attempt_counter <= 0;
                        end if;

                    when GENERATING =>
                        -- Advance both LFSRs
                        lfsr_x <= advance_lfsr_x(lfsr_x);
                        lfsr_y <= advance_lfsr_y(lfsr_y);

                        -- Convert LFSR values to integers
                        lfsr_x_int := to_integer(unsigned(lfsr_x));
                        lfsr_y_int := to_integer(unsigned(lfsr_y));

                        -- Map to valid range using modulo
                        candidate_x <= MIN_X + (lfsr_x_int mod (MAX_X - MIN_X + 1));
                        candidate_y <= MIN_Y + (lfsr_y_int mod (MAX_Y - MIN_Y + 1));

                        -- Check distance from start position
                        dx := candidate_x - START_X;
                        dy := candidate_y - START_Y;
                        dist_sq := dx * dx + dy * dy;

                        -- Validate position
                        if dist_sq > (MIN_DISTANCE_FROM_START * MIN_DISTANCE_FROM_START) then
                            -- Valid position found
                            goal_x_reg <= candidate_x;
                            goal_y_reg <= candidate_y;
                            state <= READY;
                        elsif attempt_counter >= MAX_ATTEMPTS then
                            -- Fallback: use predetermined far position after max attempts
                            goal_x_reg <= 900;
                            goal_y_reg <= 600;
                            state <= READY;
                        else
                            -- Try again
                            attempt_counter <= attempt_counter + 1;
                        end if;

                    when READY =>
                        GOAL_READY <= '1';
                        if GENERATE_NEW = '0' then
                            -- Wait for GENERATE_NEW to go low before returning to IDLE
                            state <= IDLE;
                        end if;

                end case;
            end if;
        end if;
    end process;

end Behavioral;
