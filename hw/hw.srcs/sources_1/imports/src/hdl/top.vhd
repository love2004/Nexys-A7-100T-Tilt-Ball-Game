----------------------------------------------------------------------------------
----------------------------------------------------------------------------
-- Author:  Albert Fazakas adapted from Sam Bobrowicz and Mihaita Nagy
--          Copyright 2014 Digilent, Inc.
----------------------------------------------------------------------------

-- Design Name:    Nexys4 DDR User Demo
-- Module Name:    Nexys4DdrUserDemo - Behavioral 
-- Project Name: 
-- Target Devices: Nexys4 DDR Development Board, containing a XC7a100t-1 csg324 device
-- Tool versions: 
-- Description: 
-- This module represents the top - level design of the Nexys4 DDR User Demo.
-- The project connects to the VGA display in a 1280*1024 resolution and displays various
-- items on the screen:
--    - a Digilent / Analog Devices logo
--
--    - a mouse cursor, if an Usb mouse is connected to the board when the project is started
--
--    - the audio signal from the onboard ADMP421 Omnidirectional Microphone

--    - a small square representing the X and Y acceleration data from the ADXL362 onboard Accelerometer.
--      The square moves according the Nexys4 board position. Note that the X and Y axes 
--      on the board are exchanged due to the accelerometer layout on the Nexys4 board.
--      The accelerometer display also displays the acceleration magnitude, calculated as
--      SQRT( X^2 + Y^2 +Z^2), where X, Y and Z represent the acceleration value on the respective axes
--
--    - The FPGA temperature, the onboard ADT7420 temperature sensor temperature value and the accelerometer
--      temperature value
--
--    - The value of the R, G and B components sent to the RGB Leds LD16 and LD17
--
-- Other features:
--    - The 16 Switches (SW0..SW15) are connected to LD0..LD15 except when audio recording is done
--
--    - Pressing BTNL, BTNC and BTNR will toggle between Red, Green and Blue colors on LD16 and LD17
--      Color sweeping returns when BTND is pressed. BTND also togles between LD16, LD17, none or both
--
--    - Pressing BTNU will start audio recording for about 5S, then the audio data will be played back
--      on the Audio output. While recording, LD15..LD0 will show a progressbar moving to left, while
--      playing back, LD15..LD0 will show a progressbar moving to right
--
-- Revision: 
-- Revision 0.01 - File Created
-- Additional Comments: 
--
----------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx primitives in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity Nexys4DdrUserDemo is
   port(
      clk_i          : in  std_logic;
      rstn_i         : in  std_logic;
      -- push-buttons
      btnl_i         : in  std_logic;
      btnc_i         : in  std_logic;
      btnr_i         : in  std_logic;
      btnd_i         : in  std_logic;
      btnu_i         : in  std_logic;
      -- switches
      sw_i           : in  std_logic_vector(15 downto 0);
      -- 7-segment display
      disp_seg_o     : out std_logic_vector(7 downto 0);
      disp_an_o      : out std_logic_vector(7 downto 0);
      -- leds
      led_o          : out std_logic_vector(15 downto 0);
      -- RGB leds
      rgb1_red_o     : out std_logic;
      rgb1_green_o   : out std_logic;
      rgb1_blue_o    : out std_logic;
      rgb2_red_o     : out std_logic;
      rgb2_green_o   : out std_logic;
      rgb2_blue_o    : out std_logic;
      -- VGA display
      vga_hs_o       : out std_logic;
      vga_vs_o       : out std_logic;
      vga_red_o      : out std_logic_vector(3 downto 0);
      vga_blue_o     : out std_logic_vector(3 downto 0);
      vga_green_o    : out std_logic_vector(3 downto 0);
      -- PDM microphone
      pdm_clk_o      : out std_logic;
      pdm_data_i     : in  std_logic;
      pdm_lrsel_o    : out std_logic;
      -- PWM audio
      pwm_audio_o    : inout std_logic;
      pwm_sdaudio_o  : out std_logic;
		-- Temperature sensor
		tmp_scl        : inout std_logic;
		tmp_sda        : inout std_logic;
--		tmp_int        : in std_logic; -- Not used in this project
--		tmp_ct         : in std_logic; -- Not used in this project
      -- SPI Interface signals for the ADXL362 accelerometer
      sclk           : out STD_LOGIC;
      mosi           : out STD_LOGIC;
      miso           : in STD_LOGIC;
      ss             : out STD_LOGIC;
      -- PS2 interface signals
      ps2_clk        : inout std_logic;
      ps2_data       : inout std_logic;
      -- UART interface
      uart_tx_o      : out std_logic

      -- Debug output signals
--      SCLK_DBG       : out STD_LOGIC;
--      MOSI_DBG       : out STD_LOGIC;
--      MISO_DBG       : out STD_LOGIC;
--      SS_DBG         : out STD_LOGIC;

--      PS2C_DBG       : out std_logic;
--      PS2D_DBG       : out std_logic;

      ----------------------------------------------------------------------------------
      -- DDR2 interface signals - DISABLED (AudioDemo component disabled)
      -- These ports were used by AudioDemo for DDR2 memory access
      -- To re-enable: uncomment these ports and restore AudioDemo instantiation
      ----------------------------------------------------------------------------------
--      ddr2_addr      : out   std_logic_vector(12 downto 0);
--      ddr2_ba        : out   std_logic_vector(2 downto 0);
--      ddr2_ras_n     : out   std_logic;
--      ddr2_cas_n     : out   std_logic;
--      ddr2_we_n      : out   std_logic;
--      ddr2_ck_p      : out   std_logic_vector(0 downto 0);
--      ddr2_ck_n      : out   std_logic_vector(0 downto 0);
--      ddr2_cke       : out   std_logic_vector(0 downto 0);
--      ddr2_cs_n      : out   std_logic_vector(0 downto 0);
--      ddr2_dm        : out   std_logic_vector(1 downto 0);
--      ddr2_odt       : out   std_logic_vector(0 downto 0);
--      ddr2_dq        : inout std_logic_vector(15 downto 0);
--      ddr2_dqs_p     : inout std_logic_vector(1 downto 0);
--      ddr2_dqs_n     : inout std_logic_vector(1 downto 0)

   );
end Nexys4DdrUserDemo;

architecture Behavioral of Nexys4DdrUserDemo is

----------------------------------------------------------------------------------
-- Component Declarations
----------------------------------------------------------------------------------  

-- 200 MHz Clock Generator
component ClkGen
port
 (-- Clock in ports
  clk_100MHz_i           : in     std_logic;
  -- Clock out ports
  clk_100MHz_o          : out    std_logic;
  clk_200MHz_o          : out    std_logic;
  -- Status and control signals
  reset_i             : in     std_logic;
  locked_o            : out    std_logic
 );
end component;


component RgbLed is
port(
   clk_i          : in  std_logic;
   rstn_i         : in  std_logic;
   btnl_i         : in  std_logic;
   btnc_i         : in  std_logic;
   btnr_i         : in  std_logic;
   btnd_i         : in  std_logic;
   pwm1_red_o     : out std_logic;
   pwm1_green_o   : out std_logic;
   pwm1_blue_o    : out std_logic;
   pwm2_red_o     : out std_logic;
   pwm2_green_o   : out std_logic;
   pwm2_blue_o    : out std_logic;
   red_out        : out std_logic_vector (7 downto 0);
   green_out      : out std_logic_vector (7 downto 0);
   blue_out       : out std_logic_vector (7 downto 0)
   );
end component;

component sSegDemo is
port(
   clk_i          : in std_logic;
   rstn_i         : in std_logic;
   seg_o          : out std_logic_vector(7 downto 0);
   an_o           : out std_logic_vector(7 downto 0));
end component;


component AudioDemo is
   port ( 
      -- Common 
--      clk_i                : in    std_logic;
      clk_200_i            : in    std_logic;
      device_temp_i        : in    std_logic_vector(11 downto 0);
      rst_i                : in    std_logic;

      -- Peripherals      
      btn_u                : in    std_logic;
      leds_o               : out   std_logic_vector(15 downto 0);
      
      -- Microphone PDM signals
      pdm_m_clk_o    : out   std_logic; -- Output M_CLK signal to the microphone
      pdm_m_data_i   : in    std_logic; -- Input PDM data from the microphone
      pdm_lrsel_o    : out   std_logic; -- Set to '0', therefore data is read on the positive edge
      
      -- Audio output signals
      pwm_audio_o    : inout   std_logic; -- Output Audio data to the lowpass filters
      pwm_sdaudio_o  : out   std_logic; -- Output Audio enable

      -- DDR2 interface
      ddr2_addr            : out   std_logic_vector(12 downto 0);
      ddr2_ba              : out   std_logic_vector(2 downto 0);
      ddr2_ras_n           : out   std_logic;
      ddr2_cas_n           : out   std_logic;
      ddr2_we_n            : out   std_logic;
      ddr2_ck_p            : out   std_logic_vector(0 downto 0);
      ddr2_ck_n            : out   std_logic_vector(0 downto 0);
      ddr2_cke             : out   std_logic_vector(0 downto 0);
      ddr2_cs_n            : out   std_logic_vector(0 downto 0);
      ddr2_dm              : out   std_logic_vector(1 downto 0);
      ddr2_odt             : out   std_logic_vector(0 downto 0);
      ddr2_dq              : inout std_logic_vector(15 downto 0);
      ddr2_dqs_p           : inout std_logic_vector(1 downto 0);
      ddr2_dqs_n           : inout std_logic_vector(1 downto 0);

      pdm_clk_rising_o : out std_logic -- Signaling the rising edge of M_CLK, used by the MicDisplay
                                       -- component in the VGA controller
);
end component;


component TempSensorCtl is
	Generic (CLOCKFREQ : natural := 100); -- input CLK frequency in MHz
	Port (
		TMP_SCL : inout STD_LOGIC;
		TMP_SDA : inout STD_LOGIC;
      -- The Interrupt and Critical Temperature Signals
      -- from the ADT7420 Temperature Sensor are not used in this design
--		TMP_INT : in STD_LOGIC;
--		TMP_CT : in STD_LOGIC;		
		TEMP_O : out STD_LOGIC_VECTOR(12 downto 0); --12-bit two's complement temperature with sign bit
		RDY_O : out STD_LOGIC;	--'1' when there is a valid temperature reading on TEMP_O
		ERR_O : out STD_LOGIC; --'1' if communication error
		CLK_I : in STD_LOGIC;
		SRST_I : in STD_LOGIC
	);
end component;

component AccelerometerCtl is
generic 
(
   SYSCLK_FREQUENCY_HZ : integer := 100000000;
   SCLK_FREQUENCY_HZ   : integer := 1000000;
   NUM_READS_AVG       : integer := 16;
   UPDATE_FREQUENCY_HZ : integer := 1000
);
port
(
 SYSCLK     : in STD_LOGIC; -- System Clock
 RESET      : in STD_LOGIC; -- Reset button on the Nexys4 board is active low

 -- SPI interface Signals
 SCLK       : out STD_LOGIC;
 MOSI       : out STD_LOGIC;
 MISO       : in STD_LOGIC;
 SS         : out STD_LOGIC;
 
-- Accelerometer data signals
 ACCEL_X_OUT    : out STD_LOGIC_VECTOR (8 downto 0);
 ACCEL_Y_OUT    : out STD_LOGIC_VECTOR (8 downto 0);
 ACCEL_MAG_OUT  : out STD_LOGIC_VECTOR (11 downto 0);
 ACCEL_TMP_OUT  : out STD_LOGIC_VECTOR (11 downto 0);

 -- 12-bit raw accelerometer data for UART/display
 ACCEL_X_RAW    : out STD_LOGIC_VECTOR (11 downto 0);
 ACCEL_Y_RAW    : out STD_LOGIC_VECTOR (11 downto 0);
 ACCEL_Z_RAW    : out STD_LOGIC_VECTOR (11 downto 0)
);
end component;


COMPONENT MouseCtl is
PORT(
   clk            : in std_logic;
   rst            : in std_logic;
   xpos           : out std_logic_vector(11 downto 0);
   ypos           : out std_logic_vector(11 downto 0);
   zpos           : out std_logic_vector(3 downto 0);
   left           : out std_logic;
   middle         : out std_logic;
   right          : out std_logic;
   new_event      : out std_logic;
   value          : in std_logic_vector(11 downto 0);
   setx           : in std_logic;
   sety           : in std_logic;
   setmax_x       : in std_logic;
   setmax_y       : in std_logic;
   ps2_clk        : inout std_logic;
   ps2_data       : inout std_logic
);
END COMPONENT;

COMPONENT Vga is
PORT(
   clk_i          : in  std_logic;
   vga_hs_o       : out std_logic;
   vga_vs_o       : out std_logic;
   vga_red_o      : out std_logic_vector(3 downto 0);
   vga_blue_o     : out std_logic_vector(3 downto 0);
   vga_green_o    : out std_logic_vector(3 downto 0);
   H_COUNT_O      : out std_logic_vector(11 downto 0);
   V_COUNT_O      : out std_logic_vector(11 downto 0);
   RGB_LED_RED    : in STD_LOGIC_VECTOR (7 downto 0);
   RGB_LED_GREEN  : in STD_LOGIC_VECTOR (7 downto 0);
   RGB_LED_BLUE   : in STD_LOGIC_VECTOR (7 downto 0);
   ACCEL_RADIUS   : in  STD_LOGIC_VECTOR (11 downto 0);
   LEVEL_THRESH   : in  STD_LOGIC_VECTOR (11 downto 0);
	ACL_X_IN       : in  STD_LOGIC_VECTOR (8 downto 0);
   ACL_Y_IN       : in  STD_LOGIC_VECTOR (8 downto 0);
   ACL_MAG_IN     : in  STD_LOGIC_VECTOR (11 downto 0);
   MIC_M_DATA_I   : IN STD_LOGIC;
   MIC_M_CLK_RISING  : IN STD_LOGIC;
   MOUSE_X_POS    :  in std_logic_vector (11 downto 0);
   MOUSE_Y_POS    :  in std_logic_vector (11 downto 0);
   XADC_TEMP_VALUE_I : in std_logic_vector (11 downto 0);
   ADT7420_TEMP_VALUE_I : in std_logic_vector (12 downto 0);
   ADXL362_TEMP_VALUE_I : in std_logic_vector (11 downto 0)
   );
END COMPONENT;

-- UART Transmitter
COMPONENT UartTx is
    Generic (
        CLK_FREQ_HZ  : integer := 108000000;
        BAUD_RATE    : integer := 115200
    );
    Port (
        CLK          : in  std_logic;
        RST          : in  std_logic;
        TX_START     : in  std_logic;
        TX_DATA      : in  std_logic_vector(7 downto 0);
        TX_BUSY      : out std_logic;
        TX           : out std_logic
    );
END COMPONENT;

-- Accelerometer UART Formatter
COMPONENT AccelUartFormatter is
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
END COMPONENT;

-- VGA Text Overlay
COMPONENT VgaTextOverlay is
    Port (
        CLK_I         : in  std_logic;
        H_COUNT_I     : in  std_logic_vector(11 downto 0);
        V_COUNT_I     : in  std_logic_vector(11 downto 0);
        MIN_TENS_I    : in  std_logic_vector(3 downto 0);
        MIN_ONES_I    : in  std_logic_vector(3 downto 0);
        SEC_TENS_I    : in  std_logic_vector(3 downto 0);
        SEC_ONES_I    : in  std_logic_vector(3 downto 0);
        TENTHS_I      : in  std_logic_vector(3 downto 0);
        BG_RED_I      : in  std_logic_vector(3 downto 0);
        BG_GREEN_I    : in  std_logic_vector(3 downto 0);
        BG_BLUE_I     : in  std_logic_vector(3 downto 0);
        RED_O         : out std_logic_vector(3 downto 0);
        GREEN_O       : out std_logic_vector(3 downto 0);
        BLUE_O        : out std_logic_vector(3 downto 0)
    );
END COMPONENT;

-- Tilt Maze Game
COMPONENT TiltMazeGame is
    Port (
        CLK_I            : in  std_logic;
        RST_I            : in  std_logic;
        H_COUNT_I        : in  std_logic_vector(11 downto 0);
        V_COUNT_I        : in  std_logic_vector(11 downto 0);
        VSYNC_I          : in  std_logic;
        ACCEL_X_I        : in  std_logic_vector(11 downto 0);
        ACCEL_Y_I        : in  std_logic_vector(11 downto 0);
        BTN_START_I      : in  std_logic;
        VGA_RED_O        : out std_logic_vector(3 downto 0);
        VGA_GREEN_O      : out std_logic_vector(3 downto 0);
        VGA_BLUE_O       : out std_logic_vector(3 downto 0);
        TIMER_MIN_TENS_O : out std_logic_vector(3 downto 0);
        TIMER_MIN_ONES_O : out std_logic_vector(3 downto 0);
        TIMER_SEC_TENS_O : out std_logic_vector(3 downto 0);
        TIMER_SEC_ONES_O : out std_logic_vector(3 downto 0);
        TIMER_TENTHS_O   : out std_logic_vector(3 downto 0);
        STATE_IDLE_O     : out std_logic;
        STATE_PLAYING_O  : out std_logic;
        STATE_COMPLETED_O: out std_logic;
        BTN_STABLE_O     : out std_logic;
        BTN_PRESSED_O    : out std_logic;
        BTN_SYNC_O       : out std_logic
    );
END COMPONENT;

----------------------------------------------------------------------------------
-- Signal Declarations
----------------------------------------------------------------------------------  
-- Inverted input reset signal
signal rst        : std_logic;
-- Reset signal conditioned by the PLL lock
signal reset      : std_logic;
signal resetn     : std_logic;
signal locked     : std_logic;

-- 100 MHz buffered clock signal
signal clk_100MHz_buf : std_logic;
-- 200 MHz buffered clock signal
signal clk_200MHz_buf : std_logic;

-- Progressbar signal when recording
-- DISABLED: AudioDemo signal (no longer used)
-- signal led_audio  : std_logic_vector(15 downto 0);

-- RGB LED signals (VGA component outputs, but RgbLed component disabled)
signal rgb_led_red: std_logic_vector (7 downto 0);
signal rgb_led_green: std_logic_vector (7 downto 0);
signal rgb_led_blue: std_logic_vector (7 downto 0);

-- ADXL362 Accelerometer data signals
signal ACCEL_X    : STD_LOGIC_VECTOR (8 downto 0);
signal ACCEL_Y    : STD_LOGIC_VECTOR (8 downto 0);
signal ACCEL_MAG  : STD_LOGIC_VECTOR (11 downto 0);
signal ACCEL_TMP  : STD_LOGIC_VECTOR (11 downto 0);

-- Mouse data signals
-- DISABLED: Mouse position signals (MouseCtl disabled)
-- signal MOUSE_X_POS: std_logic_vector (11 downto 0);
-- signal MOUSE_Y_POS: std_logic_vector (11 downto 0);

-- ADT7420 Temperature Sensor raw Data Signal
signal tempValue : std_logic_vector(12 downto 0);
signal tempRdy, tempErr : std_logic;

-- XADC Temperature Sensor raw Data signal
signal fpgaTempValue : std_logic_vector(11 downto 0);

-- pdm_clk and pdm_clk_rising are needed by the VGA controller
-- AudioDemo disabled but VGA still expects these signals
signal pdm_clk : std_logic := '0';
signal pdm_clk_rising : std_logic := '0';

-- 12-bit raw accelerometer data
signal ACCEL_X_RAW : STD_LOGIC_VECTOR (11 downto 0);
signal ACCEL_Y_RAW : STD_LOGIC_VECTOR (11 downto 0);
signal ACCEL_Z_RAW : STD_LOGIC_VECTOR (11 downto 0);

-- UART signals
signal uart_tx_data : std_logic_vector(7 downto 0);
signal uart_tx_start : std_logic;
signal uart_tx_busy : std_logic;

-- UART LED indicator (pulse stretcher for visibility)
signal uart_led_counter : integer range 0 to 10800000 := 0;  -- 100ms at 108MHz
signal uart_led : std_logic := '0';

-- VGA signals before text overlay
signal vga_red_pre : std_logic_vector(3 downto 0);
signal vga_green_pre : std_logic_vector(3 downto 0);
signal vga_blue_pre : std_logic_vector(3 downto 0);
signal vga_h_count : std_logic_vector(11 downto 0);
signal vga_v_count : std_logic_vector(11 downto 0);
signal vga_vsync_internal : std_logic;  -- Internal vsync signal

-- Timer signals from TiltMazeGame
signal timer_min_tens : std_logic_vector(3 downto 0);
signal timer_min_ones : std_logic_vector(3 downto 0);
signal timer_sec_tens : std_logic_vector(3 downto 0);
signal timer_sec_ones : std_logic_vector(3 downto 0);
signal timer_tenths : std_logic_vector(3 downto 0);

-- Game state signals for debug LED
signal game_state_idle : std_logic;
signal game_state_playing : std_logic;
signal game_state_completed : std_logic;
signal btn_stable : std_logic;
signal btn_pressed : std_logic;
signal btn_sync : std_logic;

begin

   -- Connect internal vsync to output port
   vga_vs_o <= vga_vsync_internal;

   -- UART TX LED indicator (pulse stretcher)
   process(clk_100MHz_buf)
   begin
      if rising_edge(clk_100MHz_buf) then
         if reset = '1' then
            uart_led_counter <= 0;
            uart_led <= '0';
         else
            -- Trigger on uart_tx_start pulse
            if uart_tx_start = '1' then
               uart_led_counter <= 5400000;  -- 50ms at 108MHz
               uart_led <= '1';
            elsif uart_led_counter > 0 then
               uart_led_counter <= uart_led_counter - 1;
               uart_led <= '1';
            else
               uart_led <= '0';
            end if;
         end if;
      end if;
   end process;

   -- Assign LEDs for debugging
   -- Direct mapping: SW0-6 to LED0-6 (led_audio removed, AudioDemo disabled)
   led_o(6 downto 0) <= sw_i(6 downto 0);
   led_o(7)  <= btn_sync;              -- LED7:  Synchronized button signal
   led_o(8)  <= reset;                 -- LED8:  Reset signal (should be off after PLL locks)
   led_o(9)  <= btn_pressed;           -- LED9:  Button pressed pulse
   led_o(10) <= btn_stable;            -- LED10: Button stable
   led_o(11) <= btnc_i;                -- LED11: Raw button signal
   led_o(12) <= uart_led;              -- LED12: UART activity
   led_o(13) <= game_state_idle;       -- LED13: IDLE state
   led_o(14) <= game_state_playing;    -- LED14: PLAYING state
   led_o(15) <= game_state_completed;  -- LED15: COMPLETED state

   -- The Reset Button on the Nexys4 board is active-low,
   -- however many components need an active-high reset
   rst <= not rstn_i;

   -- Assign reset signals conditioned by the PLL lock
   reset <= rst or (not locked);
   -- active-low version of the reset signal
   resetn <= not reset;


   -- Assign pdm_clk output
   pdm_clk_o <= pdm_clk;


----------------------------------------------------------------------------------
-- 200MHz Clock Generator
----------------------------------------------------------------------------------
   Inst_ClkGen: ClkGen
   port map (
      clk_100MHz_i   => clk_i,
      clk_100MHz_o   => clk_100MHz_buf,
      clk_200MHz_o   => clk_200MHz_buf,
      reset_i        => rst,
      locked_o       => locked
      );


----------------------------------------------------------------------------------
-- Rgb Led Controller
----------------------------------------------------------------------------------    
----------------------------------------------------------------------------------
-- RGB LED Controller - DISABLED (not needed for tilt-maze-game)
-- Uses BTNL/BTNR/BTND buttons for color effects on LD16/LD17
-- To re-enable: uncomment this section and restore rgb_led signals
----------------------------------------------------------------------------------
--   Inst_RGB: RgbLed
--   port map(
--      clk_i          => clk_100MHz_buf,
--      rstn_i         => resetn,
--      btnl_i         => btnl_i,
--      btnc_i         => btnc_i,
--      btnr_i         => btnr_i,
--      btnd_i         => btnd_i,
--      pwm1_red_o     => rgb1_red_o,
--      pwm1_green_o   => rgb1_green_o,
--      pwm1_blue_o    => rgb1_blue_o,
--      pwm2_red_o     => rgb2_red_o,
--      pwm2_green_o   => rgb2_green_o,
--      pwm2_blue_o    => rgb2_blue_o,
--      RED_OUT        => rgb_led_red,
--      GREEN_OUT      => rgb_led_green,
--      BLUE_OUT       => rgb_led_blue
--      );

----------------------------------------------------------------------------------
-- Seven-Segment Display - DISABLED (not used for game output)
-- Displays temperature/accelerometer data
-- To re-enable: uncomment this section
----------------------------------------------------------------------------------
--   Inst_SevenSeg: sSegDemo
--   port map(
--      clk_i          => clk_100MHz_buf,
--      rstn_i         => resetn,
--      seg_o          => disp_seg_o,
--      an_o           => disp_an_o);

   -- Set seven-segment displays to off (all segments high)
   disp_seg_o <= (others => '1');
   disp_an_o <= (others => '1');


----------------------------------------------------------------------------------
-- Audio Demo - DISABLED (interferes with tilt-maze-game)
-- Uses BTNU button, controls LED0-15 via led_audio signal, manages DDR2 memory
-- To re-enable: uncomment this section and restore led_audio signal usage
----------------------------------------------------------------------------------
--   Inst_Audio: AudioDemo
--   port map(
----      clk_i          => clk_100MHz_buf,
--      clk_200_i      => clk_200MHz_buf,
--      rst_i          => reset,
--      device_temp_i  => fpgaTempValue,
--      btn_u          => btnu_i,
--      leds_o         => led_audio,
--      pdm_m_clk_o    => pdm_clk,
--      pdm_m_data_i   => pdm_data_i,
--      pdm_lrsel_o    => pdm_lrsel_o,
--      pwm_audio_o    => pwm_audio_o,
--      pwm_sdaudio_o  => pwm_sdaudio_o,
--
--      -- DDR2 signals
--      ddr2_dq        => ddr2_dq,
--      ddr2_dqs_p     => ddr2_dqs_p,
--      ddr2_dqs_n     => ddr2_dqs_n,
--      ddr2_addr      => ddr2_addr,
--      ddr2_ba        => ddr2_ba,
--      ddr2_ras_n     => ddr2_ras_n,
--      ddr2_cas_n     => ddr2_cas_n,
--      ddr2_we_n      => ddr2_we_n,
--      ddr2_ck_p      => ddr2_ck_p,
--      ddr2_ck_n      => ddr2_ck_n,
--      ddr2_cke       => ddr2_cke,
--      ddr2_cs_n      => ddr2_cs_n,
--      ddr2_dm        => ddr2_dm,
--      ddr2_odt       => ddr2_odt,
--      pdm_clk_rising_o => pdm_clk_rising
--   );

   
----------------------------------------------------------------------------------
-- FPGA Temperature Monitor - DISABLED (not used in game display)
-- To re-enable: uncomment this section and restore fpgaTempValue signal
----------------------------------------------------------------------------------
--	Inst_FPGAMonitor: entity work.FPGAMonitor PORT MAP(
--		CLK_I          => clk_100MHz_buf,
--		RST_I          => reset,
--		TEMP_O         => fpgaTempValue
--	);

   -- Dummy value for fpgaTempValue (VGA component still expects this input)
   fpgaTempValue <= x"000";

----------------------------------------------------------------------------------
-- Temperature Sensor Controller - DISABLED (not used in game display)
-- To re-enable: uncomment this section and restore tempValue signal
----------------------------------------------------------------------------------
--	Inst_TempSensorCtl: TempSensorCtl
--	GENERIC MAP (CLOCKFREQ => 100)
--	PORT MAP(
--		TMP_SCL        => TMP_SCL,
--		TMP_SDA        => TMP_SDA,
----		TMP_INT        => TMP_INT,
----		TMP_CT         => TMP_CT,
--		TEMP_O         => tempValue,
--		RDY_O          => tempRdy,
--		ERR_O          => tempErr,
--
--		CLK_I          => clk_100MHz_buf,
--		SRST_I         => reset
--	);

   -- Dummy value for tempValue (VGA component still expects this input)
   tempValue <= (others => '0');

----------------------------------------------------------------------------------
-- Accelerometer Controller
----------------------------------------------------------------------------------
   Inst_AccelerometerCtl: AccelerometerCtl
   generic map
   (
        SYSCLK_FREQUENCY_HZ   => 100000000,
        SCLK_FREQUENCY_HZ     => 100000,
        NUM_READS_AVG         => 16,
        UPDATE_FREQUENCY_HZ   => 1000
   )
   port map
   (
       SYSCLK     => clk_100MHz_buf,
       RESET      => reset, 
       -- Spi interface Signals
       SCLK       => sclk,
       MOSI       => mosi,
       MISO       => miso,
       SS         => ss,
     
      -- Accelerometer data signals
       ACCEL_X_OUT   => ACCEL_X,
       ACCEL_Y_OUT   => ACCEL_Y,
       ACCEL_MAG_OUT => ACCEL_MAG,
       ACCEL_TMP_OUT => ACCEL_TMP,

       -- 12-bit raw data for UART/display
       ACCEL_X_RAW   => ACCEL_X_RAW,
       ACCEL_Y_RAW   => ACCEL_Y_RAW,
       ACCEL_Z_RAW   => ACCEL_Z_RAW
   );

----------------------------------------------------------------------------------
-- Mouse Controller - DISABLED (not used by tilt-maze-game)
-- PS/2 mouse interface
-- To re-enable: uncomment this section and restore MOUSE_X_POS, MOUSE_Y_POS signals
----------------------------------------------------------------------------------
--   Inst_MouseCtl: MouseCtl
--   PORT MAP
--   (
--      clk            => clk_100MHz_buf,
--      rst            => reset,
--      xpos           => MOUSE_X_POS,
--      ypos           => MOUSE_Y_POS,
--      zpos           => open,
--      left           => open,
--      middle         => open,
--      right          => open,
--      new_event      => open,
--      value          => x"000",
--      setx           => '0',
--      sety           => '0',
--      setmax_x       => '0',
--      setmax_y       => '0',
--      ps2_clk        => ps2_clk,
--      ps2_data       => ps2_data
--   );

----------------------------------------------------------------------------------
-- VGA Controller (timing generation only - RGB now from TiltMazeGame)
----------------------------------------------------------------------------------
   Inst_VGA: Vga
   port map(
      clk_i          => clk_100MHz_buf,
      vga_hs_o       => vga_hs_o,
      vga_vs_o       => vga_vsync_internal,  -- Connect to internal signal
      vga_red_o      => open,  -- Not used - TiltMazeGame generates RGB
      vga_blue_o     => open,
      vga_green_o    => open,
      H_COUNT_O      => vga_h_count,
      V_COUNT_O      => vga_v_count,
      RGB_LED_RED    => rgb_led_red,    -- VGA outputs (not connected to RgbLed)
      RGB_LED_GREEN  => rgb_led_green,  -- VGA outputs (not connected to RgbLed)
      RGB_LED_BLUE   => rgb_led_blue,   -- VGA outputs (not connected to RgbLed)
      ACCEL_RADIUS   => X"007",
      LEVEL_THRESH   => X"020",
      ACL_X_IN       => ACCEL_X,
      ACL_Y_IN       => ACCEL_Y,
      ACL_MAG_IN     => ACCEL_MAG,
      MIC_M_DATA_I   => pdm_data_i,
      MIC_M_CLK_RISING => pdm_clk_rising,
      MOUSE_X_POS    => x"000",  -- Mouse disabled, use dummy value
      MOUSE_Y_POS    => x"000",  -- Mouse disabled, use dummy value
      XADC_TEMP_VALUE_I => fpgaTempValue,
      ADT7420_TEMP_VALUE_I => tempValue,
      ADXL362_TEMP_VALUE_I => ACCEL_TMP
      );

----------------------------------------------------------------------------------
-- Tilt Maze Game (replaces VGA RGB output)
----------------------------------------------------------------------------------
   Inst_TiltMazeGame: TiltMazeGame
   port map(
      CLK_I            => clk_100MHz_buf,
      RST_I            => reset,
      H_COUNT_I        => vga_h_count,
      V_COUNT_I        => vga_v_count,
      VSYNC_I          => vga_vsync_internal,  -- Use internal signal
      ACCEL_X_I        => ACCEL_X_RAW,
      ACCEL_Y_I        => ACCEL_Y_RAW,
      BTN_START_I      => btnc_i,
      VGA_RED_O        => vga_red_pre,
      VGA_GREEN_O      => vga_green_pre,
      VGA_BLUE_O       => vga_blue_pre,
      TIMER_MIN_TENS_O => timer_min_tens,
      TIMER_MIN_ONES_O => timer_min_ones,
      TIMER_SEC_TENS_O => timer_sec_tens,
      TIMER_SEC_ONES_O => timer_sec_ones,
      TIMER_TENTHS_O   => timer_tenths,
      STATE_IDLE_O     => game_state_idle,
      STATE_PLAYING_O  => game_state_playing,
      STATE_COMPLETED_O => game_state_completed,
      BTN_STABLE_O     => btn_stable,
      BTN_PRESSED_O    => btn_pressed,
      BTN_SYNC_O       => btn_sync
   );

----------------------------------------------------------------------------------
-- UART Transmitter
----------------------------------------------------------------------------------
   Inst_UartTx: UartTx
   generic map(
      CLK_FREQ_HZ  => 108000000,  -- Actual ClkGen output frequency
      BAUD_RATE    => 9600
   )
   port map(
      CLK          => clk_100MHz_buf,
      RST          => reset,
      TX_START     => uart_tx_start,
      TX_DATA      => uart_tx_data,
      TX_BUSY      => uart_tx_busy,
      TX           => uart_tx_o
   );

----------------------------------------------------------------------------------
-- Accelerometer UART Formatter
----------------------------------------------------------------------------------
   Inst_AccelUartFormatter: AccelUartFormatter
   generic map(
      CLK_FREQ_HZ     => 108000000,  -- Actual ClkGen output frequency
      OUTPUT_RATE_HZ  => 10
   )
   port map(
      CLK             => clk_100MHz_buf,
      RST             => reset,
      ACCEL_X         => ACCEL_X_RAW,
      ACCEL_Y         => ACCEL_Y_RAW,
      ACCEL_Z         => ACCEL_Z_RAW,
      DATA_READY      => '1',
      UART_TX_DATA    => uart_tx_data,
      UART_TX_START   => uart_tx_start,
      UART_TX_BUSY    => uart_tx_busy
   );

----------------------------------------------------------------------------------
-- VGA Text Overlay
----------------------------------------------------------------------------------
   Inst_VgaTextOverlay: VgaTextOverlay
   port map(
      CLK_I         => clk_100MHz_buf,
      H_COUNT_I     => vga_h_count,
      V_COUNT_I     => vga_v_count,
      MIN_TENS_I    => timer_min_tens,
      MIN_ONES_I    => timer_min_ones,
      SEC_TENS_I    => timer_sec_tens,
      SEC_ONES_I    => timer_sec_ones,
      TENTHS_I      => timer_tenths,
      BG_RED_I      => vga_red_pre,
      BG_GREEN_I    => vga_green_pre,
      BG_BLUE_I     => vga_blue_pre,
      RED_O         => vga_red_o,
      GREEN_O       => vga_green_o,
      BLUE_O        => vga_blue_o
   );

end Behavioral;

