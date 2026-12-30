----------------------------------------------------------------------------------
-- Engineer: Chiamaka Onwude
-- Create Date: 11/10/2026
-- Module Name: Top - Behavioral 
-- Project Name: Market Lights
----------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity game_text is
  Port ( pixel_x : in  unsigned(9 downto 0);
        pixel_y : in  unsigned(9 downto 0);
        text_on: out std_logic; 
        --timer
        clk : in  std_logic;  -- Connect to pixclk: 25 MHz
        rst : in  std_logic;
        repaired   : in std_logic_vector(3 downto 0);
        game_active : out std_logic;
        timer_warn : out std_logic;
        time_up  : out std_logic;
        --cart collision
        cart_hit : in std_logic
        );
end game_text;

architecture Behavioral of game_text is
    --title 
    constant title : string := "MARKET LIGHTS";
    constant title_x : integer := 16;
    constant title_y : integer := 16;
    constant text_scale : integer := 2;
    signal title_pixels : std_logic;
    --timer
    subtype font_pattern is std_logic_vector(63 downto 0);
    constant CLOCK_HZ      : integer := 25_000_000;
    constant START_SECONDS : integer := 180; -- count for 60 seconds for 3 minutes
    constant TIMER_X : integer := 256;
    constant TIMER_Y : integer := 16;
    signal sec_count : integer range 0 to CLOCK_HZ-1 := 0;
    signal sec_count_next : integer range 0 to CLOCK_HZ-1;
    signal sec_left : integer range 0 to START_SECONDS := START_SECONDS;
    signal sec_left_next : integer range 0 to START_SECONDS;
    signal timer_pixels : std_logic;
    -- game states
    type game_state is (Playing, Won, Lost);
    signal state_reg  : game_state := Playing;
    signal state_next : game_state;
    signal playing_en : std_logic;
    --scoring
    constant score_x : integer := 480;
    constant score_y : integer := 16;

signal score_pixels : std_logic;

    function title_font(letter : character) return 
    font_pattern is
begin
case letter is
            when 'A' =>
                return "00011000" & "00100100" & "01000010" & "01000010" &
                        "01111110" & "01000010" & "01000010" & "00000000";
            when 'C' =>
                return "00111100" & "01000010" & "01000000" & "01000000" &
                        "01000000" & "01000010" & "00111100" & "00000000";
            when 'D' =>
                return "01111000" & "01000100" & "01000010" & "01000010" &
                        "01000010" & "01000100" & "01111000" & "00000000";
           when 'E' =>
                return "01111110" & "01000000" & "01000000" & "01111100" &
                        "01000000" & "01000000" & "01111110" & "00000000";
            when 'G' =>
                return "00111100" & "01000010" & "01000000" & "01001110" &
                        "01000010" & "01000010" & "00111100" & "00000000";
            when 'H' =>
                return "01000010" & "01000010" & "01000010" & "01111110" &
                        "01000010" & "01000010" & "01000010" & "00000000";
            when 'I' =>
                return "00111110" & "00001000" & "00001000" & "00001000" &
                        "00001000" & "00001000" & "00111110" & "00000000";
            when 'K' =>
                return "01000010" & "01000100" & "01001000" & "01110000" &
                        "01001000" & "01000100" & "01000010" & "00000000";
            when 'L' =>
                return "01000000" & "01000000" & "01000000" & "01000000" &
                        "01000000" & "01000000" & "01111110" & "00000000";
            when 'M' =>
                return "01000010" & "01100110" & "01011010" & "01011010" &
                        "01000010" & "01000010" & "01000010" & "00000000";
            when 'N' =>
                return "01000010" & "01100010" & "01010010" & "01001010" &
                       "01000110" & "01000010" & "01000010" & "00000000";
           when 'O' =>
                return "00111100" & "01000010" & "01000010" & "01000010" &
                       "01000010" & "01000010" & "00111100" & "00000000";                
            when 'P' =>
                return "01111100" & "01000010" & "01000010" & "01111100" &
                        "01000000" & "01000000" & "01000000" & "00000000";
           when 'R' =>
                return "01111100" & "01000010" & "01000010" & "01111100" &
                        "01001000" & "01000100" & "01000010" & "00000000";
            when 'S' =>
                return "00111100" & "01000010" & "01000000" & "00111100" &
                       "00000010" & "01000010" & "00111100" & "00000000";
            when 'T' =>
                return "01111111" & "00001000" & "00001000" & "00001000" &
                        "00001000" & "00001000" & "00001000" & "00000000";
            when 'U' =>
                return "01000010" & "01000010" & "01000010" & "01000010" &
                        "01000010" & "01000010" & "00111100" & "00000000";
            when 'V' =>
                return "01000010" & "01000010" & "01000010" & "01000010" &
                       "00100100" & "00100100" & "00011000" & "00000000";
           when 'W' =>
                return "01000010" & "01000010" & "01000010" & "01011010" &
                       "01011010" & "01100110" & "01000010" & "00000000";
           when 'Y' =>
                return "01000010" & "01000010" & "00100100" & "00011000" &
                       "00011000" & "00011000" & "00011000" & "00000000";    
           when '!' =>
                return "00011000" & "00011000" & "00011000" & "00011000" &
                        "00011000" & "00000000" & "00011000" & "00000000";                         
                                  
-- for clocks
            when '0' =>
                return "00111100" & "01000010" & "01000110" & "01001010" &
                       "01010010" & "01100010" & "00111100" & "00000000";
            
            when '1' =>
                return "00001000" & "00011000" & "00001000" & "00001000" &
                       "00001000" & "00001000" & "00111110" & "00000000";
            
            when '2' =>
                return "00111100" & "01000010" & "00000010" & "00001100" &
                       "00110000" & "01000000" & "01111110" & "00000000";
            
            when '3' =>
                return "00111100" & "01000010" & "00000010" & "00011100" &
                       "00000010" & "01000010" & "00111100" & "00000000";
            
            when '4' =>
                return "00000100" & "00001100" & "00010100" & "00100100" &
                       "01111110" & "00000100" & "00000100" & "00000000";
            
            when '5' =>
                return "01111110" & "01000000" & "01000000" & "01111100" &
                       "00000010" & "01000010" & "00111100" & "00000000";
            
            when '6' =>
                return "00111100" & "01000000" & "01000000" & "01111100" &
                       "01000010" & "01000010" & "00111100" & "00000000";
            
            when '7' =>
                return "01111110" & "00000010" & "00000100" & "00001000" &
                       "00010000" & "00010000" & "00010000" & "00000000";
            
            when '8' =>
                return "00111100" & "01000010" & "01000010" & "00111100" &
                       "01000010" & "01000010" & "00111100" & "00000000";
            
            when '9' =>
                return "00111100" & "01000010" & "01000010" & "00111110" &
                       "00000010" & "00000010" & "00111100" & "00000000";
            
            when ':' =>
                return "00000000" & "00011000" & "00011000" & "00000000" &
                       "00011000" & "00011000" & "00000000" & "00000000";
            when others =>
                return (others => '0');
        end case;
    end function;
-- choose a centered line to set win/lose and game over
    signal result_pixels : std_logic;
    
    function centered_line(
        message : string;
        x, y    : integer;  -- current screen pixel
        top_y   : integer;   -- where this line starts
        center_x : integer := 320
        ) 
        return std_logic is
            constant LINE_WIDTH : integer := message'length * 8 * text_scale;
            constant LEFT_X     : integer := (640 - LINE_WIDTH) / 2;
        
            variable local_x, local_y : integer;
            variable pattern          : font_pattern;
        begin
            if x >= LEFT_X and x < LEFT_X + LINE_WIDTH and
               y >= top_y  and y < top_y + 8 * text_scale then
        
                local_x := (x - LEFT_X) / text_scale;
                local_y := (y - top_y) / text_scale;
                pattern := title_font(message(message'low + local_x / 8));
                return pattern(63 - local_y * 8 - (local_x mod 8));
            end if;
    
        return '0';
    end function;

-- ======================================================================================================            
begin
    process(pixel_x, pixel_y)
        variable x, y               : integer;
        variable local_x, local_y   : integer;
        variable letter_index      : integer;
        variable row_number        : integer;
        variable col_number        : integer;
        variable pattern           : font_pattern;
    begin
        title_pixels <= '0';

        x := to_integer(pixel_x);
        y := to_integer(pixel_y);

        local_x := 0;
        local_y := 0;
        letter_index := 0;
        row_number := 0;
        col_number := 0;
        pattern := (others => '0');

        if (x >= title_x) and
           (x < title_x + title'length * 8 * text_scale) and
           (y >= title_y) and
           (y < title_y + 8 * text_scale) then

            local_x := (x - title_x) / text_scale;
            local_y := (y - title_y) / text_scale;

            letter_index := local_x / 8;
            col_number := local_x mod 8;
            row_number := local_y;

            pattern := title_font(title(letter_index + 1));

            title_pixels <= pattern(
                63 - row_number * 8 - col_number
            );
        end if;
    end process;

-- ======================================================================================================            
 -- Game Timer
 -- Draw black wherever either the title or timer has a font pixel.
    text_on <= title_pixels or timer_pixels or result_pixels or score_pixels;
    time_up <= '1' when sec_left = 0 else '0';

    -- Calculate the next timer values.
    timer_logic : process(sec_count, sec_left, playing_en, cart_hit)
        -- seconds to deduct if playr hits cart
        variable ded_secs : integer range 0 to 11; 
    begin
        sec_count_next <= sec_count;
        sec_left_next <= sec_left;
        ded_secs := 0;
    
        if playing_en = '1' and sec_left > 0 then
    -- normal countdown
            if sec_count = CLOCK_HZ - 1 then
                sec_count_next <= 0;
                ded_secs := 1;
    
            elsif sec_count < CLOCK_HZ - 1 then
                sec_count_next <= sec_count + 1;
            end if;  
      -- collision countdown. stop deduction at 00:00
            if cart_hit ='1' then
                ded_secs := ded_secs + 10;
             end if;
             if ded_secs >= sec_left then
                sec_left_next <= 0;
              elsif ded_secs > 0 then
                sec_left_next <= sec_left - ded_secs;
              end if;               
        end if;
    end process;
    
    -- Store timer values.
    timer_registers : process(clk, rst)
    begin
        if rst = '1' then
            sec_count <= 0;
            sec_left <= START_SECONDS;
    
        elsif rising_edge(clk) then
            sec_count <= sec_count_next;
            sec_left <= sec_left_next;
        end if;
    end process;
    
    -- Draw "TIME: MM:SS".
    draw_timer : process(pixel_x, pixel_y, sec_left)
        variable x, y          : integer;
        variable local_x       : integer;
        variable row_number    : integer;
        variable col_number    : integer;
        variable letter_index  : integer;
        variable minutes       : integer;
        variable seconds       : integer;
        variable letter        : character;
        variable pattern       : font_pattern;
    begin
        timer_pixels <= '0';
    
        x := to_integer(pixel_x);
        y := to_integer(pixel_y);
    
        local_x := 0;
        row_number := 0;
        col_number := 0;
        letter_index := 0;
        letter := ' ';
        pattern := (others => '0');
    
        minutes := sec_left / 60;
        seconds := sec_left mod 60;
    
        -- Eleven characters, each 8 pixels wide before scaling.
        if (x >= TIMER_X) and
           (x < TIMER_X + 11 * 8 * text_scale) and
           (y >= TIMER_Y) and
           (y < TIMER_Y + 8 * text_scale) then
    
            local_x := (x - TIMER_X) / text_scale;
            row_number := (y - TIMER_Y) / text_scale;
            col_number := local_x mod 8;
            letter_index := local_x / 8;
    
            case letter_index is
                when 0 => letter := 'T';
                when 1 => letter := 'I';
                when 2 => letter := 'M';
                when 3 => letter := 'E';
                when 4 => letter := ':';
                when 5 => letter := ' ';
    
                when 6 =>
                    letter := character'val( character'pos('0') + minutes / 10);
    
                when 7 =>
                    letter := character'val(character'pos('0') + minutes mod 10);
    
                when 8 => letter := ':';
    
                when 9 =>
                    letter := character'val(character'pos('0') + seconds / 10);
    
                when 10 =>
                    letter := character'val(character'pos('0') + seconds mod 10);
    
                when others => letter := ' ';
            end case;
    
            pattern := title_font(letter);
            timer_pixels <= pattern(63 - row_number * 8 - col_number);
        end if;
    end process;
    --warn the user when 60 seconds left
    timer_warn <= '1'
    when sec_left <= 60 and timer_pixels = '1'
    else '0';
 
-- ======================================================================================================            
--Scoring 
    draw_score : process(pixel_x, pixel_y, repaired)
        variable stalls_fixed : integer range 0 to 4;
        variable score_text   : string(1 to 9);
        variable x, y         : integer;
        variable local_x      : integer;
        variable row, col     : integer;
        variable pattern      : font_pattern;
    begin
        -- Count the stalls whose repaired bit is '1'.
        stalls_fixed := 0;
        for i in repaired'range loop
            if repaired(i) = '1' then
                stalls_fixed := stalls_fixed + 1;
            end if;
        end loop;
    
        -- Each stall is worth 10 points.
        case stalls_fixed is
            when 0 => score_text := "SCORE: 00";
            when 1 => score_text := "SCORE: 10";
            when 2 => score_text := "SCORE: 20";
            when 3 => score_text := "SCORE: 30";
            when 4 => score_text := "SCORE: 40";
        end case;
    
        -- Draw the score using the same font as the timer.
        x := to_integer(pixel_x);
        y := to_integer(pixel_y);
        score_pixels <= '0';
        -- normal score
        if x >= SCORE_X and x < SCORE_X + score_text'length * 8 * text_scale and
           y >= SCORE_Y and y < SCORE_Y + 8 * text_scale then
    
            local_x := (x - SCORE_X) / text_scale;
            row := (y - SCORE_Y) / text_scale;
            col := local_x mod 8;
    
            pattern := title_font(score_text(1 + local_x / 8));
            score_pixels <= pattern(63 - row * 8 - col);
        end if;
        
    end process;
-- ======================================================================================================            
-- Win Vs Lose logic using FSM
-- Decide the next game state.
    game_state_logic : process(state_reg, sec_left, repaired)
    begin
        state_next <= state_reg;
        if state_reg = playing then
            if sec_left = 0 then
                state_next <= Lost;
            elsif repaired = "1111" then
                state_next <= WON;
            end if;
        end if;
    end process;
-- Remember the game state.
    game_state_register : process(clk, rst)
    begin
        if rst = '1' then
            state_reg <= Playing;
        elsif rising_edge(clk) then
            state_reg <= state_next;
        end if;
    end process;
    
    -- Stop gameplay as soon as either ending condition is reached.
    playing_en <= '1' when state_reg = PLAYING
                       and sec_left > 0
                       and repaired /= "1111" --not equal to 
                  else '0';
    
    game_active <= playing_en;
-- write result on the screen
draw_result : process(pixel_x, pixel_y, state_reg)
    variable x, y : integer;
begin
    x := to_integer(pixel_x);
    y := to_integer(pixel_y);
    result_pixels <= '0';

    case state_reg is
        when PLAYING =>
            null;  -- No end message during gameplay
        when WON =>
            result_pixels <= centered_line("YOU WIN!", x, y, 220) or
                             centered_line("MARKET OPEN!", x, y, 244);
        when LOST =>
            result_pixels <= centered_line("YOU LOSE!", x, y, 220) or
                             centered_line("MARKET CLOSED!", x, y, 244);
    end case;
end process;    
   

end Behavioral;
