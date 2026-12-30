----------------------------------------------------------------------------------
-- Engineer: Chiamaka Onwude
-- Create Date: 09/15/2026
-- Module Name: Top - Behavioral 
-- Project Name: Market Lights
----------------------------------------------------------------------------------
--NOTE: if time permits, move 'movements' to a different source doc and instantiate it here
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity hdmi_out is
    port (
        clk     : in std_logic;

        p_left  : in std_logic;
        p_right : in std_logic;
        p_up    : in std_logic;
        p_down  : in std_logic;

        clk_p   : out std_logic;
        clk_n   : out std_logic;
        data_p  : out std_logic_vector(2 downto 0);
        data_n  : out std_logic_vector(2 downto 0);
        
        r_switch : in std_logic_vector(3 downto 0)
    );
end hdmi_out;

architecture rtl of hdmi_out is

    signal pixclk : std_logic;
    signal serclk : std_logic;
    
    constant hres_len : integer := 640;
    constant vres_len : integer := 480;
    signal video_active : std_logic;
    signal video_data   : std_logic_vector(23 downto 0);
    signal hsync        : std_logic;
    signal vsync        : std_logic;

    -- Display scan coordinates
    signal pixel_x : unsigned(9 downto 0);
    signal pixel_y : unsigned(9 downto 0);

    -- Stalls
    constant stall_size : integer := 48;
    constant gap : integer := 16;       --space from the edges of the screen
    --Stall 1 position
    signal stall1_x : integer range 0 to hres_len-stall_size := stall_size + gap ;
    signal stall1_y : integer range 0 to vres_len-stall_size:= stall_size + 2*gap ;
    --stall 2 position
    signal stall2_x : integer range 0 to hres_len-stall_size := hres_len - (2*stall_size) - gap;
    signal stall2_y : integer range 0 to vres_len-stall_size:= stall_size + gap; 
    --Stall 3 position
    signal stall3_x : integer range 0 to hres_len-stall_size := stall_size + gap;
    signal stall3_y : integer range 0 to vres_len-stall_size:= vres_len - (2*stall_size) - gap; 
    --Stall 4 position
    signal stall4_x : integer range 0 to hres_len-stall_size := hres_len - (2*stall_size) - gap;
    signal stall4_y : integer range 0 to vres_len-stall_size:= vres_len - (2*stall_size) - gap;
    --Repair Stall values
    signal near_stall : std_logic_vector(3 downto 0);
    signal repaired   : std_logic_vector(3 downto 0);
    --stall colors
    signal stall1_color : std_logic_vector(23 downto 0);
    signal stall2_color : std_logic_vector(23 downto 0);
    signal stall3_color : std_logic_vector(23 downto 0);
    signal stall4_color : std_logic_vector(23 downto 0);
    -- Stall labels
    --Each digit has 5 rows. Each row has 3 columns, read left to right
    signal stall_label_on : std_logic;
    type digit_shape is array (0 to 4) of std_logic_vector(0 to 2);
    
    constant ONE   : digit_shape := ("010", "110", "010", "010", "111");
    constant TWO   : digit_shape := ("111", "001", "111", "100", "111");
    constant THREE : digit_shape := ("111", "001", "111", "001", "111");
    constant FOUR  : digit_shape := ("101", "101", "111", "001", "001");
    
    -- Stall Bar and Marker
    signal bar1_red : std_logic;
    signal bar1_green : std_logic;
    signal bar2_red : std_logic;
    signal bar2_green : std_logic;
    signal bar3_red : std_logic;
    signal bar3_green : std_logic;
    signal bar4_red : std_logic;
    signal bar4_green : std_logic;
    
    signal mark1 : std_logic;
    signal mark2 : std_logic;
    signal mark3 : std_logic; 
    signal mark4 : std_logic; 
    
    signal mark1_pos : integer range 0 to stall_size -1 :=0;
    signal mark2_pos : integer range 0 to stall_size -1 :=0;
    signal mark3_pos : integer range 0 to stall_size -1 :=0; 
    signal mark4_pos : integer range 0 to stall_size -1 :=0;
    
    signal mark1_pos_next : integer range 0 to stall_size -1 :=0;
    signal mark2_pos_next : integer range 0 to stall_size -1 :=0;
    signal mark3_pos_next : integer range 0 to stall_size -1 :=0; 
    signal mark4_pos_next : integer range 0 to stall_size -1 :=0;
    
    signal marker_green : std_logic_vector(3 downto 0);
    signal repair_miss : std_logic; 
     
    --Gates
    constant gate_width : integer := 8;
    constant gate_x : integer := hres_len - 48;
    constant gate_mid : integer := vres_len /2;
    constant gate_move : integer :=32;
    -- positions
    signal gate_open_reg : integer range 0 to gate_move :=0;
    signal gate_open_next : integer range 0 to gate_move;
    signal gate_panel_on : std_logic;
    signal gate_post_on  : std_logic;
    
    --carts
    constant cart_size : integer := 20;
    constant corner_cut : integer :=5;
    constant cart_speed: integer := 5;
    constant flash_cycle : integer := 5_000_000;
    
    -- cart position: 
    -- cart 1: up-down, cart 2: down-up, cart 3: left-right, cart 4: right-left
    signal cart1_x : integer range 0 to hres_len-cart_size := (hres_len - cart_size) / 2;
    signal cart1_y : integer range 0 to vres_len-cart_size := 0; 
    signal cart2_x : integer range 0 to hres_len-cart_size := (hres_len - cart_size) / 2;
    signal cart2_y : integer range 0 to vres_len-cart_size := vres_len-cart_size; 
    signal cart3_x : integer range 0 to hres_len-cart_size := 0;
    signal cart3_y : integer range 0 to vres_len-cart_size := (vres_len - cart_size) / 2;
    signal cart4_x : integer range 0 to hres_len-cart_size := hres_len-cart_size;
    signal cart4_y : integer range 0 to vres_len-cart_size := (vres_len - cart_size) / 2;
    signal cart1_x_next : integer range 0 to hres_len-cart_size;
    signal cart1_y_next : integer range 0 to vres_len-cart_size; 
    signal cart2_x_next : integer range 0 to hres_len-cart_size;
    signal cart2_y_next : integer range 0 to vres_len-cart_size;
    signal cart3_x_next : integer range 0 to hres_len-cart_size;
    signal cart3_y_next : integer range 0 to vres_len-cart_size; 
    signal cart4_x_next : integer range 0 to hres_len-cart_size;
    signal cart4_y_next : integer range 0 to vres_len-cart_size;
    
    signal roundCart1 : std_logic;
    signal roundCart2 : std_logic;
    signal roundCart3 : std_logic;
    signal roundCart4 : std_logic;
    
    signal cart1_move : std_logic := '1'; 
    signal cart2_move : std_logic := '0';
    signal cart3_move : std_logic := '1'; 
    signal cart4_move : std_logic := '0';
    signal cart1_move_next : std_logic := '1'; 
    signal cart2_move_next : std_logic := '1';
    signal cart3_move_next : std_logic := '1'; 
    signal cart4_move_next : std_logic := '1';
    -- Touch cart
    signal touch_cart     : std_logic;
    signal touch_cart_reg : std_logic := '0';
    signal cart_hit : std_logic;
    signal flash : integer range 0 to flash_cycle :=0;
    signal flash_next : integer range 0 to flash_cycle;
        
   --Player
    constant PLAYER_SIZE : integer := 16;
    -- Player position
    signal player_x_reg : integer range 0 to hres_len-PLAYER_SIZE:= (hres_len-PLAYER_SIZE)/2;
    signal player_y_reg : integer range 0 to vres_len-PLAYER_SIZE:= (vres_len-PLAYER_SIZE)/2;
    signal player_x_next : integer range 0 to hres_len-PLAYER_SIZE;
    signal player_y_next : integer range 0 to vres_len-PLAYER_SIZE;
    signal tri_player : std_logic;
    -- Player Movement
    signal move_tick : std_logic;
    -- Button order: up, down, left, right
    signal buttons_stage1 : std_logic_vector(3 downto 0)
        := (others => '0');
    signal buttons_stage2 : std_logic_vector(3 downto 0)
        := (others => '0');

    -- Texts signals
    signal text_on : std_logic;
    signal time_up  : std_logic;
    signal timer_warn : std_logic;
   --reset signal
    signal rst : std_logic;
    -- game logic
    signal game_active  : std_logic;
    signal repair_en : std_logic_vector(3 downto 0);
    
    attribute ASYNC_REG : string;
    attribute ASYNC_REG of buttons_stage1 : signal is "TRUE";
    attribute ASYNC_REG of buttons_stage2 : signal is "TRUE";
    
begin
    -- 125 MHz input -> 25 MHz pixel clock and 125 MHz serial clock
    clock_vga : entity work.clock_gen(rtl)
        generic map (
            CLKIN_PERIOD => 8.000,
            CLK_MULTIPLY => 8,
            CLK_DIVIDE   => 1,
            CLKOUT0_DIV  => 8,
            CLKOUT1_DIV  => 40
        )
        port map (
            clk_i  => clk,
            clk0_o => serclk,
            clk1_o => pixclk
        );

    -- Video timing and scan coordinates
    timing : entity work.timing_generator(rtl)
        port map (
            clk          => pixclk,
            hsync        => hsync,
            vsync        => vsync,
            video_active => video_active,
            pixel_x      => pixel_x,
            pixel_y      => pixel_y
        );
 -- HDMI encoding and serialization
    tmds_signaling : entity work.rgb2tmds(rtl)
        generic map (
            SERIES6 => false
        )
        port map (
            rst          => rst,
            pixelclock   => pixclk,
            serialclock  => serclk,
            video_data   => video_data,
            video_active => video_active,
            hsync        => hsync,
            vsync        => vsync,
            clk_p        => clk_p,
            clk_n        => clk_n,
            data_p       => data_p,
            data_n       => data_n
        );
-- ======================================================================================================            
 --Round carts and their positions
    roundCart1 <= '1' when 
                    (to_integer(pixel_x) >= cart1_x) and
                    (to_integer(pixel_x) < cart1_x + cart_size) and
                    (to_integer(pixel_y) >= cart1_y) and
                    (to_integer(pixel_y) < cart1_y + cart_size) and
                    (
                    ((to_integer(pixel_x) >= cart1_x + CORNER_CUT) and
                     (to_integer(pixel_x) < cart1_x + cart_size - corner_cut)) or
                     ((to_integer(pixel_y) >= cart1_y + CORNER_CUT) and
                     (to_integer(pixel_y) < cart1_y + cart_size - corner_cut))
                    )
                    else '0';
    roundCart2 <= '1' when 
                    (to_integer(pixel_x) >= cart2_x) and
                    (to_integer(pixel_x) < cart2_x + cart_size) and
                    (to_integer(pixel_y) >= cart2_y) and
                    (to_integer(pixel_y) < cart2_y + cart_size) and
                    (
                    ((to_integer(pixel_x) >= cart2_x + CORNER_CUT) and
                     (to_integer(pixel_x) < cart2_x + cart_size - corner_cut)) or
                     ((to_integer(pixel_y) >= cart2_y + CORNER_CUT) and
                     (to_integer(pixel_y) < cart2_y + cart_size - corner_cut))
                    )
                    else '0';
    roundCart3 <= '1' when 
                    (to_integer(pixel_x) >= cart3_x) and
                    (to_integer(pixel_x) < cart3_x + cart_size) and
                    (to_integer(pixel_y) >= cart3_y) and
                    (to_integer(pixel_y) < cart3_y + cart_size) and
                    (
                    ((to_integer(pixel_x) >= cart3_x + CORNER_CUT) and
                     (to_integer(pixel_x) < cart3_x + cart_size - corner_cut)) or
                     ((to_integer(pixel_y) >= cart3_y + CORNER_CUT) and
                     (to_integer(pixel_y) < cart3_y + cart_size - corner_cut))
                    )
                    else '0';
    roundCart4 <= '1' when 
                    (to_integer(pixel_x) >= cart4_x) and
                    (to_integer(pixel_x) < cart4_x + cart_size) and
                    (to_integer(pixel_y) >= cart4_y) and
                    (to_integer(pixel_y) < cart4_y + cart_size) and
                    (
                    ((to_integer(pixel_x) >= cart4_x + CORNER_CUT) and
                     (to_integer(pixel_x) < cart4_x + cart_size - corner_cut)) or
                     ((to_integer(pixel_y) >= cart4_y + CORNER_CUT) and
                     (to_integer(pixel_y) < cart4_y + cart_size - corner_cut))
                    )
                    else '0';                                   
 -- player shape
   tri_player <= '1' when 
                    (to_integer(pixel_x) >= player_x_reg) and
                        (to_integer(pixel_x) < player_x_reg + PLAYER_SIZE) and
                        (to_integer(pixel_y) >= player_y_reg) and
                        (to_integer(pixel_y) < player_y_reg + PLAYER_SIZE) and 
                        (abs(2 * (to_integer(pixel_x) - player_x_reg)- (PLAYER_SIZE - 1))
                            <= (to_integer(pixel_y) - player_y_reg))    
                 else '0';    
-- Gate Shapes
    -- Both panels share the same x position.
    -- The upper panel moves up; the lower panel moves down.
    gate_panel_on <= '1' when
                    to_integer(pixel_x) >= GATE_X and
                    to_integer(pixel_x) <  GATE_X + GATE_WIDTH and
                    (
                        (to_integer(pixel_y) >= gate_mid - gate_move - gate_open_reg and
                         to_integer(pixel_y) <  gate_mid - gate_open_reg)
                        or
                        (to_integer(pixel_y) >= gate_mid + gate_open_reg and
                         to_integer(pixel_y) <  gate_mid + gate_move + gate_open_reg)
                    )
                    else '0';
                
                -- Two fixed gold posts mark the ends of the entrance.
                gate_post_on <= '1' when
                    to_integer(pixel_x) >= GATE_X - 2 and
                    to_integer(pixel_x) <  GATE_X + GATE_WIDTH + 2 and
                    (
                        (to_integer(pixel_y) >= gate_mid - gate_move - 4 and
                         to_integer(pixel_y) <  gate_mid - gate_move)
                        or
                        (to_integer(pixel_y) >= gate_mid + gate_move and
                         to_integer(pixel_y) <  gate_mid + gate_move + 4)
                    )
                    else '0';             
                            
-- ======================================================================================================
-- Repair stalls logic - check if player is near a stall, then instantiate the repair stall module
        -- Stall 1: player overlaps the stall
        near_stall(0) <= '1' when
            (player_x_reg < stall1_x + stall_size) and
            (player_x_reg + PLAYER_SIZE > stall1_x) and
            (player_y_reg < stall1_y + stall_size) and
            (player_y_reg + PLAYER_SIZE > stall1_y)
            else '0';
        -- Stall 2
        near_stall(1) <= '1' when
            (player_x_reg < stall2_x + stall_size) and
            (player_x_reg + PLAYER_SIZE > stall2_x) and
            (player_y_reg < stall2_y + stall_size) and
            (player_y_reg + PLAYER_SIZE > stall2_y)
            else '0';
        -- Stall 3
        near_stall(2) <= '1' when
            (player_x_reg < stall3_x + stall_size) and
            (player_x_reg + PLAYER_SIZE > stall3_x) and
            (player_y_reg < stall3_y + stall_size) and
            (player_y_reg + PLAYER_SIZE > stall3_y)
            else '0';
        -- Stall 4
        near_stall(3) <= '1' when
            (player_x_reg < stall4_x + stall_size) and
            (player_x_reg + PLAYER_SIZE > stall4_x) and
            (player_y_reg < stall4_y + stall_size) and
            (player_y_reg + PLAYER_SIZE > stall4_y)
            else '0';        
        --Instance of Repair Stalls module
        repair_stall : entity work.stall_repair(Behavioral)
            port map (
                clk        => pixclk,
                left_pressed  => buttons_stage2(1),
                right_pressed => buttons_stage2(0),
                reset_out     => rst,
                switches   => r_switch,
                near_stall => repair_en,
                marker_green => marker_green,
                repair_miss => repair_miss,
                repaired   => repaired
            );   
        -- set colors
        stall1_color <= x"FFA500" when repaired(0) = '1' else x"cd5700";
        stall2_color <= x"ba55d3" when repaired(1) = '1' else x"800080";
        stall3_color <= x"4169e1" when repaired(2) = '1' else x"00008B";
        stall4_color <= x"228b22" when repaired(3) = '1' else x"013220";

-- ======================================================================================================            
-- Stall labels
    draw_stall_labels : process(pixel_x, pixel_y,
                                stall1_x, stall1_y, stall2_x, stall2_y,
                                stall3_x, stall3_y, stall4_x, stall4_y)
        variable x, y             : integer;
        variable label_x, label_y : integer;
        variable col, row         : integer;
        variable digit            : digit_shape;
    begin
        x := to_integer(pixel_x);
        y := to_integer(pixel_y);
        stall_label_on <= '0';
    
        -- Start with a blank digit for pixels outside the stalls.
        digit := (others => "000");
        label_x := 0;
        label_y := 0;
    
        -- Select the digit and the top-left corner of its stall.
        if x >= stall1_x and x < stall1_x + stall_size and
           y >= stall1_y and y < stall1_y + stall_size then
            digit := ONE;
            label_x := stall1_x;
            label_y := stall1_y;
    
        elsif x >= stall2_x and x < stall2_x + stall_size and
              y >= stall2_y and y < stall2_y + stall_size then
            digit := TWO;
            label_x := stall2_x;
            label_y := stall2_y;
    
        elsif x >= stall3_x and x < stall3_x + stall_size and
              y >= stall3_y and y < stall3_y + stall_size then
            digit := THREE;
            label_x := stall3_x;
            label_y := stall3_y;
    
        elsif x >= stall4_x and x < stall4_x + stall_size and
              y >= stall4_y and y < stall4_y + stall_size then
            digit := FOUR;
            label_x := stall4_x;
            label_y := stall4_y;
        end if;
    
        -- Each digit cell is 4×4 pixels, so the whole digit is 12×20.
        -- Shift from the stall's top-left to the centered digit's top-left.
        label_x := label_x + (stall_size - 12) / 2;
        label_y := label_y + (stall_size - 20) / 2;
    
        if x >= label_x and x < label_x + 12 and
           y >= label_y and y < label_y + 20 then
            col := (x - label_x) / 4;
            row := (y - label_y) / 4;
            stall_label_on <= digit(row)(col);
        end if;
    end process;   
    
-- ======================================================================================================            
-- Add texts: title, score board and timer
-- Pause the countdown when all four stalls are repaired.
    text_display : entity work.game_text(Behavioral)
        port map (
            pixel_x => pixel_x,
            pixel_y => pixel_y,
            text_on => text_on,
            clk => pixclk,
            rst => rst,
            repaired => repaired,
            game_active => game_active,
            timer_warn => timer_warn,
            time_up  => time_up,
            cart_hit => cart_hit
        ); 
-- freze game : game only runs when game_active = 1and ability to repair stalls
    move_tick <= '1' when game_active = '1' and
                     pixel_x = 0 and
                     pixel_y = vres_len
                 else '0';
    repair_en <= near_stall when game_active = '1' else "0000";                                        

-- ======================================================================================================                
--Player Movements
    -- next-position logic: left right, up-down and diagonal
    -- two separate blocks of if statements was added to allow diagonal movements
    move_player : process(player_x_reg, player_y_reg, buttons_stage2, move_tick)
    begin
        player_x_next <= player_x_reg;
        player_y_next <= player_y_reg;
        if move_tick = '1' then

            -- Moving right and left
            if buttons_stage2(1) = '1'--left: pressed
               and buttons_stage2(0) = '0' then 

                if player_x_reg > 0 then
                    player_x_next <= player_x_reg - 1;
                end if;

            elsif buttons_stage2(0) = '1'  --right is pressed
                  and buttons_stage2(1) = '0' then

                if player_x_reg < hres_len - PLAYER_SIZE then
                    player_x_next <= player_x_reg + 1;
                end if;
            end if;

            -- Up and down
            if buttons_stage2(3) = '1'  --up is pressed
               and buttons_stage2(2) = '0' then

                if player_y_reg > 0 then
                    player_y_next <= player_y_reg - 1;
                end if;

            elsif buttons_stage2(2) = '1'   --down is pressed
                  and buttons_stage2(3) = '0' then

                if player_y_reg < vres_len - PLAYER_SIZE then
                    player_y_next <= player_y_reg + 1;
                end if;
            end if;

        end if;
    end process;

-- ======================================================================================================
-- Cart Movements
    move_cart: process (
                cart1_x, cart1_y, cart2_x, cart2_y, cart3_x, cart3_y, cart4_x, cart4_y, 
                cart1_move, cart2_move, cart3_move, cart4_move, move_tick)
    begin
        cart1_x_next <= cart1_x;
        cart1_y_next <= cart1_y;
        cart2_x_next <= cart2_x;
        cart2_y_next <= cart2_y;
        cart3_x_next <= cart3_x;
        cart3_y_next <= cart3_y;
        cart4_x_next <= cart4_x;
        cart4_y_next <= cart4_y;
                
        cart1_move_next <= cart1_move;
        cart2_move_next <= cart2_move;
        cart3_move_next <= cart3_move;
        cart4_move_next <= cart4_move;
        
        -- cart 1: up-down, cart 2: down-up, cart 3: left-right, cart 4: right-left
        if move_tick = '1' then
        -- Cart 1 moving Up and down
            if cart1_move = '1' then
                if cart1_y < vres_len - cart_size - cart_speed then
                    cart1_y_next <= cart1_y + cart_speed;
                elsif cart1_y >= vres_len - cart_size - cart_speed then
                    cart1_y_next <= vres_len - cart_size;
                    cart1_move_next <= '0';
                end if;
            elsif cart1_move ='0' then 
                if cart1_y > cart_speed then
                    cart1_y_next <= cart1_y - cart_speed;
                elsif cart1_y <= cart_speed then
                    cart1_y_next <= 0;
                    cart1_move_next <='1';                            
                end if;
             end if; 
          -- Cart 2 moving down and upown
            if cart2_move = '1' then
                if cart2_y < vres_len - cart_size - cart_speed then
                    cart2_y_next <= cart2_y + cart_speed;
                elsif cart2_y >= vres_len - cart_size - cart_speed then
                    cart2_y_next <= vres_len - cart_size;
                    cart2_move_next <= '0';
                end if;
            elsif cart2_move ='0' then 
                if cart2_y > cart_speed then
                    cart2_y_next <= cart2_y - cart_speed;
                elsif cart2_y <= cart_speed then
                    cart2_y_next <= 0;
                    cart2_move_next <='1';                            
                end if;
             end if; 
        -- Cart 3 moving left and right
            if cart3_move ='1' then 
                if cart3_x < hres_len - cart_size - cart_speed then
                    cart3_x_next <= cart3_x + cart_speed;
                elsif cart3_x >= hres_len - cart_size - cart_speed then
                    cart3_x_next <= hres_len - cart_size;
                    cart3_move_next <='0';  
                end if;                                          
            elsif cart3_move ='0' then
                if cart3_x > cart_speed then
                    cart3_x_next <= cart3_x - cart_speed;         
                elsif cart3_x <= cart_speed then
                    cart3_x_next <= 0;
                    cart3_move_next <= '1'; 
                end if;    
            end if;                                                                                         
           -- Cart 4 moving right and left
            if cart4_move ='1' then 
                if cart4_x < hres_len - cart_size - cart_speed then
                    cart4_x_next <= cart4_x + cart_speed;
                elsif cart4_x >= hres_len - cart_size - cart_speed then
                    cart4_x_next <= hres_len - cart_size;
                    cart4_move_next <='0';  
                end if;                                          
            elsif cart4_move ='0' then
                if cart4_x > cart_speed then
                    cart4_x_next <= cart4_x - cart_speed;         
                elsif cart4_x <= cart_speed then
                    cart4_x_next <= 0;
                    cart4_move_next <= '1'; 
                end if;    
            end if;
        end if;                    
    end process;    
-- ======================================================================================================            
-- Collision: player hits carts 1 and 2 
-- Check whether the player's box overlaps either cart's box.
    touch_cart <= '1' when
        ((player_x_reg < cart1_x + cart_size) and
         (player_x_reg + PLAYER_SIZE > cart1_x) and
         (player_y_reg < cart1_y + cart_size) and
         (player_y_reg + PLAYER_SIZE > cart1_y))
        or
        ((player_x_reg < cart2_x + cart_size) and
         (player_x_reg + PLAYER_SIZE > cart2_x) and
         (player_y_reg < cart2_y + cart_size) and
         (player_y_reg + PLAYER_SIZE > cart2_y))
        or 
         ((player_x_reg < cart3_x + cart_size) and
         (player_x_reg + PLAYER_SIZE > cart3_x) and
         (player_y_reg < cart3_y + cart_size) and
         (player_y_reg + PLAYER_SIZE > cart3_y))
        or
        ((player_x_reg < cart4_x + cart_size) and
         (player_x_reg + PLAYER_SIZE > cart4_x) and
         (player_y_reg < cart4_y + cart_size) and
         (player_y_reg + PLAYER_SIZE > cart4_y))
        else '0';
    
    -- A hit lasts one clock cycle when contact begins. 
    -- Flash when player hits cart or flips on red meter instead of green
    cart_hit <= touch_cart and not touch_cart_reg;  
    flash_logic : process(flash, cart_hit, game_active, repair_miss)
    begin
        flash_next <= flash;
    
        if game_active = '1'and (cart_hit = '1' or repair_miss = '1') then
            flash_next <= flash_cycle;
        elsif flash > 0 then
            flash_next <= flash - 1;
        end if;
    end process;       

-- ======================================================================================================            
-- Adding Market Gates
    -- Decide how far the gate should open.
    gate_logic : process(gate_open_reg, repaired, time_up, pixel_x, pixel_y)
    begin
        gate_open_next <= gate_open_reg;
    
        if repaired = "1111" and time_up = '0' then
            if pixel_x = hres_len - 1 and pixel_y = vres_len - 1 then
                if gate_open_reg < gate_move then
                    gate_open_next <= gate_open_reg + 1;
                end if;
            end if;
        end if;
    end process;
    
    -- Store the gate position.
    gate_register : process(pixclk, rst)
    begin
        if rst = '1' then
            gate_open_reg <= 0;
        elsif rising_edge(pixclk) then
            gate_open_reg <= gate_open_next;
        end if;
    end process;
-- ======================================================================================================       
-- Under stall markers
    marker_green(0) <= '1' when mark1_pos >= stall_size / 2 else '0';
    marker_green(1) <= '1' when mark2_pos >= stall_size / 2 else '0';
    marker_green(2) <= '1' when mark3_pos >= stall_size / 2 else '0';
    marker_green(3) <= '1' when mark4_pos >= stall_size / 2 else '0';

    bar1_red <= '1' when (to_integer(pixel_x) >= stall1_x) and
                (to_integer(pixel_x) <  stall1_x + stall_size / 2) and
                (to_integer(pixel_y) >= stall1_y + stall_size + 2) and
                (to_integer(pixel_y) <  stall1_y + stall_size + 6)
                else '0';
    bar1_green <= '1' when   
                (to_integer(pixel_x) >= stall1_x + stall_size / 2) and
                (to_integer(pixel_x) <  stall1_x + stall_size) and
                (to_integer(pixel_y) >= stall1_y + stall_size + 2) and
                (to_integer(pixel_y) <  stall1_y + stall_size + 6) 
                else '0'; 
                   
    bar2_red <= '1' when (to_integer(pixel_x) >= stall2_x) and
                (to_integer(pixel_x) <  stall2_x + stall_size / 2) and
                (to_integer(pixel_y) >= stall2_y + stall_size + 2) and
                (to_integer(pixel_y) <  stall2_y + stall_size + 6)
                else '0';
    bar2_green <= '1' when   
                (to_integer(pixel_x) >= stall2_x + stall_size / 2) and
                (to_integer(pixel_x) <  stall2_x + stall_size) and
                (to_integer(pixel_y) >= stall2_y + stall_size + 2) and
                (to_integer(pixel_y) <  stall2_y + stall_size + 6) 
                else '0';                     
    
    bar3_red <= '1' when (to_integer(pixel_x) >= stall3_x) and
                (to_integer(pixel_x) <  stall3_x + stall_size / 2) and
                (to_integer(pixel_y) >= stall3_y + stall_size + 2) and
                (to_integer(pixel_y) <  stall3_y + stall_size + 6)
                else '0';
    bar3_green <= '1' when   
                (to_integer(pixel_x) >= stall3_x + stall_size / 2) and
                (to_integer(pixel_x) <  stall3_x + stall_size) and
                (to_integer(pixel_y) >= stall3_y + stall_size + 2) and
                (to_integer(pixel_y) <  stall3_y + stall_size + 6) 
                else '0';
                
    bar4_red <= '1' when 
                (to_integer(pixel_x) >= stall4_x) and
                (to_integer(pixel_x) <  stall4_x + stall_size / 2) and
                (to_integer(pixel_y) >= stall4_y + stall_size + 2) and
                (to_integer(pixel_y) <  stall4_y + stall_size + 6)
                else '0';
    bar4_green <= '1' when   
                (to_integer(pixel_x) >= stall4_x + stall_size / 2) and
                (to_integer(pixel_x) <  stall4_x + stall_size) and
                (to_integer(pixel_y) >= stall4_y + stall_size + 2) and
                (to_integer(pixel_y) <  stall4_y + stall_size + 6) 
                else '0';
                
    mark1 <= '1' when 
                (to_integer(pixel_x) >= stall1_x + mark1_pos - 1) and
                (to_integer(pixel_x) <  stall1_x + mark1_pos + 1) and
                (to_integer(pixel_y) >= stall1_y + stall_size + 1) and
                (to_integer(pixel_y) <  stall1_y + stall_size + 7)
                else '0';    
    mark2 <= '1' when 
                (to_integer(pixel_x) >= stall2_x + mark2_pos - 1) and
                (to_integer(pixel_x) <  stall2_x + mark2_pos + 1) and
                (to_integer(pixel_y) >= stall2_y + stall_size + 1) and
                (to_integer(pixel_y) <  stall2_y + stall_size + 7)
                else '0';           
    mark3 <= '1' when 
            (to_integer(pixel_x) >= stall3_x + mark3_pos - 1) and
            (to_integer(pixel_x) <  stall3_x + mark3_pos + 1) and
            (to_integer(pixel_y) >= stall3_y + stall_size + 1) and
            (to_integer(pixel_y) <  stall3_y + stall_size + 7)
            else '0'; 
    mark4 <= '1' when 
            (to_integer(pixel_x) >= stall4_x + mark4_pos - 1) and
            (to_integer(pixel_x) <  stall4_x + mark4_pos + 1) and
            (to_integer(pixel_y) >= stall4_y + stall_size + 1) and
            (to_integer(pixel_y) <  stall4_y + stall_size + 7)
            else '0';                    
            
-- move the marker
    -- Segment 1: Calculate the next positions.
    marker_logic : process(mark1_pos, mark2_pos, mark3_pos, mark4_pos,
                    repaired, near_stall, game_active, move_tick)
    begin
        -- each marker holds its current position.
        mark1_pos_next <= mark1_pos; mark2_pos_next <= mark2_pos;
        mark3_pos_next <= mark3_pos; mark4_pos_next <= mark4_pos;
        if game_active = '1' and move_tick = '1' then
        -- Stall 1
            if repaired(0) = '0' then
                if mark1_pos < stall_size - 1 then
                    mark1_pos_next <= mark1_pos + 1;
                elsif mark1_pos = stall_size - 1 then
                    mark1_pos_next <= 0;
                end if;
            end if;
        -- Stall 2
            if repaired(1) = '0' then
                if mark2_pos < stall_size - 1 then
                    mark2_pos_next <= mark2_pos + 1;
                elsif mark2_pos = stall_size - 1 then
                    mark2_pos_next <= 0;
                end if;
            end if;
        -- Stall 3
            if repaired(2) = '0' then
                if mark3_pos < stall_size - 1 then
                    mark3_pos_next <= mark3_pos + 1;
                elsif mark3_pos = stall_size - 1 then
                    mark3_pos_next <= 0;
                end if;
            end if;
    -- Stall 4
            if repaired(3) = '0' then
                if mark4_pos < stall_size - 1 then
                    mark4_pos_next <= mark4_pos + 1;
                elsif mark4_pos = stall_size - 1 then
                    mark4_pos_next <= 0;
                end if;
            end if;
        end if;
    end process;
    
-- ======================================================================================================
-- adding items to the background
-- add player
    video_data <= x"000000" when video_active = '0' else
 -- add flashing player
                  x"FFFFFF" when tri_player = '1' and flash>0 else
                  x"ff1493" when tri_player = '1' else
-- add timer warning               
                  x"FF0000" when timer_warn = '1' else  
-- add title, score, and timer
                  x"000000" when text_on = '1' or stall_label_on = '1' else                            
 -- add stall 1 - Orange stall
                stall1_color when 
                        (to_integer(pixel_x) >= stall1_x) and
                        (to_integer(pixel_x) < stall1_x + stall_size) and
                        (to_integer(pixel_y) >= stall1_y) and
                        (to_integer(pixel_y) < stall1_y + stall_size) else    
--add stall 2- Purple stall 
                stall2_color when 
                        (to_integer(pixel_x) >= stall2_x) and
                        (to_integer(pixel_x) < stall2_x + stall_size) and
                        (to_integer(pixel_y) >= stall2_y) and
                        (to_integer(pixel_y) < stall2_y + stall_size) else    
--add stall 3- Blue stall
                stall3_color when 
                        (to_integer(pixel_x) >= stall3_x) and
                        (to_integer(pixel_x) < stall3_x + stall_size) and
                        (to_integer(pixel_y) >= stall3_y) and
                        (to_integer(pixel_y) < stall3_y + stall_size) else  
--add stall 4- 195905  , change to 008000    when fixed  
                stall4_color when 
                        (to_integer(pixel_x) >= stall4_x) and
                        (to_integer(pixel_x) < stall4_x + stall_size) and
                        (to_integer(pixel_y) >= stall4_y) and
                        (to_integer(pixel_y) < stall4_y + stall_size) else                                                                  
--add carts
                x"ff0000" when roundCart1 = '1' or roundCart2 = '1'or                 
                               roundCart3 = '1' or roundCart4 = '1' else
-- add gates
                x"FFD54F" when gate_post_on = '1' else
                x"794628" when gate_panel_on = '1' else 
-- add black markers
                x"000000" when mark1 = '1' or mark2 ='1' or mark3 ='1' or mark4 ='1'else    
-- add red half of bar for stall 1
                x"FF0000" when bar1_red ='1' or bar2_red ='1' or bar3_red ='1' or bar4_red ='1' else
                x"00A000" when bar1_green='1' or bar2_green='1' or bar3_green='1' or bar4_green='1'else 
                                     
                x"b2ffff";  
                
-- ======================================================================================================            
-- Buttons keep updating even during reset.
    button_registers : process(rst,pixclk)
    begin
        if (rst = '1') then 
            buttons_stage1 <= (others => '0');
            buttons_stage2 <= (others => '0');
        elsif rising_edge(pixclk) then
            buttons_stage1 <= p_up & p_down & p_left & p_right;
            buttons_stage2 <= buttons_stage1;
        end if;
    end process;
    
    player_registers: process (pixclk, rst)
    begin
      if (rst = '1') then
        player_x_reg <= (hres_len-PLAYER_SIZE)/2;
        player_y_reg <= (vres_len-PLAYER_SIZE)/2;
                         
        cart1_x <= (hres_len - cart_size) / 2;
        cart1_y <= 0;
        cart1_move <= '1';  -- starts at the top, moves down
        cart2_x <= (hres_len - cart_size) / 2;
        cart2_y <= vres_len - cart_size;
        cart2_move <= '0';  -- starts at the bottom, moves up
        cart3_x <= 0;
        cart3_y <= (vres_len - cart_size) / 2;
        cart3_move <= '1';  -- starts on the left, moves right
        cart4_x <= hres_len - cart_size;
        cart4_y <= (vres_len - cart_size) / 2;
        cart4_move <= '0';  -- starts on the right, moves left
        
        touch_cart_reg <= '0';
        flash <=0;
        mark1_pos <= 0;
        mark2_pos <= 0;
        mark3_pos <= 0;
        mark4_pos <= 0;
        
      elsif rising_edge(pixclk) then
        player_x_reg <= player_x_next;
        player_y_reg <= player_y_next;
        
        cart1_x <= cart1_x_next;
        cart1_y <= cart1_y_next;
        cart2_x <= cart2_x_next;
        cart2_y <= cart2_y_next;
        cart3_x <= cart3_x_next;
        cart3_y <= cart3_y_next;
        cart4_x <= cart4_x_next;
        cart4_y <= cart4_y_next;
        
        cart1_move <= cart1_move_next;
        cart2_move <= cart2_move_next;
        cart3_move <= cart3_move_next;
        cart4_move <= cart4_move_next;
        
        mark1_pos <= mark1_pos_next;
        mark2_pos <= mark2_pos_next;
        mark3_pos <= mark3_pos_next;
        mark4_pos <= mark4_pos_next;
        
        touch_cart_reg <= touch_cart;
        flash <= flash_next;
      end if;
    end process;   
                       
end rtl;