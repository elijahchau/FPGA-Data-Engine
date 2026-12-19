# Project 2 — Simple SPI Streaming Processor

## Overview

Build a small FPGA system that receives bytes over SPI, groups them into simple messages, buffers them, and performs one useful operation. The Raspberry Pi (or a simulation testbench) acts as the SPI master; the iCE40 board receives the data and sends results back.

The original idea had a lot of ambitious pieces at once. This version keeps the core learning goals—SPI, message parsing, buffering, and processing—but takes them one step at a time. We’ll start with one byte and one processing lane. No market-data format, multiple workers, or arbitration is needed for the first working version.

## Milestones

Each milestone has its own folder and README. Keep that milestone’s RTL, testbench, and host-side example together in the same folder.

1. [01 — SPI receive](milestones/01-spi-receive/README.md): receive one byte and recognize a test value.
2. [02 — SPI full duplex](milestones/02-spi-full-duplex/README.md): send a response byte back while receiving.
3. [03 — Message parser](milestones/03-message-parser/README.md): group bytes into a small, fixed-format message.
4. [04 — Input FIFO](milestones/04-input-fifo/README.md): buffer messages and handle full and empty conditions.
5. [05 — Message processor](milestones/05-message-processor/README.md): process messages and compare simple sequential and pipelined designs.
6. [06 — Integration and results](milestones/06-integration/README.md): connect the pieces, test on hardware, and report measurements.

## Keep the first version manageable

- Use a small four-byte message: start marker, command, value, and checksum.
- Start with one FIFO and one processing lane.
- Use simulation to check each milestone before trying it on the board.
- Treat more message types, multiple processing lanes, and advanced flow control as optional extensions—not prerequisites for finishing the project.

## Suggested final demonstration

Send a few messages from the host, have the FPGA validate and process them, and return a result. Show the simulation waveform and a short table comparing the processing latency and throughput of the sequential and pipelined versions.
