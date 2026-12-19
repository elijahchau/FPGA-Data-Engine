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
        input [7:0] command_byte,
        input [7:0] value_byte,
        input [7:0] checksum,
        output reg [7:0] status
    );
        reg [7:0] ignored;
        begin
            transfer_byte(8'hA5, ignored);
            transfer_byte(command_byte, ignored);
            transfer_byte(value_byte, ignored);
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

    reg [7:0] status;

    initial begin
        $dumpfile("spi_input_fifo.vcd");
        $dumpvars(0, top_tb);

        if (!dut.fifo_empty)
            $fatal(1, "FIFO should start empty");

        pop_message(status);
        if (status !== 8'h04)
            $fatal(1, "Empty-pop status should be 0x04, got 0x%02h", status);

        send_message(8'h20, 8'h30, 8'h00, status);
        if (status !== 8'h00)
            $fatal(1, "Bad-checksum status should be 0x00, got 0x%02h", status);

        send_message(8'h10, 8'h20, 8'h30, status);
        if (status !== 8'h01) $fatal(1, "Expected enqueue status 0x01");
        send_message(8'h11, 8'h21, 8'h30, status);
        if (status !== 8'h01) $fatal(1, "Expected enqueue status 0x01");
        send_message(8'h12, 8'h22, 8'h30, status);
        if (status !== 8'h01) $fatal(1, "Expected enqueue status 0x01");
        send_message(8'h13, 8'h23, 8'h30, status);
        if (status !== 8'h01) $fatal(1, "Expected enqueue status 0x01");

        if (dut.fifo_count !== 4 || !dut.fifo_full)
            $fatal(1, "FIFO should be full after four accepted messages");

        send_message(8'h14, 8'h24, 8'h30, status);
        if (status !== 8'h02)
            $fatal(1, "Full-FIFO status should be 0x02, got 0x%02h", status);

        pop_message(status);
        if (status !== 8'h03 || dut.fifo_read_data !== 16'h1020)
            $fatal(1, "First pop should return message 0x1020");
        pop_message(status);
        if (status !== 8'h03 || dut.fifo_read_data !== 16'h1121)
            $fatal(1, "Second pop should return message 0x1121");
        pop_message(status);
        if (status !== 8'h03 || dut.fifo_read_data !== 16'h1222)
            $fatal(1, "Third pop should return message 0x1222");
        pop_message(status);
        if (status !== 8'h03 || dut.fifo_read_data !== 16'h1323)
            $fatal(1, "Fourth pop should return message 0x1323");

        if (!dut.fifo_empty || dut.fifo_count !== 0)
            $fatal(1, "FIFO should be empty after four pops");

        pop_message(status);
        if (status !== 8'h04)
            $fatal(1, "Empty-pop status should be 0x04, got 0x%02h", status);

        $display("SPI input FIFO test passed.");
        $finish;
    end
endmodule
