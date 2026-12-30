----------------------------------------------------------------------------------
-- Engineer: Chiamaka Onwude
-- Create Date: 09/15/2026
-- Module Name: Top - Behavioral 
-- Project Name: Market Lights
-- VGA timing: 640 x 480 visible, 800 x 525 total.
-- At 25 MHz pixel clock: approximately 59.52 frames/second.
-- Retain the original repository license.
----------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity timing_generator is
    port(
        clk           : in  std_logic;
        hsync         : out std_logic;
        vsync         : out std_logic;
        video_active  : out std_logic;
        pixel_x       : out unsigned(9 downto 0);
        pixel_y       : out unsigned(9 downto 0)
    );
end timing_generator;

architecture rtl of timing_generator is

--      screen area 640x480 @60 Hz. 
--      horizontal : 640 visible + 16 front porch (fp) + 96 hsync + 48 back porch = 800 pixels
--      vertical   : 480 visible + 10 front porch (fp) +  2 vsync + 33 back porch = 525 pixels
--      Total area 800x525

        constant H_VIDEO : integer := 640;
        constant H_FP    : integer := 16;
        constant H_SYNC  : integer := 96;
        constant H_BP    : integer := 48;
        constant H_TOTAL : integer := 800;
        
        constant V_VIDEO : integer := 480;
        constant V_FP    : integer := 10;
        constant V_SYNC  : integer := 2;
        constant V_BP    : integer := 33;
        constant V_TOTAL : integer := 525;


-- horizontal and vertical counters
        signal hcount : unsigned(9 downto 0) := (others => '0');
        signal vcount : unsigned(9 downto 0) := (others => '0');
        
        signal hcount_next : unsigned(9 downto 0);
        signal vcount_next : unsigned(9 downto 0);

begin

-- pixel counter logic & register
    counter_next_logic : process(hcount, vcount)
    begin
        hcount_next <= hcount + 1;
        vcount_next <= vcount;

        if hcount = H_TOTAL - 1 then
            hcount_next <= (others => '0');

            if vcount = V_TOTAL - 1 then
                vcount_next <= (others => '0');
            else
                vcount_next <= vcount + 1;
            end if;
        end if;
    end process;

    counter_registers : process(clk)
    begin
        if rising_edge(clk) then
            hcount <= hcount_next;
            vcount <= vcount_next;
        end if;
    end process;
    
    
    -- generate video_active, hsync, and vsync signals based on the counters
    video_active <= '1' when (hcount < H_VIDEO) and (vcount < V_VIDEO ) else '0';
   
-- VGA synchronization pulses are active low.
    hsync <= '0' when (hcount >= H_VIDEO + H_FP) and (hcount < H_TOTAL - H_BP) else '1';
    
    vsync <= '0' when (vcount >= V_VIDEO + V_FP) and (vcount < V_TOTAL - V_BP) else '1';

    pixel_x <= hcount;
    pixel_y <= vcount;

end rtl;