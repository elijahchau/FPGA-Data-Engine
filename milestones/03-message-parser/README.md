# Milestone 03 — Message Parser

## Overview

Bytes are useful, but a processor needs to know which bytes belong together. This milestone adds a small parser for a fixed four-byte message.

## Objective

Recognize messages in this format: start marker, command, value, checksum. Use a simple XOR checksum so it is easy to calculate in the testbench and host program.

## Implementation

- Add a parser state machine that collects the four fields in order.
- Ignore bytes until the start marker arrives.
- Check the checksum before declaring a message valid.
- Produce a one-cycle `message_valid` signal only for a complete, valid message.

## Files

- `top.sv` — connects the SPI receiver to the parser.
- `message_parser.sv` — parser state machine.
- `top_tb.sv` — sends valid messages and cases with a bad checksum or missing start marker.
- `spi_test.cpp` — host example that sends a complete message.

## Verification

Use the testbench waveform to follow the parser state, byte count, checksum, and `message_valid` signal. Include both a valid message and at least one invalid message.

## Done when

Valid four-byte messages are accepted, while malformed messages do not produce `message_valid`.
