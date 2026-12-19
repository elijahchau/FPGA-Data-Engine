# Milestone 04 — Input FIFO

## Overview

The parser may produce messages faster than the processor can use them. A small FIFO gives the processor somewhere to hold messages temporarily.

## Objective

Store complete messages in a FIFO and make its empty and full behavior visible and testable.

## Implementation

- Add a FIFO with a small, fixed depth.
- Enqueue only when `message_valid` is asserted.
- Let the processor read a message when the FIFO is not empty.
- Detect full and empty conditions; keep the behavior simple and explicit.

## Files

- `top.sv` — connects the parser, FIFO, and a simple read-side placeholder.
- `message_parser.sv` — produces valid messages.
- `message_fifo.sv` — FIFO storage, pointers, and status signals.
- `top_tb.sv` — tests normal reads and writes, full, and empty behavior.

## Verification

Run more messages through the testbench than the processor reads. Inspect the FIFO pointers, occupancy (if exposed), full, and empty signals in GTKWave.

## Done when

Messages come out in the same order they went in, and the FIFO reports full and empty correctly without silently overwriting or inventing messages.
