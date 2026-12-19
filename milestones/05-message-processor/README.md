# Milestone 05 — Message Processor

## Overview

Now give each valid message a simple job. Keep the operation small so the design and timing results are easy to understand.

## Objective

Process a command and value from the FIFO, then compare a straightforward sequential design with a small pipelined design.

## Implementation

- Choose a simple operation, such as adding a fixed amount to the message value.
- Start with one processing lane; multiple workers and arbitration can stay optional.
- Record when a message enters and when its result becomes available.
- Build a pipelined version of the same operation for comparison.

## Files

- `top.sv` — connects the FIFO and processor.
- `message_processor.sv` — sequential processing version.
- `message_processor_pipeline.sv` — pipelined version of the same operation.
- `top_tb.sv` — sends a known set of messages and checks the results.

## Verification

Check that both versions produce the same results. Use the testbench to measure latency and how many messages each version can finish over a fixed number of clock cycles.

## Done when

The outputs match the expected values, and the project has a small, repeatable comparison of sequential versus pipelined processing.
