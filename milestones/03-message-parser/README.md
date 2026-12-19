# Milestone 03 — Message Parser

## Overview

Bytes are useful, but a processor needs to know which bytes belong together. This milestone adds a small parser for a fixed four-byte message.

## Objective

Recognize messages in this format: start marker, command, value, checksum. The checksum is `command XOR value`, so it is easy to calculate in the testbench and host program.

## Implementation

- Add a parser state machine that collects the four fields in order.
- Ignore bytes until the start marker arrives.
- Check the checksum before declaring a message valid.
- Return `0x01` on a following dummy SPI byte for a valid message, or `0x00` for an invalid checksum.
- Turn the green LED on for a valid message and the red LED on for an invalid one.

## Files

- `top.sv` — connects the SPI receiver to the parser.
- `top_tb.sv` — sends valid messages and cases with a bad checksum or missing start marker.
- `spi_test.cpp` — host example that sends a complete message.

## Verification

Use the testbench waveform to follow the parser state, byte count, checksum, status response, and LEDs. Test `A5 01 2A 2B` as valid and `A5 01 2A 00` as invalid; the host then sends a dummy byte to read the status.

## Done when

Valid messages return status `0x01` and show green; a bad checksum returns `0x00` and shows red.