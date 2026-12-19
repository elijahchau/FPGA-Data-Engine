# Milestone 05 — Message Processor

## Overview

Milestone 04 queued `{command, value}` messages but did not do useful work with them. This milestone processes each popped message and compares a sequential design with a small pipeline.

## Objective

Process a command/value pair, preserve FIFO order, and measure both result latency and sustained throughput.

## Operations

- Command `0x01`: increment the value by one (8-bit wraparound).
- Command `0x02`: double the value (8-bit wraparound).
- Command `0x03`: XOR the value with `0x5A`.
- Other command values produce `0xFF`.

## Implementation

- The sequential processor decodes and computes one message at a time.
- The pipeline has three stages: capture/decode, execute, and register the result. It can accept one message per clock when its output is being consumed.
- The top-level FIFO feeds the pipeline when the host sends `0xF0` (pop).
- After a pop, the host sends `0xF1` and a dummy byte to read the latest result.
- Results are 8 bits; arithmetic wraps around modulo 256.

## Status and files

- `0x03` — message popped and sent to the processor.
- `0x04` — FIFO was empty.
- `0xF1` — request the most recent processed result; the following dummy-byte response is the result (`0xFF` if none is ready).
- `top.sv` — SPI parser, FIFO, and pipelined processor connection.
- `top_tb.sv` — verifies FIFO-to-result behavior and compares processor outputs.
- `spi_test.cpp` — exercises the FIFO and reads processed results from the Raspberry Pi.

## Verification

Use the testbench to feed the same messages to both processor implementations. Check that their results match, then compare how many clock cycles each takes to produce a batch. The top-level SPI test also fills the FIFO, checks the full/empty statuses, pops messages, and reads their results.

## Done when

Both implementations produce the expected results in order, and the testbench shows that the pipeline sustains a higher throughput than the sequential processor.
