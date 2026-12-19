# Milestone 04 — Input FIFO

## Overview

The parser may produce messages faster than the processor can use them. A small FIFO gives the processor somewhere to hold messages temporarily.

## Objective

Store complete messages in a FIFO and make its empty and full behavior visible and testable.

## Implementation

- The FIFO holds four 16-bit messages: `{command, value}`.
- A valid `A5, command, value, command XOR value` frame is enqueued if space is available.
- The host reads a one-byte status on a following dummy transfer: `01` = enqueued, `00` = bad checksum, `02` = FIFO full.
- The host sends `F0` to pop the oldest message, then a dummy byte to read status: `03` = popped, `04` = FIFO empty.
- `fifo_read_data` is the simple processor-side read register; the testbench checks that messages leave in order.

## Files

- `top.sv` — connects SPI, the parser, the four-entry FIFO, and its status/read path.
- `top_tb.sv` — tests valid and invalid frames, FIFO full and empty, and read order.
- `spi_test.cpp` — fills the FIFO, checks the full response, and drains it from the Raspberry Pi.

## Verification

Run the testbench with Icarus Verilog and inspect `fifo_count`, the read/write pointers, `fifo_full`, `fifo_empty`, and `fifo_read_data` in GTKWave. The hardware host test sends five messages into the four-entry FIFO, then pops the four accepted messages.

## Done when

The FIFO preserves message order, rejects writes while full, reports empty pops, and returns the documented status codes without silently overwriting messages.
