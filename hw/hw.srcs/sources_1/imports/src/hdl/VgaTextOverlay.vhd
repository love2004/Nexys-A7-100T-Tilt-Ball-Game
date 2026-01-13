----------------------------------------------------------------------------------
-- Module Name:    VgaTextOverlay - Behavioral
-- Description:
--    VGA text overlay for displaying game timer.
--    Renders text on top of existing VGA graphics.
--    Display format: "Time: MM:SS"
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity VgaTextOverlay is
    Port (
        CLK_I         : in  std_logic;
        H_COUNT_I     : in  std_logic_vector(11 downto 0);
        V_COUNT_I     : in  std_logic_vector(11 downto 0);
        MIN_TENS_I    : in  std_logic_vector(3 downto 0);  -- Timer minutes tens
        MIN_ONES_I    : in  std_logic_vector(3 downto 0);  -- Timer minutes ones
        SEC_TENS_I    : in  std_logic_vector(3 downto 0);  -- Timer seconds tens
        SEC_ONES_I    : in  std_logic_vector(3 downto 0);  -- Timer seconds ones
        TENTHS_I      : in  std_logic_vector(3 downto 0);  -- Timer tenths
        BG_RED_I      : in  std_logic_vector(3 downto 0);  -- background
        BG_GREEN_I    : in  std_logic_vector(3 downto 0);
        BG_BLUE_I     : in  std_logic_vector(3 downto 0);
        RED_O         : out std_logic_vector(3 downto 0);  -- output
        GREEN_O       : out std_logic_vector(3 downto 0);
        BLUE_O        : out std_logic_vector(3 downto 0)
    );
end VgaTextOverlay;

architecture Behavioral of VgaTextOverlay is

    component CharRom is
        Port (
            CLK         : in  std_logic;
            CHAR_CODE   : in  std_logic_vector(7 downto 0);
            ROW         : in  std_logic_vector(2 downto 0);
            PIXEL_ROW   : out std_logic_vector(7 downto 0)
        );
    end component;

    -- Text position constants (upper left area)
    constant TEXT_START_X : integer := 40;
    constant TEXT_START_Y : integer := 40;
    constant CHAR_WIDTH   : integer := 8;
    constant CHAR_HEIGHT  : integer := 8;

    -- Text color (white)
    constant TEXT_RED   : std_logic_vector(3 downto 0) := x"F";
    constant TEXT_GREEN : std_logic_vector(3 downto 0) := x"F";
    constant TEXT_BLUE  : std_logic_vector(3 downto 0) := x"F";

    -- Current pixel position
    signal h_count : integer range 0 to 4095 := 0;
    signal v_count : integer range 0 to 4095 := 0;

    -- Character ROM interface
    signal char_code : std_logic_vector(7 downto 0) := x"00";
    signal char_row  : std_logic_vector(2 downto 0) := "000";
    signal pixel_row : std_logic_vector(7 downto 0) := x"00";

    -- Text rendering signals
    signal in_text_area : std_logic := '0';
    signal char_x : integer range 0 to 15 := 0;  -- Character column (0-10 for "Time: MM:SS")
    signal pixel_x : integer range 0 to 7 := 0;  -- Pixel within character
    signal pixel_y : integer range 0 to 7 := 0;  -- Row within character
    signal text_pixel : std_logic := '0';

    -- ASCII constants
    constant ASCII_T     : std_logic_vector(7 downto 0) := x"54";
    constant ASCII_i     : std_logic_vector(7 downto 0) := x"69";
    constant ASCII_m     : std_logic_vector(7 downto 0) := x"6D";
    constant ASCII_e     : std_logic_vector(7 downto 0) := x"65";
    constant ASCII_COLON : std_logic_vector(7 downto 0) := x"3A";
    constant ASCII_SPACE : std_logic_vector(7 downto 0) := x"20";
    constant ASCII_DOT   : std_logic_vector(7 downto 0) := x"2E";
    constant ASCII_ZERO  : std_logic_vector(7 downto 0) := x"30";

begin

    h_count <= to_integer(unsigned(H_COUNT_I));
    v_count <= to_integer(unsigned(V_COUNT_I));

    -- CharRom instantiation
    CharRom_inst : CharRom
    port map (
        CLK       => CLK_I,
        CHAR_CODE => char_code,
        ROW       => char_row,
        PIXEL_ROW => pixel_row
    );

    -- Determine if current pixel is in text area
    -- "Time: MM:SS" = 11 characters
    process(h_count, v_count)
        variable rel_x : integer;
        variable rel_y : integer;
    begin
        rel_x := h_count - TEXT_START_X;
        rel_y := v_count - TEXT_START_Y;

        if rel_x >= 0 and rel_x < (11 * CHAR_WIDTH) and
           rel_y >= 0 and rel_y < CHAR_HEIGHT then
            in_text_area <= '1';
            char_x <= rel_x / CHAR_WIDTH;
            pixel_x <= rel_x mod CHAR_WIDTH;
            pixel_y <= rel_y;
        else
            in_text_area <= '0';
            char_x <= 0;
            pixel_x <= 0;
            pixel_y <= 0;
        end if;
    end process;

    char_row <= std_logic_vector(to_unsigned(pixel_y, 3));

    -- Character selection based on position
    -- Display format: "Time: MM:SS"
    process(char_x, MIN_TENS_I, MIN_ONES_I, SEC_TENS_I, SEC_ONES_I)
    begin
        case char_x is
            when 0 =>  -- 'T'
                char_code <= ASCII_T;
            when 1 =>  -- 'i'
                char_code <= ASCII_i;
            when 2 =>  -- 'm'
                char_code <= ASCII_m;
            when 3 =>  -- 'e'
                char_code <= ASCII_e;
            when 4 =>  -- ':'
                char_code <= ASCII_COLON;
            when 5 =>  -- space
                char_code <= ASCII_SPACE;
            when 6 =>  -- Minutes tens digit
                char_code <= std_logic_vector(to_unsigned(to_integer(unsigned(MIN_TENS_I)) + 48, 8));
            when 7 =>  -- Minutes ones digit
                char_code <= std_logic_vector(to_unsigned(to_integer(unsigned(MIN_ONES_I)) + 48, 8));
            when 8 =>  -- ':'
                char_code <= ASCII_COLON;
            when 9 =>  -- Seconds tens digit
                char_code <= std_logic_vector(to_unsigned(to_integer(unsigned(SEC_TENS_I)) + 48, 8));
            when 10 => -- Seconds ones digit
                char_code <= std_logic_vector(to_unsigned(to_integer(unsigned(SEC_ONES_I)) + 48, 8));
            when others =>
                char_code <= ASCII_SPACE;
        end case;
    end process;

    -- Extract pixel from character ROM output
    text_pixel <= pixel_row(7 - pixel_x);

    -- Output color (blend text with background)
    process(CLK_I)
    begin
        if rising_edge(CLK_I) then
            if in_text_area = '1' and text_pixel = '1' then
                RED_O   <= TEXT_RED;
                GREEN_O <= TEXT_GREEN;
                BLUE_O  <= TEXT_BLUE;
            else
                RED_O   <= BG_RED_I;
                GREEN_O <= BG_GREEN_I;
                BLUE_O  <= BG_BLUE_I;
            end if;
        end if;
    end process;

end Behavioral;
