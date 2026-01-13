----------------------------------------------------------------------------------
-- Module Name:    MazeDefinition - Behavioral
-- Description:
--    Defines the maze layout as a 32x24 tile ROM for the tilt maze game.
--    Each tile is 32x32 pixels, covering a 1024x768 playable area.
--    '1' = wall tile, '0' = empty space
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity MazeDefinition is
    Generic (
        -- Maze dimensions (tiles)
        MAZE_WIDTH  : integer := 32;
        MAZE_HEIGHT : integer := 24;

        -- Tile size in pixels
        TILE_SIZE   : integer := 32;

        -- Start position (pixel coordinates)
        START_X     : integer := 128;  -- Tile (4, 2)
        START_Y     : integer := 64;

        -- Goal position (pixel coordinates)
        GOAL_X      : integer := 928;  -- Tile (29, 21)
        GOAL_Y      : integer := 672;
        GOAL_RADIUS : integer := 32    -- Goal detection radius
    );
    Port (
        CLK         : in  std_logic;
        -- Tile coordinate input (0-31, 0-23)
        TILE_X      : in  std_logic_vector(4 downto 0);
        TILE_Y      : in  std_logic_vector(4 downto 0);
        -- Wall query output
        IS_WALL     : out std_logic
    );
end MazeDefinition;

architecture Behavioral of MazeDefinition is

    -- Maze layout type: 32x24 array of bits
    type maze_row is array (0 to 31) of std_logic;
    type maze_map is array (0 to 23) of maze_row;

    -- Maze definition: '1' = wall, '0' = empty
    -- Border walls on all edges, simple maze with path from start to goal
    constant MAZE : maze_map := (
        -- Row 0: Top border (all walls)
        "11111111111111111111111111111111",

        -- Row 1
        "10000000000000000000000000000001",

        -- Row 2: Start area (left side) - more open
        "10000000001111000000000000000001",

        -- Row 3
        "10000000001111000000000000000001",

        -- Row 4
        "10000000001111000000111111111001",

        -- Row 5
        "11111111001111000000100000001001",

        -- Row 6
        "10000001001111000000100000001001",

        -- Row 7
        "10000001001111000000100000001001",

        -- Row 8
        "10000001000000000000100000001001",

        -- Row 9
        "10000001111111111111100000001001",

        -- Row 10
        "10000000000000000000000000001001",

        -- Row 11
        "10000000000000000000000000001001",

        -- Row 12
        "10001111111111111111111111111001",

        -- Row 13
        "10001000000000000000000000000001",

        -- Row 14
        "10001000000000000000000000000001",

        -- Row 15
        "10001000001111111111111111111111",

        -- Row 16
        "10001000001000000000000000000001",

        -- Row 17
        "10001000001000000000000000000001",

        -- Row 18
        "10000000001000000000111111110001",

        -- Row 19
        "10000000001000000000100000000001",

        -- Row 20
        "10000000001000000000100000000001",

        -- Row 21: Goal area (right side)
        "10000000001000000000100000000001",

        -- Row 22
        "10000000000000000000000000000001",

        -- Row 23: Bottom border (all walls)
        "11111111111111111111111111111111"
    );

    -- Infer BRAM for maze storage
    attribute ram_style : string;
    attribute ram_style of MAZE : constant is "block";

begin

    -- Synchronous tile lookup
    process(CLK)
        variable row : integer range 0 to 23;
        variable col : integer range 0 to 31;
    begin
        if rising_edge(CLK) then
            -- Convert to integers with bounds checking
            row := to_integer(unsigned(TILE_Y));
            col := to_integer(unsigned(TILE_X));

            -- Bounds check and lookup
            if row < MAZE_HEIGHT and col < MAZE_WIDTH then
                IS_WALL <= MAZE(row)(col);
            else
                -- Out of bounds = wall
                IS_WALL <= '1';
            end if;
        end if;
    end process;

end Behavioral;
