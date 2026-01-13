----------------------------------------------------------------------------------
-- Module Name:    BallPhysics - Behavioral
-- Description:
--    Implements ball physics simulation for tilt maze game.
--    Converts accelerometer tilt to ball acceleration, integrates velocity with
--    friction, and updates position using fixed-point arithmetic (16.16 format).
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity BallPhysics is
    Generic (
        -- Tunable parameters
        TILT_SCALE       : integer := 16;     -- Accelerometer sensitivity multiplier (increased)
        FRICTION_SHIFT   : integer := 6;      -- Friction strength (vel >> N)
        MAX_VELOCITY     : integer := 512;    -- Maximum velocity (pixels/frame in 16.16 format)

        -- Playable area bounds (pixels)
        MIN_X            : integer := 8;
        MAX_X            : integer := 1016;
        MIN_Y            : integer := 8;
        MAX_Y            : integer := 760
    );
    Port (
        CLK              : in  std_logic;
        RST              : in  std_logic;

        -- Physics enable (from game state)
        PHYSICS_ENABLE   : in  std_logic;

        -- VGA vsync for 60Hz updates
        VSYNC            : in  std_logic;

        -- Accelerometer inputs (12-bit signed)
        ACCEL_X          : in  std_logic_vector(11 downto 0);
        ACCEL_Y          : in  std_logic_vector(11 downto 0);

        -- Collision feedback (from CollisionDetector)
        COLLISION_X      : in  std_logic;  -- X-axis collision detected
        COLLISION_Y      : in  std_logic;  -- Y-axis collision detected
        COLLISION_VEL_X  : in  signed(15 downto 0);  -- Corrected velocity X
        COLLISION_VEL_Y  : in  signed(15 downto 0);  -- Corrected velocity Y
        COLLISION_POS_X  : in  signed(31 downto 0);  -- Corrected position X
        COLLISION_POS_Y  : in  signed(31 downto 0);  -- Corrected position Y

        -- Reset position (from game state)
        RESET_POSITION   : in  std_logic;
        RESET_POS_X      : in  integer range 0 to 1023;
        RESET_POS_Y      : in  integer range 0 to 1023;

        -- Ball state outputs
        BALL_X           : out integer range 0 to 1023;  -- Pixel position
        BALL_Y           : out integer range 0 to 1023;
        BALL_VEL_X       : out signed(15 downto 0);      -- Velocity for collision detection
        BALL_VEL_Y       : out signed(15 downto 0)
    );
end BallPhysics;

architecture Behavioral of BallPhysics is

    -- Fixed-point positions (16.16 format: upper 16 bits = integer pixels, lower 16 bits = fraction)
    -- Initialize to start position (128, 64) in 16.16 format
    signal pos_x_fp : signed(31 downto 0) := to_signed(128 * 65536, 32);
    signal pos_y_fp : signed(31 downto 0) := to_signed(64 * 65536, 32);

    -- Velocities (signed 16-bit, same units as fractional part of position)
    signal vel_x : signed(15 downto 0) := (others => '0');
    signal vel_y : signed(15 downto 0) := (others => '0');

    -- Zero-point calibration
    signal accel_zero_x : signed(11 downto 0) := (others => '0');
    signal accel_zero_y : signed(11 downto 0) := (others => '0');
    signal calibration_counter : integer range 0 to 32 := 0;
    signal calibration_sum_x : signed(16 downto 0) := (others => '0');
    signal calibration_sum_y : signed(16 downto 0) := (others => '0');
    signal calibration_done : std_logic := '0';

    -- Vsync edge detection
    signal vsync_prev : std_logic := '0';
    signal vsync_pulse : std_logic := '0';

begin

    -- Output integer pixel positions (upper 16 bits of fixed-point)
    -- Clamp to valid range to prevent teleporting
    process(pos_x_fp, pos_y_fp)
        variable temp_x : integer;
        variable temp_y : integer;
    begin
        temp_x := to_integer(pos_x_fp(31 downto 16));
        temp_y := to_integer(pos_y_fp(31 downto 16));

        -- Clamp X to valid range
        if temp_x < 0 then
            BALL_X <= 0;
        elsif temp_x > 1023 then
            BALL_X <= 1023;
        else
            BALL_X <= temp_x;
        end if;

        -- Clamp Y to valid range
        if temp_y < 0 then
            BALL_Y <= 0;
        elsif temp_y > 1023 then
            BALL_Y <= 1023;
        else
            BALL_Y <= temp_y;
        end if;
    end process;

    -- Output velocities
    BALL_VEL_X <= vel_x;
    BALL_VEL_Y <= vel_y;

    -- Vsync edge detector (rising edge)
    vsync_pulse <= '1' when (vsync_prev = '0' and VSYNC = '1') else '0';

    -- Main physics process
    process(CLK)
        variable accel_x_corrected : signed(11 downto 0);
        variable accel_y_corrected : signed(11 downto 0);
        variable accel_x_scaled : signed(15 downto 0);
        variable accel_y_scaled : signed(15 downto 0);
        variable friction_x : signed(15 downto 0);
        variable friction_y : signed(15 downto 0);
        variable new_vel_x : signed(16 downto 0);  -- Extra bit for overflow detection
        variable new_vel_y : signed(16 downto 0);
        variable new_pos_x : signed(31 downto 0);
        variable new_pos_y : signed(31 downto 0);
    begin
        if rising_edge(CLK) then
            vsync_prev <= VSYNC;

            if RST = '1' then
                pos_x_fp <= to_signed(128 * 65536, 32);  -- Reset to start position
                pos_y_fp <= to_signed(64 * 65536, 32);
                vel_x <= (others => '0');
                vel_y <= (others => '0');
                accel_zero_x <= (others => '0');
                accel_zero_y <= (others => '0');
                calibration_counter <= 0;
                calibration_sum_x <= (others => '0');
                calibration_sum_y <= (others => '0');
                calibration_done <= '0';

            else
                -- Zero-point calibration (first 32 samples)
                if calibration_done = '0' then
                    if calibration_counter < 32 then
                        calibration_sum_x <= calibration_sum_x + signed(ACCEL_X);
                        calibration_sum_y <= calibration_sum_y + signed(ACCEL_Y);
                        calibration_counter <= calibration_counter + 1;
                    else
                        accel_zero_x <= calibration_sum_x(16 downto 5);  -- Divide by 32
                        accel_zero_y <= calibration_sum_y(16 downto 5);
                        calibration_done <= '1';
                    end if;
                end if;

                -- Handle position reset
                if RESET_POSITION = '1' then
                    pos_x_fp <= to_signed(RESET_POS_X * 65536, 32);  -- Convert to 16.16 fixed-point
                    pos_y_fp <= to_signed(RESET_POS_Y * 65536, 32);
                    vel_x <= (others => '0');
                    vel_y <= (others => '0');

                -- Physics update on vsync (60Hz)
                elsif vsync_pulse = '1' and PHYSICS_ENABLE = '1' and calibration_done = '1' then

                    -- Apply collision corrections if detected
                    if COLLISION_X = '1' then
                        vel_x <= COLLISION_VEL_X;
                        pos_x_fp <= COLLISION_POS_X;
                    end if;

                    if COLLISION_Y = '1' then
                        vel_y <= COLLISION_VEL_Y;
                        pos_y_fp <= COLLISION_POS_Y;
                    end if;

                    -- If no collision, perform normal physics update
                    if COLLISION_X = '0' and COLLISION_Y = '0' then

                        -- 1. Tilt to acceleration conversion
                        accel_x_corrected := signed(ACCEL_X) - accel_zero_x;
                        accel_y_corrected := signed(ACCEL_Y) - accel_zero_y;

                        accel_x_scaled := resize(accel_x_corrected * TILT_SCALE, 16);
                        accel_y_scaled := resize(accel_y_corrected * TILT_SCALE, 16);

                        -- 2. Friction calculation (velocity >> FRICTION_SHIFT)
                        friction_x := shift_right(vel_x, FRICTION_SHIFT);
                        friction_y := shift_right(vel_y, FRICTION_SHIFT);

                        -- 3. Velocity update: vel = vel + accel - friction
                        new_vel_x := resize(vel_x, 17) + resize(accel_x_scaled, 17) - resize(friction_x, 17);
                        new_vel_y := resize(vel_y, 17) + resize(accel_y_scaled, 17) - resize(friction_y, 17);

                        -- 4. Velocity clamping
                        if new_vel_x > MAX_VELOCITY then
                            vel_x <= to_signed(MAX_VELOCITY, 16);
                        elsif new_vel_x < -MAX_VELOCITY then
                            vel_x <= to_signed(-MAX_VELOCITY, 16);
                        else
                            vel_x <= new_vel_x(15 downto 0);
                        end if;

                        if new_vel_y > MAX_VELOCITY then
                            vel_y <= to_signed(MAX_VELOCITY, 16);
                        elsif new_vel_y < -MAX_VELOCITY then
                            vel_y <= to_signed(-MAX_VELOCITY, 16);
                        else
                            vel_y <= new_vel_y(15 downto 0);
                        end if;

                        -- 5. Position update: pos = pos + vel (shift left for faster movement)
                        -- Shift left by 5 bits = multiply by 32 for faster ball movement
                        new_pos_x := pos_x_fp + shift_left(resize(vel_x, 32), 5);
                        new_pos_y := pos_y_fp + shift_left(resize(vel_y, 32), 5);

                        -- 6. Boundary clamping (convert bounds to fixed-point)
                        -- Extract integer pixel position from fixed-point for comparison
                        if to_integer(new_pos_x(31 downto 16)) < MIN_X then
                            pos_x_fp <= to_signed(MIN_X * 65536, 32);
                            vel_x <= (others => '0');
                        elsif to_integer(new_pos_x(31 downto 16)) > MAX_X then
                            pos_x_fp <= to_signed(MAX_X * 65536, 32);
                            vel_x <= (others => '0');
                        else
                            pos_x_fp <= new_pos_x;
                        end if;

                        if to_integer(new_pos_y(31 downto 16)) < MIN_Y then
                            pos_y_fp <= to_signed(MIN_Y * 65536, 32);
                            vel_y <= (others => '0');
                        elsif to_integer(new_pos_y(31 downto 16)) > MAX_Y then
                            pos_y_fp <= to_signed(MAX_Y * 65536, 32);
                            vel_y <= (others => '0');
                        else
                            pos_y_fp <= new_pos_y;
                        end if;

                    end if;  -- No collision
                end if;  -- vsync and physics enabled
            end if;  -- not reset
        end if;  -- rising edge
    end process;

end Behavioral;
