----------------------------------------------------------------------------------
-- Module Name:    TiltMazeGame - Behavioral
-- Description:
--    Top-level tilt maze game controller integrating all subsystems:
--    physics, collision detection, rendering, state machine, and timer.
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity TiltMazeGame is
    Port (
        CLK_I            : in  std_logic;
        RST_I            : in  std_logic;

        -- VGA timing inputs
        H_COUNT_I        : in  std_logic_vector(11 downto 0);
        V_COUNT_I        : in  std_logic_vector(11 downto 0);
        VSYNC_I          : in  std_logic;

        -- Accelerometer inputs
        ACCEL_X_I        : in  std_logic_vector(11 downto 0);
        ACCEL_Y_I        : in  std_logic_vector(11 downto 0);

        -- Button input
        BTN_START_I      : in  std_logic;

        -- VGA outputs
        VGA_RED_O        : out std_logic_vector(3 downto 0);
        VGA_GREEN_O      : out std_logic_vector(3 downto 0);
        VGA_BLUE_O       : out std_logic_vector(3 downto 0);

        -- Timer outputs for text overlay
        TIMER_MIN_TENS_O : out std_logic_vector(3 downto 0);
        TIMER_MIN_ONES_O : out std_logic_vector(3 downto 0);
        TIMER_SEC_TENS_O : out std_logic_vector(3 downto 0);
        TIMER_SEC_ONES_O : out std_logic_vector(3 downto 0);
        TIMER_TENTHS_O   : out std_logic_vector(3 downto 0);

        -- Debug outputs
        STATE_IDLE_O     : out std_logic;
        STATE_PLAYING_O  : out std_logic;
        STATE_COMPLETED_O: out std_logic;
        BTN_STABLE_O     : out std_logic;
        BTN_PRESSED_O    : out std_logic;
        BTN_SYNC_O       : out std_logic
    );
end TiltMazeGame;

architecture Behavioral of TiltMazeGame is

    -- Component declarations
    component MazeDefinition is
        Generic (
            MAZE_WIDTH  : integer := 32;
            MAZE_HEIGHT : integer := 24;
            TILE_SIZE   : integer := 32;
            START_X     : integer := 64;
            START_Y     : integer := 64;
            GOAL_X      : integer := 928;
            GOAL_Y      : integer := 672;
            GOAL_RADIUS : integer := 32
        );
        Port (
            CLK         : in  std_logic;
            TILE_X      : in  std_logic_vector(4 downto 0);
            TILE_Y      : in  std_logic_vector(4 downto 0);
            IS_WALL     : out std_logic
        );
    end component;

    component RandomGoalGenerator is
        Generic (
            MIN_X : integer := 200;
            MAX_X : integer := 900;
            MIN_Y : integer := 150;
            MAX_Y : integer := 650;
            START_X : integer := 128;
            START_Y : integer := 64;
            MIN_DISTANCE_FROM_START : integer := 300
        );
        Port (
            CLK : in std_logic;
            RST : in std_logic;
            GENERATE_NEW : in std_logic;
            GOAL_X : out integer range 0 to 1023;
            GOAL_Y : out integer range 0 to 1023;
            GOAL_READY : out std_logic
        );
    end component;

    component BallPhysics is
        Generic (
            TILT_SCALE       : integer := 8;
            FRICTION_SHIFT   : integer := 5;
            MAX_VELOCITY     : integer := 256;
            MIN_X            : integer := 8;
            MAX_X            : integer := 1016;
            MIN_Y            : integer := 8;
            MAX_Y            : integer := 760
        );
        Port (
            CLK              : in  std_logic;
            RST              : in  std_logic;
            PHYSICS_ENABLE   : in  std_logic;
            VSYNC            : in  std_logic;
            ACCEL_X          : in  std_logic_vector(11 downto 0);
            ACCEL_Y          : in  std_logic_vector(11 downto 0);
            COLLISION_X      : in  std_logic;
            COLLISION_Y      : in  std_logic;
            COLLISION_VEL_X  : in  signed(15 downto 0);
            COLLISION_VEL_Y  : in  signed(15 downto 0);
            COLLISION_POS_X  : in  signed(31 downto 0);
            COLLISION_POS_Y  : in  signed(31 downto 0);
            RESET_POSITION   : in  std_logic;
            RESET_POS_X      : in  integer range 0 to 1023;
            RESET_POS_Y      : in  integer range 0 to 1023;
            BALL_X           : out integer range 0 to 1023;
            BALL_Y           : out integer range 0 to 1023;
            BALL_VEL_X       : out signed(15 downto 0);
            BALL_VEL_Y       : out signed(15 downto 0)
        );
    end component;

    component CollisionDetector is
        Generic (
            BALL_RADIUS      : integer := 12;
            GOAL_RADIUS      : integer := 32
        );
        Port (
            CLK              : in  std_logic;
            BALL_X           : in  integer range 0 to 1023;
            BALL_Y           : in  integer range 0 to 1023;
            BALL_VEL_X       : in  signed(15 downto 0);
            BALL_VEL_Y       : in  signed(15 downto 0);
            GOAL_X           : in  integer range 0 to 1023;
            GOAL_Y           : in  integer range 0 to 1023;
            COLLISION_X      : out std_logic;
            COLLISION_Y      : out std_logic;
            COLLISION_VEL_X  : out signed(15 downto 0);
            COLLISION_VEL_Y  : out signed(15 downto 0);
            COLLISION_POS_X  : out signed(31 downto 0);
            COLLISION_POS_Y  : out signed(31 downto 0);
            GOAL_REACHED     : out std_logic
        );
    end component;

    component GameStateMachine is
        Generic (
            CLK_FREQ_HZ      : integer := 108000000;
            DEBOUNCE_MS      : integer := 50
        );
        Port (
            CLK              : in  std_logic;
            RST              : in  std_logic;
            BTN_START_RESET  : in  std_logic;
            GOAL_REACHED     : in  std_logic;
            STATE_IDLE       : out std_logic;
            STATE_PLAYING    : out std_logic;
            STATE_COMPLETED  : out std_logic;
            PHYSICS_ENABLE   : out std_logic;
            TIMER_ENABLE     : out std_logic;
            RESET_POSITION   : out std_logic;
            BTN_STABLE_O     : out std_logic;
            BTN_PRESSED_O    : out std_logic;
            BTN_SYNC_O       : out std_logic
        );
    end component;

    component MazeRenderer is
        Generic (
            BALL_RADIUS      : integer := 12;
            GOAL_RADIUS      : integer := 32;
            START_X          : integer := 128;
            START_Y          : integer := 64;
            START_RADIUS     : integer := 16;
            COLOR_BG         : std_logic_vector(11 downto 0) := x"000";
            COLOR_BALL       : std_logic_vector(11 downto 0) := x"F00";
            COLOR_GOAL       : std_logic_vector(11 downto 0) := x"FF0";
            COLOR_START      : std_logic_vector(11 downto 0) := x"0F0"
        );
        Port (
            CLK              : in  std_logic;
            H_COUNT          : in  std_logic_vector(11 downto 0);
            V_COUNT          : in  std_logic_vector(11 downto 0);
            BALL_X           : in  integer range 0 to 1023;
            BALL_Y           : in  integer range 0 to 1023;
            GOAL_X           : in  integer range 0 to 1023;
            GOAL_Y           : in  integer range 0 to 1023;
            STATE_IDLE       : in  std_logic;
            VGA_RED          : out std_logic_vector(3 downto 0);
            VGA_GREEN        : out std_logic_vector(3 downto 0);
            VGA_BLUE         : out std_logic_vector(3 downto 0)
        );
    end component;

    component GameTimer is
        Generic (
            CLK_FREQ_HZ      : integer := 108000000
        );
        Port (
            CLK              : in  std_logic;
            RST              : in  std_logic;
            TIMER_ENABLE     : in  std_logic;
            MINUTES_TENS     : out std_logic_vector(3 downto 0);
            MINUTES_ONES     : out std_logic_vector(3 downto 0);
            SECONDS_TENS     : out std_logic_vector(3 downto 0);
            SECONDS_ONES     : out std_logic_vector(3 downto 0);
            TENTHS           : out std_logic_vector(3 downto 0)
        );
    end component;

    -- Internal signals
    signal ball_x : integer range 0 to 1023 := 64;
    signal ball_y : integer range 0 to 1023 := 64;
    signal ball_vel_x : signed(15 downto 0) := (others => '0');
    signal ball_vel_y : signed(15 downto 0) := (others => '0');

    signal collision_x : std_logic := '0';
    signal collision_y : std_logic := '0';
    signal collision_vel_x : signed(15 downto 0) := (others => '0');
    signal collision_vel_y : signed(15 downto 0) := (others => '0');
    signal collision_pos_x : signed(31 downto 0) := (others => '0');
    signal collision_pos_y : signed(31 downto 0) := (others => '0');

    signal goal_reached : std_logic := '0';

    signal state_idle : std_logic := '1';
    signal state_playing : std_logic := '0';
    signal state_completed : std_logic := '0';
    signal physics_enable : std_logic := '0';
    signal timer_enable : std_logic := '0';
    signal reset_position : std_logic := '1';

    -- Button debug signals
    signal btn_stable : std_logic := '0';
    signal btn_pressed : std_logic := '0';
    signal btn_sync : std_logic := '0';

    -- Maze query signals
    signal maze_tile_x_physics : std_logic_vector(4 downto 0) := (others => '0');
    signal maze_tile_y_physics : std_logic_vector(4 downto 0) := (others => '0');
    signal maze_tile_x_render : std_logic_vector(4 downto 0) := (others => '0');
    signal maze_tile_y_render : std_logic_vector(4 downto 0) := (others => '0');
    signal maze_tile_x : std_logic_vector(4 downto 0) := (others => '0');
    signal maze_tile_y : std_logic_vector(4 downto 0) := (others => '0');
    signal is_wall : std_logic := '0';

    -- Start/goal positions
    constant START_X : integer := 128;
    constant START_Y : integer := 64;

    -- Dynamic goal position signals (from RandomGoalGenerator)
    signal goal_x : integer range 0 to 1023 := 512;
    signal goal_y : integer range 0 to 1023 := 384;
    signal generate_new_goal : std_logic := '0';
    signal goal_ready : std_logic := '0';

    -- Auto-reset signals
    signal prev_goal_reached : std_logic := '0';
    signal reset_counter : integer range 0 to 15 := 0;
    signal auto_reset_position : std_logic := '0';
    signal timer_rst : std_logic := '0';

begin

    -- Maze query multiplexing (renderer has priority during VGA active period)
    -- DISABLED: No longer needed (maze walls removed)
    -- maze_tile_x <= maze_tile_x_render;
    -- maze_tile_y <= maze_tile_y_render;

    ----------------------------------------------------------------------------------
    -- MazeDefinition - DISABLED (maze walls removed)
    -- To re-enable: uncomment this section and restore maze rendering
    ----------------------------------------------------------------------------------
    -- Inst_MazeDefinition: MazeDefinition
    --     port map (
    --         CLK         => CLK_I,
    --         TILE_X      => maze_tile_x,
    --         TILE_Y      => maze_tile_y,
    --         IS_WALL     => is_wall
    --     );

    -- Drive IS_WALL to '0' since there are no walls
    is_wall <= '0';

    -- Instantiate RandomGoalGenerator
    Inst_RandomGoalGenerator: RandomGoalGenerator
        port map (
            CLK          => CLK_I,
            RST          => RST_I,
            GENERATE_NEW => generate_new_goal,
            GOAL_X       => goal_x,
            GOAL_Y       => goal_y,
            GOAL_READY   => goal_ready
        );

    -- Instantiate BallPhysics
    Inst_BallPhysics: BallPhysics
        generic map (
            TILT_SCALE       => 128,             -- High scaling (with 32x position multiplier)
            FRICTION_SHIFT   => 7,               -- Low friction
            MAX_VELOCITY     => 4096,            -- High max speed
            MIN_X            => 12,              -- Ball radius (12 pixels) for proper boundary
            MAX_X            => 1011,            -- 1024 - 12 - 1 for proper boundary
            MIN_Y            => 12,              -- Ball radius
            MAX_Y            => 755              -- 768 - 12 - 1 for proper boundary
        )
        port map (
            CLK              => CLK_I,
            RST              => RST_I,
            PHYSICS_ENABLE   => '1',                -- Always enabled (no button needed)
            VSYNC            => VSYNC_I,
            ACCEL_X          => ACCEL_X_I,
            ACCEL_Y          => ACCEL_Y_I,
            COLLISION_X      => collision_x,
            COLLISION_Y      => collision_y,
            COLLISION_VEL_X  => collision_vel_x,
            COLLISION_VEL_Y  => collision_vel_y,
            COLLISION_POS_X  => collision_pos_x,
            COLLISION_POS_Y  => collision_pos_y,
            RESET_POSITION   => auto_reset_position, -- Auto-reset when goal reached
            RESET_POS_X      => START_X,
            RESET_POS_Y      => START_Y,
            BALL_X           => ball_x,
            BALL_Y           => ball_y,
            BALL_VEL_X       => ball_vel_x,
            BALL_VEL_Y       => ball_vel_y
        );

    -- Instantiate CollisionDetector
    Inst_CollisionDetector: CollisionDetector
        port map (
            CLK              => CLK_I,
            BALL_X           => ball_x,
            BALL_Y           => ball_y,
            BALL_VEL_X       => ball_vel_x,
            BALL_VEL_Y       => ball_vel_y,
            GOAL_X           => goal_x,          -- Dynamic goal position
            GOAL_Y           => goal_y,          -- Dynamic goal position
            COLLISION_X      => collision_x,
            COLLISION_Y      => collision_y,
            COLLISION_VEL_X  => collision_vel_x,
            COLLISION_VEL_Y  => collision_vel_y,
            COLLISION_POS_X  => collision_pos_x,
            COLLISION_POS_Y  => collision_pos_y,
            GOAL_REACHED     => goal_reached
        );

    -- Instantiate GameStateMachine
    Inst_GameStateMachine: GameStateMachine
        port map (
            CLK              => CLK_I,
            RST              => RST_I,
            BTN_START_RESET  => BTN_START_I,
            GOAL_REACHED     => goal_reached,
            STATE_IDLE       => state_idle,
            STATE_PLAYING    => state_playing,
            STATE_COMPLETED  => state_completed,
            PHYSICS_ENABLE   => physics_enable,
            TIMER_ENABLE     => timer_enable,
            RESET_POSITION   => reset_position,
            BTN_STABLE_O     => btn_stable,
            BTN_PRESSED_O    => btn_pressed,
            BTN_SYNC_O       => btn_sync
        );

    -- Instantiate MazeRenderer
    Inst_MazeRenderer: MazeRenderer
        port map (
            CLK              => CLK_I,
            H_COUNT          => H_COUNT_I,
            V_COUNT          => V_COUNT_I,
            BALL_X           => ball_x,
            BALL_Y           => ball_y,
            GOAL_X           => goal_x,          -- Dynamic goal position
            GOAL_Y           => goal_y,          -- Dynamic goal position
            STATE_IDLE       => '0',             -- Never show start marker (always playing)
            VGA_RED          => VGA_RED_O,
            VGA_GREEN        => VGA_GREEN_O,
            VGA_BLUE         => VGA_BLUE_O
        );

    -- Instantiate GameTimer
    Inst_GameTimer: GameTimer
        port map (
            CLK              => CLK_I,
            RST              => timer_rst,       -- Reset timer on each new goal
            TIMER_ENABLE     => '1',             -- Always counting
            MINUTES_TENS     => TIMER_MIN_TENS_O,
            MINUTES_ONES     => TIMER_MIN_ONES_O,
            SECONDS_TENS     => TIMER_SEC_TENS_O,
            SECONDS_ONES     => TIMER_SEC_ONES_O,
            TENTHS           => TIMER_TENTHS_O
        );

    -- Output game state for debugging
    STATE_IDLE_O <= state_idle;
    STATE_PLAYING_O <= state_playing;
    STATE_COMPLETED_O <= state_completed;
    BTN_STABLE_O <= btn_stable;
    BTN_PRESSED_O <= btn_pressed;
    BTN_SYNC_O <= btn_sync;

    -- Auto-reset and goal regeneration logic
    -- No button needed - automatically resets when ball reaches goal
    process(CLK_I)
    begin
        if rising_edge(CLK_I) then
            if RST_I = '1' then
                -- Power-up: generate initial goal and reset timer
                generate_new_goal <= '1';
                auto_reset_position <= '1';
                timer_rst <= '1';
                reset_counter <= 0;
                prev_goal_reached <= '0';
            else
                -- Detect rising edge of goal_reached
                prev_goal_reached <= goal_reached;

                if goal_reached = '1' and prev_goal_reached = '0' then
                    -- Goal just reached - start reset counter
                    reset_counter <= 1;
                    auto_reset_position <= '0';
                    generate_new_goal <= '0';
                    timer_rst <= '0';
                elsif reset_counter > 0 and reset_counter < 10 then
                    -- Count up (brief pause to show goal reached and time)
                    reset_counter <= reset_counter + 1;
                    auto_reset_position <= '0';
                    generate_new_goal <= '0';
                    timer_rst <= '0';
                elsif reset_counter = 10 then
                    -- Reset ball position, generate new goal, and reset timer
                    reset_counter <= 11;
                    auto_reset_position <= '1';
                    generate_new_goal <= '1';
                    timer_rst <= '1';
                elsif reset_counter = 11 then
                    -- Clear signals after one cycle
                    reset_counter <= 0;
                    auto_reset_position <= '0';
                    generate_new_goal <= '0';
                    timer_rst <= '0';
                else
                    -- Normal operation
                    auto_reset_position <= '0';
                    generate_new_goal <= '0';
                    timer_rst <= '0';
                end if;
            end if;
        end if;
    end process;

end Behavioral;
