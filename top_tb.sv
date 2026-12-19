`timescale 1ns/1ps

module top_tb;
    reg clk = 0;
    reg sck = 0;
    reg mosi = 0;
    reg ss = 1;

    wire miso;
    wire led_green;

    top dut (
        .clk(clk),
        .sck(sck),
        .mosi(mosi),
        .ss(ss),
        .miso(miso),
        .led_green(led_green)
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

    reg [7:0] rx_byte;

    initial begin
        $dumpfile("spi_message_parser.vcd");
        $dumpvars(0, top_tb);

        transfer_byte(8'hA5, rx_byte);
        if (rx_byte !== 8'h00)
            $fatal(1, "First response should be 0x00, got 0x%02h", rx_byte);

        transfer_byte(8'h01, rx_byte);
        if (rx_byte !== 8'hA5)
            $fatal(1, "Expected previous byte 0xA5, got 0x%02h", rx_byte);

        transfer_byte(8'h2A, rx_byte);
        transfer_byte(8'h2B, rx_byte);
        repeat (5) @(posedge clk);
        if (led_green !== 0)
            $fatal(1, "A valid message should toggle the LED");

        // A bad checksum must not count as a valid message.
        transfer_byte(8'hA5, rx_byte);
        transfer_byte(8'h01, rx_byte);
        transfer_byte(8'h2A, rx_byte);
        transfer_byte(8'h00, rx_byte);
        repeat (5) @(posedge clk);
        if (led_green !== 0)
            $fatal(1, "An invalid message must not toggle the LED");

        $display("SPI message parser test passed.");
        $finish;
    end
endmodule
