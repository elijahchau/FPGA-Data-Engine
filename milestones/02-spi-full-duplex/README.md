# Milestone 02 — SPI Full Duplex

## Overview

SPI can send and receive at the same time. In this step, keep the test small: receive one byte and return one response byte on MISO during the same transfer.

## Objective

Add a transmit path to the receiver from Milestone 01 and verify both directions in simulation.

## Implementation

- The FPGA returns the byte received in the previous SPI transfer. The first transfer returns `0x00`.
- The host and FPGA use SPI mode 0: MOSI is sampled on rising SCK edges, and MISO changes on falling edges.
- Keep message parsing and FIFOs out of this milestone; first get one byte in and one byte out.

## Files

- `top.sv` — full-duplex SPI logic for this milestone.
- `top_tb.sv` — testbench that checks the initial `0x00` response and then the previous byte.
- `spi_test.cpp` — host-side transfer example that prints both the sent and received bytes.

## Verification

Run the testbench and inspect MOSI, MISO, SCK, and SS in GTKWave. The first transfer should receive `0x00`; the next should receive the first transfer's byte. Then try the same exchange with the host program and board.

## Done when

The testbench verifies simultaneous transmit and receive, and the host program reports the received byte for each transfer.
