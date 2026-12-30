# Market-Lights
You have three minutes to reopen a night market. Guide the electrician past four delivery carts and restore power to all four stalls. Each repair takes a well-timed flip of a physical switch on the Zybo Z7-10 FPGA board.

## Gameplay Preview
![Market Lights Gameplay]([images/market-lights.jpeg](https://github.com/StephanieddQ1/Market-Lights/blob/main/MarketLights%20sc.jpg))

## Video Demonstration

PASTE_YOUR_GITHUB_VIDEO_ATTACHMENT_URL_HERE

## Game Objective
Restore power to all four stalls before the time is up so the market reopens.

#How to play
1. Start with all four switches down. Use the buttons to move the purple triangle inside a numbered stall.
2. Watch the moving marker beneath the stall. Flip the matching switch up while the marker is in the green zone. If you miss, lower the switch and try again.
3. Avoid the red carts. Each new collision costs 10 seconds. Staying in contact counts as one hit, and you keep your points.
4. Earn 10 points per stall. Reach 40 before the timer hits zero and the gate slides open. If time runs out first, the market stays closed.

# Board Controls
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

#How the hardware works
I built Market Lights in VHDL using Vivado for the Digilent Zybo Z7-10. The FPGA generates a 640 × 480 HDMI picture, including the market, moving characters, repair meters and bitmap text.

A single switch flip shows how the game logic fits together. The repair circuit detects a low-to-high transition and checks the player’s position and the meter at that instant. A successful repair sets one of four stored bits. That bit brightens the stall and contributes 10 points to the score. Counting the bits prevents a second repair from earning extra points.

A finite state machine tracks Playing, Won and Lost. The four repair bits and the countdown determine the outcome. Both endings stop movement, but only a win opens the gate.

#Credits
Designed by Chiamaka Onwude for Intermediate Logic Design (ECE 338/595), University of New Mexico. The HDMI output design builds on Furkan Cayci’s vhdl-hdmi-out.
