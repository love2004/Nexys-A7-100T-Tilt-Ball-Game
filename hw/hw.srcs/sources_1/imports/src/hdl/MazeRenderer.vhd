----------------------------------------------------------------------------------
-- Module Name:    MazeRenderer - Behavioral
-- Description:
--    Renders ball sprite, start/goal markers on VGA display.
--    Synchronized to VGA horizontal and vertical counters.
--    Wall rendering removed - only ball and markers displayed.
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity MazeRenderer is
    Generic (
        -- Rendering parameters
        BALL_RADIUS      : integer := 12;

        -- Goal marker (position now dynamic via ports)
        GOAL_RADIUS      : integer := 32;

        -- Start marker
        START_X          : integer := 128;
        START_Y          : integer := 64;
        START_RADIUS     : integer := 16;

        -- Colors (RGB 4-4-4 format)
        COLOR_BG         : std_logic_vector(11 downto 0) := x"000";  -- Black background
        COLOR_BALL       : std_logic_vector(11 downto 0) := x"F00";  -- Red
        COLOR_GOAL       : std_logic_vector(11 downto 0) := x"FF0";  -- Yellow
        COLOR_START      : std_logic_vector(11 downto 0) := x"0F0"   -- Green
    );
    Port (
        CLK              : in  std_logic;

        -- VGA timing inputs
        H_COUNT          : in  std_logic_vector(11 downto 0);
        V_COUNT          : in  std_logic_vector(11 downto 0);

        -- Ball position
        BALL_X           : in  integer range 0 to 1023;
        BALL_Y           : in  integer range 0 to 1023;

        -- Dynamic goal position inputs
        GOAL_X           : in  integer range 0 to 1023;
        GOAL_Y           : in  integer range 0 to 1023;

        -- Game state
        STATE_IDLE       : in  std_logic;

        -- RGB outputs
        VGA_RED          : out std_logic_vector(3 downto 0);
        VGA_GREEN        : out std_logic_vector(3 downto 0);
        VGA_BLUE         : out std_logic_vector(3 downto 0)
    );
end MazeRenderer;

architecture Behavioral of MazeRenderer is

    -- Current pixel coordinates
    signal pixel_x : integer range 0 to 2047 := 0;
    signal pixel_y : integer range 0 to 2047 := 0;

    -- Drawing flags (pipelined for timing)
    signal draw_ball : std_logic := '0';
    signal draw_goal : std_logic := '0';
    signal draw_start : std_logic := '0';

    -- Final color output
    signal color_out : std_logic_vector(11 downto 0) := x"000";

begin

    -- Convert H_COUNT and V_COUNT to integers
    pixel_x <= to_integer(unsigned(H_COUNT));
    pixel_y <= to_integer(unsigned(V_COUNT));

    -- Drawing logic
    process(CLK)
        variable dx, dy : integer;
        variable dist_sq : integer;
    begin
        if rising_edge(CLK) then
            -- Ball drawing (filled circle)
            dx := pixel_x - BALL_X;
            dy := pixel_y - BALL_Y;
            dist_sq := dx * dx + dy * dy;

            if dist_sq < (BALL_RADIUS * BALL_RADIUS) then
                draw_ball <= '1';
            else
                draw_ball <= '0';
            end if;

            -- Goal marker (filled circle) - uses dynamic GOAL_X, GOAL_Y ports
            dx := pixel_x - GOAL_X;
            dy := pixel_y - GOAL_Y;
            dist_sq := dx * dx + dy * dy;

            if dist_sq < (GOAL_RADIUS * GOAL_RADIUS) then
                draw_goal <= '1';
            else
                draw_goal <= '0';
            end if;

            -- Start marker (outline circle, only in IDLE state)
            if STATE_IDLE = '1' then
                dx := pixel_x - START_X;
                dy := pixel_y - START_Y;
                dist_sq := dx * dx + dy * dy;

                -- Draw outline (ring between radius-2 and radius)
                if dist_sq < (START_RADIUS * START_RADIUS) and
                   dist_sq >= ((START_RADIUS - 2) * (START_RADIUS - 2)) then
                    draw_start <= '1';
                else
                    draw_start <= '0';
                end if;
            else
                draw_start <= '0';
            end if;

            -- Color priority (ball > start > goal > background)
            -- Wall rendering removed
            if draw_ball = '1' then
                color_out <= COLOR_BALL;
            elsif draw_start = '1' then
                color_out <= COLOR_START;
            elsif draw_goal = '1' then
                color_out <= COLOR_GOAL;
            else
                color_out <= COLOR_BG;
            end if;

        end if;
    end process;

    -- Output RGB components
    VGA_RED   <= color_out(11 downto 8);
    VGA_GREEN <= color_out(7 downto 4);
    VGA_BLUE  <= color_out(3 downto 0);

end Behavioral;
