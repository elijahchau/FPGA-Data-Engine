`timescale 1ns/1ps

module top_tb;
    reg clk = 0;
    reg sck = 0;
    reg mosi = 0;
    reg ss = 1;

    wire miso;
    wire led_green;
    wire led_red;

    top dut (
        .clk(clk),
        .sck(sck),
        .mosi(mosi),
        .ss(ss),
        .miso(miso),
        .led_green(led_green),
        .led_red(led_red)
    );

    always #5 clk = ~clk;

    reg sequential_input_valid = 0;
    reg [7:0] sequential_command = 0;
    reg [7:0] sequential_value = 0;
    wire sequential_output_valid;
    wire [7:0] sequential_result;

    reg pipeline_input_valid = 0;
    reg [7:0] pipeline_command = 0;
    reg [7:0] pipeline_value = 0;
    wire pipeline_output_valid;
    wire [7:0] pipeline_result;

    message_processor #(.PIPELINED(0)) sequential_reference (
        .clk(clk),
        .input_valid(sequential_input_valid),
        .command(sequential_command),
        .value(sequential_value),
        .output_valid(sequential_output_valid),
        .result(sequential_result)
    );

    message_processor #(.PIPELINED(1)) pipeline_reference (
        .clk(clk),
        .input_valid(pipeline_input_valid),
        .command(pipeline_command),
        .value(pipeline_value),
        .output_valid(pipeline_output_valid),
        .result(pipeline_result)
    );

    reg [7:0] pipeline_results [0:3];
    integer pipeline_result_count = 0;
    integer cycle_count = 0;

    always @(posedge clk) begin
        cycle_count <= cycle_count + 1;
        if (pipeline_output_valid) begin
            pipeline_results[pipeline_result_count] <= pipeline_result;
            pipeline_result_count <= pipeline_result_count + 1;
        end
    end

    task transfer_byte(input [7:0] tx_byte, output reg [7:0] rx_byte);
        integer i;
        begin
            ss = 0;
            repeat (5) @(posedge clk);

            for (i = 7; i >= 0; i = i - 1) begin
                mosi = tx_byte[i];
                repeat (5) @(posedge clk);

                sck = 1;
                repeat (2) @(posedge clk);
                rx_byte[i] = miso;
                repeat (3) @(posedge clk);

                sck = 0;
                repeat (5) @(posedge clk);
            end

            ss = 1;
            repeat (5) @(posedge clk);
        end
    endtask

    task send_message(
        input [7:0] command,
        input [7:0] value,
        input [7:0] checksum,
        output reg [7:0] status
    );
        reg [7:0] ignored;
        begin
            transfer_byte(8'hA5, ignored);
            transfer_byte(command, ignored);
            transfer_byte(value, ignored);
            transfer_byte(checksum, ignored);
            transfer_byte(8'h00, status);
        end
    endtask

    task pop_message(output reg [7:0] status);
        reg [7:0] ignored;
        begin
            transfer_byte(8'hF0, ignored);
            transfer_byte(8'h00, status);
        end
    endtask

    task read_result(output reg [7:0] result_value);
        reg [7:0] ignored;
        begin
            transfer_byte(8'hF1, ignored);
            transfer_byte(8'h00, result_value);
        end
    endtask

    task run_sequential(
        input [7:0] command,
        input [7:0] value,
        input [7:0] expected
    );
        begin
            @(negedge clk);
            sequential_command = command;
            sequential_value = value;
            sequential_input_valid = 1;
            @(negedge clk);
            sequential_input_valid = 0;
            wait (sequential_output_valid);
            if (sequential_result !== expected)
                $fatal(1, "Sequential result mismatch: expected %02h, got %02h",
                       expected, sequential_result);
            @(negedge clk);
        end
    endtask

    reg [7:0] status;
    reg [7:0] result_value;
    reg [7:0] commands [0:3];
    reg [7:0] values [0:3];
    reg [7:0] expected_results [0:3];
    integer pipeline_start_cycle;
    integer pipeline_end_cycle;
    integer sequential_start_cycle;
    integer sequential_end_cycle;
    integer i;

    initial begin
        $dumpfile("spi_message_processor.vcd");
        $dumpvars(0, top_tb);

        commands[0] = 8'h01; values[0] = 8'h10; expected_results[0] = 8'h11;
        commands[1] = 8'h02; values[1] = 8'h11; expected_results[1] = 8'h22;
        commands[2] = 8'h03; values[2] = 8'h20; expected_results[2] = 8'h7A;
        commands[3] = 8'h01; values[3] = 8'hFF; expected_results[3] = 8'h00;

        if (!dut.fifo_empty)
            $fatal(1, "FIFO should start empty");

        pop_message(status);
        if (status !== 8'h04)
            $fatal(1, "Empty-pop status should be 0x04");

        send_message(8'h20, 8'h30, 8'h00, status);
        if (status !== 8'h00)
            $fatal(1, "Bad-checksum status should be 0x00");

        for (i = 0; i < 4; i = i + 1) begin
            send_message(commands[i], values[i], commands[i] ^ values[i], status);
            if (status !== 8'h01)
                $fatal(1, "Message %0d should enqueue", i);
        end

        if (dut.fifo_count !== 4 || !dut.fifo_full)
            $fatal(1, "FIFO should be full after four accepted messages");

        send_message(8'h02, 8'h40, 8'h42, status);
        if (status !== 8'h02)
            $fatal(1, "Fifth message should be rejected as full");

        for (i = 0; i < 4; i = i + 1) begin
            pop_message(status);
            if (status !== 8'h03)
                $fatal(1, "FIFO pop should succeed");
            read_result(result_value);
            if (result_value !== expected_results[i])
                $fatal(1, "Integrated result mismatch at item %0d: expected %02h, got %02h",
                       i, expected_results[i], result_value);
        end

        pop_message(status);
        if (status !== 8'h04)
            $fatal(1, "Pop from empty FIFO should return 0x04");

        pipeline_start_cycle = cycle_count;
        for (i = 0; i < 4; i = i + 1) begin
            @(negedge clk);
            pipeline_input_valid = 1;
            pipeline_command = commands[i];
            pipeline_value = values[i];
        end
        @(negedge clk);
        pipeline_input_valid = 0;
        wait (pipeline_result_count == 4);
        pipeline_end_cycle = cycle_count;

        for (i = 0; i < 4; i = i + 1) begin
            if (pipeline_results[i] !== expected_results[i])
                $fatal(1, "Pipelined result mismatch at item %0d", i);
        end

        sequential_start_cycle = cycle_count;
        for (i = 0; i < 4; i = i + 1)
            run_sequential(commands[i], values[i], expected_results[i]);
        sequential_end_cycle = cycle_count;

        $display("Pipeline: 4 messages in %0d cycles",
                 pipeline_end_cycle - pipeline_start_cycle);
        $display("Sequential: 4 messages in %0d cycles",
                 sequential_end_cycle - sequential_start_cycle);
        $display("Milestone 05 processor test passed.");
        $finish;
    end
endmodule
