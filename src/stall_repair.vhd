----------------------------------------------------------------------------------
-- Engineer: Chiamaka Onwude
-- Create Date: 11/09/2026
-- Module Name: Top - Behavioral 
-- Project Name: Market Lights
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
entity stall_repair is
    Port ( 
    clk : in std_logic;
    -- Bit 0 = stall 1, through bit 3 = stall 4
    switches   : in  std_logic_vector(3 downto 0);
    near_stall : in  std_logic_vector(3 downto 0);
    repaired   : out std_logic_vector(3 downto 0);
    -- reset button ports
    left_pressed  : in  std_logic;
    right_pressed : in  std_logic;
    reset_out     : out std_logic;
    -- Marker logic
    marker_green : in std_logic_vector (3 downto 0);
    
    repair_miss : out std_logic
     );
end stall_repair;
architecture Behavioral of stall_repair is
    -- repair status
    signal repaired_reg  : std_logic_vector(3 downto 0):= (others => '0');
    signal repaired_next : std_logic_vector(3 downto 0);  
    signal switches_stage1 : std_logic_vector(3 downto 0):= (others => '0');
    signal switches_stage2 : std_logic_vector(3 downto 0):= (others => '0');
    signal switches_previous : std_logic_vector(3 downto 0):= (others => '0');
    attribute ASYNC_REG : string;
    attribute ASYNC_REG of switches_stage1 : signal is "TRUE";
    attribute ASYNC_REG of switches_stage2 : signal is "TRUE";
    --reset trigger values
    constant RESET_HOLD_CYCLES : integer := 25_000_000;
    signal reset_count : integer range 0 to RESET_HOLD_CYCLES := 0;
    signal reset_count_next : integer range 0 to RESET_HOLD_CYCLES;    
    -- Starts asserted to initialize the game after programming.
    signal rst      : std_logic;
begin
    repaired <= repaired_reg;
    -- Calculate the next repair status
    repair_logic : process(repaired_reg, switches_stage2,switches_previous, 
                near_stall, marker_green)
    begin
        repaired_next <= repaired_reg;
        repair_miss <='0';
        -- Check a new switch flip at an unrepaired stall.
        for i in 0 to 3 loop
            if near_stall(i) = '1'
               and switches_stage2(i) = '1'
               and switches_previous(i) = '0' then
                if marker_green(i) ='1' then
                    repaired_next(i) <= '1';
                elsif marker_green(i) = '0' then 
                    repair_miss <='1';
                end if;
            end if;
        end loop;
    end process;

    --Store the repair status and switch samples
    repair_registers : process(clk, rst)
    begin
        if rst = '1' then
            repaired_reg <= (others => '0');
            switches_stage1 <= (others => '0');
            switches_stage2 <= (others => '0');
            switches_previous <= (others => '0');

        elsif rising_edge(clk) then
            switches_stage1 <= switches;
            switches_stage2 <= switches_stage1;
            switches_previous <= switches_stage2;

            repaired_reg <= repaired_next;
        end if;
    end process;
-- ======================================================================================================
--Reset Logic
    rst <= left_pressed and right_pressed;
    reset_out <= rst;   

end Behavioral;
