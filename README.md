# Market-Lights
You have three minutes to reopen a night market. Guide the electrician past four delivery carts and restore power to all four stalls. Each repair takes a well-timed flip of a physical switch on the Zybo Z7-10 FPGA board.

## Gameplay Preview
![Market Lights Layout](media/MarketLights.jpg)

## Zybo Z710 SoC Board
![FPGA Board](media/z710_board.jpg)


## Game Objective
Restore power to all four stalls before the time is up so the market reopens.

##How to play
1. Start with all four switches down. Use the buttons to move the purple triangle inside a numbered stall.
2. Watch the moving marker beneath the stall. Flip the matching switch up while the marker is in the green zone. If you miss, lower the switch and try again.
3. Avoid the red carts. Each new collision costs 10 seconds. Staying in contact counts as one hit, and you keep your points.
4. Earn 10 points per stall. Reach 40 before the timer hits zero and the gate slides open. If time runs out first, the market stays closed.

## Board Controls
| Control | Action |
|---------|--------|
| BTN0 | Move left |
| BTN1 | Move right |
| BTN2 | Move up |
| BTN3 | Move down |
| SW0 | Repair Stall 1 |
| SW1 | Repair Stall 2 |
| SW2 | Repair Stall 3 |
| SW3 | Repair Stall 4 |
| BTN0 + BTN1 | Restart the game |

##Hardware Implementation

Market Lights is implemented in VHDL using Xilinx Vivado on the Digilent Zybo Z7-10 FPGA. The design integrates several hardware modules that operate concurrently to manage game mechanics and generate real-time HDMI graphics.
1. **HDMI and Graphics Rendering**: A clock generator, video timing generator, and TMDS encoder produce a 640 × 480 display. Pixel coordinates determine the appearance of game objects, animations, and bitmap text.
2. **Player Movement and Input Synchronization**: Two-stage registers synchronize physical button and switch inputs. Coordinate registers support multidirectional movement and enforce screen boundaries.
3. **Collision Detection**: Coordinate comparisons detect contact between the electrician and moving carts. Edge detection ensures each collision incurs a single time penalty.
4. **Stall Repair and Scoring**: Switch transitions, player coordinates, and repair-meter positions determine successful repairs. Individual status bits track progress and prevent duplicate scoring.
5. **Game State Management**: A finite state machine controls the Playing, Won, and Lost states based on repair progress and the countdown timer.
6. **Sequential and Combinational Logic**: The design uses two-segment VHDL to separate combinational next-state calculations from clocked register updates.



## Video Demonstration

https://github.com/user-attachments/assets/8a197708-ad11-41d2-a970-e1e404d1ae53

Designed by Chiamaka Onwude for Intermediate Logic Design, University of New Mexico. 

The HDMI output design builds on Furkan Cayci’s [vhdl-hdmi-out](https://github.com/fcayci/vhdl-hdmi-out)
