----------------------------------------------------------------------------------
-- Module Name:    CollisionDetector - Behavioral
-- Description:
--    Detects when the ball reaches the goal zone.
--    Wall collision detection removed - ball only collides with screen boundaries
--    which are handled by BallPhysics module.
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity CollisionDetector is
    Generic (
        BALL_RADIUS      : integer := 12;     -- Ball radius in pixels
        GOAL_RADIUS      : integer := 32      -- Goal detection radius in pixels
    );
    Port (
        CLK              : in  std_logic;

        -- Ball state inputs
        BALL_X           : in  integer range 0 to 1023;
        BALL_Y           : in  integer range 0 to 1023;
        BALL_VEL_X       : in  signed(15 downto 0);
        BALL_VEL_Y       : in  signed(15 downto 0);

        -- Dynamic goal position inputs
        GOAL_X           : in  integer range 0 to 1023;
        GOAL_Y           : in  integer range 0 to 1023;

        -- Collision outputs (to BallPhysics)
        -- Note: All collision outputs indicate "no collision" since wall
        -- collision is removed. BallPhysics handles boundary collision.
        COLLISION_X      : out std_logic;
        COLLISION_Y      : out std_logic;
        COLLISION_VEL_X  : out signed(15 downto 0);
        COLLISION_VEL_Y  : out signed(15 downto 0);
        COLLISION_POS_X  : out signed(31 downto 0);
        COLLISION_POS_Y  : out signed(31 downto 0);

        -- Goal detection
        GOAL_REACHED     : out std_logic
    );
end CollisionDetector;

architecture Behavioral of CollisionDetector is

begin

    -- Goal detection (distance check)
    -- Checks if ball center is within GOAL_RADIUS of goal center
    process(CLK)
        variable dx : integer;
        variable dy : integer;
        variable dist_sq : integer;
    begin
        if rising_edge(CLK) then
            -- Calculate distance from ball to goal
            dx := BALL_X - GOAL_X;
            dy := BALL_Y - GOAL_Y;
            dist_sq := dx * dx + dy * dy;

            -- Check if within goal radius
            if dist_sq < (GOAL_RADIUS * GOAL_RADIUS) then
                GOAL_REACHED <= '1';
            else
                GOAL_REACHED <= '0';
            end if;
        end if;
    end process;

    -- No wall collisions - all outputs indicate "no collision"
    -- BallPhysics module handles boundary collision internally
    COLLISION_X <= '0';
    COLLISION_Y <= '0';
    COLLISION_VEL_X <= BALL_VEL_X;
    COLLISION_VEL_Y <= BALL_VEL_Y;
    COLLISION_POS_X <= to_signed(BALL_X * 65536, 32);  -- Convert to fixed-point
    COLLISION_POS_Y <= to_signed(BALL_Y * 65536, 32);

end Behavioral;
