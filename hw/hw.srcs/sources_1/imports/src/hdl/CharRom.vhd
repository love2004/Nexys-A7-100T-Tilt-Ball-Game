----------------------------------------------------------------------------------
-- Module Name:    CharRom - Behavioral
-- Description:
--    Character ROM for VGA text display.
--    8x8 pixel bitmaps for digits 0-9 and characters '+', '-', ':', 'X', 'Y', 'Z'
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity CharRom is
    Port (
        CLK         : in  std_logic;
        CHAR_CODE   : in  std_logic_vector(7 downto 0);
        ROW         : in  std_logic_vector(2 downto 0);
        PIXEL_ROW   : out std_logic_vector(7 downto 0)
    );
end CharRom;

architecture Behavioral of CharRom is
    type rom_type is array (0 to 20, 0 to 7) of std_logic_vector(7 downto 0);

    -- Character bitmap ROM (8x8 pixels, MSB on left)
    constant ROM_DATA : rom_type := (
        -- Character 0: '0' (ASCII 0x30, index 0)
        (x"3C", x"66", x"6E", x"76", x"66", x"66", x"3C", x"00"),
        -- Character 1: '1' (ASCII 0x31, index 1)
        (x"18", x"38", x"18", x"18", x"18", x"18", x"7E", x"00"),
        -- Character 2: '2' (ASCII 0x32, index 2)
        (x"3C", x"66", x"06", x"0C", x"18", x"30", x"7E", x"00"),
        -- Character 3: '3' (ASCII 0x33, index 3)
        (x"3C", x"66", x"06", x"1C", x"06", x"66", x"3C", x"00"),
        -- Character 4: '4' (ASCII 0x34, index 4)
        (x"0C", x"1C", x"3C", x"6C", x"7E", x"0C", x"0C", x"00"),
        -- Character 5: '5' (ASCII 0x35, index 5)
        (x"7E", x"60", x"7C", x"06", x"06", x"66", x"3C", x"00"),
        -- Character 6: '6' (ASCII 0x36, index 6)
        (x"3C", x"60", x"60", x"7C", x"66", x"66", x"3C", x"00"),
        -- Character 7: '7' (ASCII 0x37, index 7)
        (x"7E", x"06", x"0C", x"18", x"30", x"30", x"30", x"00"),
        -- Character 8: '8' (ASCII 0x38, index 8)
        (x"3C", x"66", x"66", x"3C", x"66", x"66", x"3C", x"00"),
        -- Character 9: '9' (ASCII 0x39, index 9)
        (x"3C", x"66", x"66", x"3E", x"06", x"0C", x"38", x"00"),
        -- Character 10: '+' (ASCII 0x2B)
        (x"00", x"18", x"18", x"7E", x"18", x"18", x"00", x"00"),
        -- Character 11: '-' (ASCII 0x2D)
        (x"00", x"00", x"00", x"7E", x"00", x"00", x"00", x"00"),
        -- Character 12: ':' (ASCII 0x3A)
        (x"00", x"00", x"18", x"18", x"00", x"18", x"18", x"00"),
        -- Character 13: 'X' (ASCII 0x58)
        (x"66", x"66", x"3C", x"18", x"3C", x"66", x"66", x"00"),
        -- Character 14: 'Y' (ASCII 0x59)
        (x"66", x"66", x"66", x"3C", x"18", x"18", x"18", x"00"),
        -- Character 15: 'Z' (ASCII 0x5A)
        (x"7E", x"06", x"0C", x"18", x"30", x"60", x"7E", x"00"),
        -- Character 16: 'T' (ASCII 0x54)
        (x"7E", x"18", x"18", x"18", x"18", x"18", x"18", x"00"),
        -- Character 17: 'i' (ASCII 0x69)
        (x"00", x"18", x"00", x"38", x"18", x"18", x"3C", x"00"),
        -- Character 18: 'm' (ASCII 0x6D)
        (x"00", x"00", x"6C", x"FE", x"D6", x"D6", x"C6", x"00"),
        -- Character 19: 'e' (ASCII 0x65)
        (x"00", x"00", x"3C", x"66", x"7E", x"60", x"3C", x"00"),
        -- Character 20: ' ' (ASCII 0x20, space)
        (x"00", x"00", x"00", x"00", x"00", x"00", x"00", x"00")
    );

begin

    -- ROM read (synchronous)
    process(CLK)
        variable char_index : integer range 0 to 20;
        variable row_int : integer range 0 to 7;
    begin
        if rising_edge(CLK) then
            -- Convert row to integer
            row_int := to_integer(unsigned(ROW));

            -- Character code to ROM index mapping
            case CHAR_CODE is
                when x"30" => char_index := 0;   -- '0'
                when x"31" => char_index := 1;   -- '1'
                when x"32" => char_index := 2;   -- '2'
                when x"33" => char_index := 3;   -- '3'
                when x"34" => char_index := 4;   -- '4'
                when x"35" => char_index := 5;   -- '5'
                when x"36" => char_index := 6;   -- '6'
                when x"37" => char_index := 7;   -- '7'
                when x"38" => char_index := 8;   -- '8'
                when x"39" => char_index := 9;   -- '9'
                when x"2B" => char_index := 10;  -- '+'
                when x"2D" => char_index := 11;  -- '-'
                when x"3A" => char_index := 12;  -- ':'
                when x"58" => char_index := 13;  -- 'X'
                when x"59" => char_index := 14;  -- 'Y'
                when x"5A" => char_index := 15;  -- 'Z'
                when x"54" => char_index := 16;  -- 'T'
                when x"69" => char_index := 17;  -- 'i'
                when x"6D" => char_index := 18;  -- 'm'
                when x"65" => char_index := 19;  -- 'e'
                when x"20" => char_index := 20;  -- ' ' (space)
                when others => char_index := 20; -- Default to space
            end case;

            -- Read from ROM
            PIXEL_ROW <= ROM_DATA(char_index, row_int);
        end if;
    end process;

end Behavioral;
