# Milestone 01 - SPI Receive
## Established SPI communication between a Raspberry Pi 5 and the iCE40 UltraPlus Breakout Board.

### Overview
The Raspberry Pi 5 sends an 8-bit packet over SPI using spi_test.cpp. The FPGA, running top.sv, receives and decodes the packet. If the received byte matches 0xA5 at each rising edge, the FPGA toggles the green LED on the UltraPlus breakout board.

### Objective
Establish a working SPI receive interface and verify successful communication between the Raspberry Pi and FPGA through a physical LED indicator.

### Implementation
- Raspberry Pi 5
- iCE40 UltraPlus FPGA Breakout Board
- SPI connections (SCK, MOSI, SS, GND)

### Result
Demonstrated SPI communication from the Raspberry Pi 5 to the FPGA with byte validation and LED feedback.