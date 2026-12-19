# Milestone 06 — Integration and Results

## Overview

This is the bring-it-together step: connect the working pieces, run a complete test, and explain what the measurements show.

## Objective

Demonstrate the SPI-to-result path in simulation and, if the board and host are available, with a physical SPI transfer.

## Implementation

- Connect SPI receive, message parsing, FIFO buffering, and processing.
- Return a result over SPI using the full-duplex interface from Milestone 02.
- Keep a known-good simulation test so hardware debugging has a reference.
- Write down the design choices and measurement results in the project report.

## Files

- `top.sv` — integrated design for the final demonstration.
- `top_tb.sv` — end-to-end simulation and waveform generation.
- `spi_test.cpp` — host-side SPI example.
- `results.md` — latency, throughput, and design comparison notes.

## Verification

First run the end-to-end testbench and inspect the VCD in GTKWave. Then send a few known messages from the host and compare the returned results with the simulation.

## Done when

The complete path works in simulation, the final waveform is saved, and the report clearly states what was measured and how.
