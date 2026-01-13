----------------------------------------------------------------------------------
-- Module Name:    AccelUartFormatter - Behavioral
-- Description:
--    Formats accelerometer X/Y/Z data as CSV text for UART transmission.
--    Output format: "X:+1234,Y:-5678,Z:+0123\r\n"
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity AccelUartFormatter is
    Generic (
        CLK_FREQ_HZ     : integer := 108000000;
        OUTPUT_RATE_HZ  : integer := 10
    );
    Port (
        CLK             : in  std_logic;
        RST             : in  std_logic;
        ACCEL_X         : in  std_logic_vector(11 downto 0);
        ACCEL_Y         : in  std_logic_vector(11 downto 0);
        ACCEL_Z         : in  std_logic_vector(11 downto 0);
        DATA_READY      : in  std_logic;
        UART_TX_DATA    : out std_logic_vector(7 downto 0);
        UART_TX_START   : out std_logic;
        UART_TX_BUSY    : in  std_logic
    );
end AccelUartFormatter;

architecture Behavioral of AccelUartFormatter is
    -- Rate timer
    constant RATE_DIVIDER : integer := CLK_FREQ_HZ / OUTPUT_RATE_HZ;
    signal rate_counter : integer range 0 to RATE_DIVIDER-1 := 0;
    signal send_trigger : std_logic := '0';

    -- State machine
    type state_type is (IDLE, CONVERT_X, CONVERT_Y, CONVERT_Z, SEND_CHAR, WAIT_TX);
    signal state : state_type := IDLE;

    -- Conversion buffer: "X:+1234,Y:-5678,Z:+0123\r\n" (28 bytes)
    type char_buffer_type is array (0 to 27) of std_logic_vector(7 downto 0);
    signal char_buffer : char_buffer_type := (others => x"00");
    signal char_index : integer range 0 to 28 := 0;

    -- Latched accelerometer values
    signal accel_x_reg : signed(11 downto 0) := (others => '0');
    signal accel_y_reg : signed(11 downto 0) := (others => '0');
    signal accel_z_reg : signed(11 downto 0) := (others => '0');

begin

    -- Rate control timer
    process(CLK)
    begin
        if rising_edge(CLK) then
            if RST = '1' then
                rate_counter <= 0;
                send_trigger <= '0';
            else
                send_trigger <= '0';
                if rate_counter < RATE_DIVIDER-1 then
                    rate_counter <= rate_counter + 1;
                else
                    rate_counter <= 0;
                    send_trigger <= '1';
                end if;
            end if;
        end if;
    end process;

    -- Main state machine and conversion
    process(CLK)
        variable abs_value : unsigned(11 downto 0);
        variable digit : integer range 0 to 9;
        variable temp : unsigned(11 downto 0);
    begin
        if rising_edge(CLK) then
            if RST = '1' then
                state <= IDLE;
                char_index <= 0;
                UART_TX_START <= '0';
                UART_TX_DATA <= (others => '0');
                accel_x_reg <= (others => '0');
                accel_y_reg <= (others => '0');
                accel_z_reg <= (others => '0');
                char_buffer <= (others => x"00");
            else
                UART_TX_START <= '0';

                case state is
                    when IDLE =>
                        char_index <= 0;
                        if send_trigger = '1' then
                            -- Latch current values
                            accel_x_reg <= signed(ACCEL_X);
                            accel_y_reg <= signed(ACCEL_Y);
                            accel_z_reg <= signed(ACCEL_Z);

                            -- Initialize buffer with static parts
                            char_buffer(0) <= x"58";  -- 'X'
                            char_buffer(1) <= x"3A";  -- ':'
                            char_buffer(7) <= x"2C";  -- ','
                            char_buffer(8) <= x"59";  -- 'Y'
                            char_buffer(9) <= x"3A";  -- ':'
                            char_buffer(15) <= x"2C"; -- ','
                            char_buffer(16) <= x"5A"; -- 'Z'
                            char_buffer(17) <= x"3A"; -- ':'
                            char_buffer(23) <= x"0D"; -- '\r'
                            char_buffer(24) <= x"0A"; -- '\n'

                            state <= CONVERT_X;
                        end if;

                    when CONVERT_X =>
                        -- Convert X value to ASCII
                        if accel_x_reg(11) = '1' then  -- negative
                            char_buffer(2) <= x"2D";  -- '-'
                            abs_value := unsigned(-accel_x_reg);
                        else
                            char_buffer(2) <= x"2B";  -- '+'
                            abs_value := unsigned(accel_x_reg);
                        end if;

                        -- Convert to 4 decimal digits
                        temp := abs_value;
                        digit := to_integer(temp / 1000);
                        char_buffer(3) <= std_logic_vector(to_unsigned(digit + 48, 8));
                        temp := temp mod 1000;

                        digit := to_integer(temp / 100);
                        char_buffer(4) <= std_logic_vector(to_unsigned(digit + 48, 8));
                        temp := temp mod 100;

                        digit := to_integer(temp / 10);
                        char_buffer(5) <= std_logic_vector(to_unsigned(digit + 48, 8));

                        digit := to_integer(temp mod 10);
                        char_buffer(6) <= std_logic_vector(to_unsigned(digit + 48, 8));

                        state <= CONVERT_Y;

                    when CONVERT_Y =>
                        -- Convert Y value to ASCII
                        if accel_y_reg(11) = '1' then  -- negative
                            char_buffer(10) <= x"2D";  -- '-'
                            abs_value := unsigned(-accel_y_reg);
                        else
                            char_buffer(10) <= x"2B";  -- '+'
                            abs_value := unsigned(accel_y_reg);
                        end if;

                        -- Convert to 4 decimal digits
                        temp := abs_value;
                        digit := to_integer(temp / 1000);
                        char_buffer(11) <= std_logic_vector(to_unsigned(digit + 48, 8));
                        temp := temp mod 1000;

                        digit := to_integer(temp / 100);
                        char_buffer(12) <= std_logic_vector(to_unsigned(digit + 48, 8));
                        temp := temp mod 100;

                        digit := to_integer(temp / 10);
                        char_buffer(13) <= std_logic_vector(to_unsigned(digit + 48, 8));

                        digit := to_integer(temp mod 10);
                        char_buffer(14) <= std_logic_vector(to_unsigned(digit + 48, 8));

                        state <= CONVERT_Z;

                    when CONVERT_Z =>
                        -- Convert Z value to ASCII
                        if accel_z_reg(11) = '1' then  -- negative
                            char_buffer(18) <= x"2D";  -- '-'
                            abs_value := unsigned(-accel_z_reg);
                        else
                            char_buffer(18) <= x"2B";  -- '+'
                            abs_value := unsigned(accel_z_reg);
                        end if;

                        -- Convert to 4 decimal digits
                        temp := abs_value;
                        digit := to_integer(temp / 1000);
                        char_buffer(19) <= std_logic_vector(to_unsigned(digit + 48, 8));
                        temp := temp mod 1000;

                        digit := to_integer(temp / 100);
                        char_buffer(20) <= std_logic_vector(to_unsigned(digit + 48, 8));
                        temp := temp mod 100;

                        digit := to_integer(temp / 10);
                        char_buffer(21) <= std_logic_vector(to_unsigned(digit + 48, 8));

                        digit := to_integer(temp mod 10);
                        char_buffer(22) <= std_logic_vector(to_unsigned(digit + 48, 8));

                        state <= SEND_CHAR;

                    when SEND_CHAR =>
                        if UART_TX_BUSY = '0' then
                            if char_index < 25 then  -- Send 25 chars (up to \n)
                                UART_TX_DATA <= char_buffer(char_index);
                                UART_TX_START <= '1';
                                char_index <= char_index + 1;
                                state <= WAIT_TX;
                            else
                                state <= IDLE;
                            end if;
                        end if;

                    when WAIT_TX =>
                        if UART_TX_BUSY = '1' then
                            state <= SEND_CHAR;
                        end if;

                end case;
            end if;
        end if;
    end process;

end Behavioral;
