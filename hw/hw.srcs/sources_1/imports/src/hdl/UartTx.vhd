----------------------------------------------------------------------------------
-- Module Name:    UartTx - Behavioral
-- Description:
--    UART Transmitter module for sending 8-bit data bytes serially.
--    Supports configurable baud rate via generic parameters.
--    Protocol: 8N1 (8 data bits, no parity, 1 stop bit)
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity UartTx is
    Generic (
        CLK_FREQ_HZ  : integer := 108000000;  -- System clock frequency
        BAUD_RATE    : integer := 115200       -- UART baud rate
    );
    Port (
        CLK          : in  std_logic;
        RST          : in  std_logic;
        TX_START     : in  std_logic;          -- Pulse to start transmission
        TX_DATA      : in  std_logic_vector(7 downto 0);
        TX_BUSY      : out std_logic;          -- High while transmitting
        TX           : out std_logic           -- Serial output
    );
end UartTx;

architecture Behavioral of UartTx is
    -- Calculate baud rate divider
    constant BAUD_DIVIDER : integer := CLK_FREQ_HZ / BAUD_RATE;

    -- State machine states
    type state_type is (IDLE, TRANSMIT);
    signal state : state_type := IDLE;

    -- Internal signals
    signal baud_counter : integer range 0 to BAUD_DIVIDER-1 := 0;
    signal bit_index : integer range 0 to 9 := 0;  -- 0=start, 1-8=data, 9=stop
    signal shift_reg : std_logic_vector(9 downto 0) := (others => '1');
    signal tx_reg : std_logic := '1';  -- Idle state is high

begin
    TX <= tx_reg;
    TX_BUSY <= '0' when state = IDLE else '1';

    process(CLK)
    begin
        if rising_edge(CLK) then
            if RST = '1' then
                state <= IDLE;
                baud_counter <= 0;
                bit_index <= 0;
                tx_reg <= '1';
                shift_reg <= (others => '1');
            else
                case state is
                    when IDLE =>
                        tx_reg <= '1';  -- Keep line high when idle
                        baud_counter <= 0;
                        bit_index <= 0;

                        if TX_START = '1' then
                            -- Load shift register: {stop bit, data[7:0], start bit}
                            shift_reg <= '1' & TX_DATA & '0';
                            state <= TRANSMIT;
                        end if;

                    when TRANSMIT =>
                        if baud_counter < BAUD_DIVIDER-1 then
                            baud_counter <= baud_counter + 1;
                        else
                            baud_counter <= 0;

                            -- Output current bit
                            tx_reg <= shift_reg(0);

                            -- Shift to next bit
                            shift_reg <= '1' & shift_reg(9 downto 1);

                            if bit_index < 9 then
                                bit_index <= bit_index + 1;
                            else
                                state <= IDLE;
                            end if;
                        end if;

                end case;
            end if;
        end if;
    end process;

end Behavioral;
