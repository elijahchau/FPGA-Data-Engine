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

    reg [7:0] rx_byte;

    initial begin
        $dumpfile("spi_message_parser.vcd");
        $dumpvars(0, top_tb);

        // A5 01 2A 2B is valid: 01 XOR 2A = 2B.
        transfer_byte(8'hA5, rx_byte);
        transfer_byte(8'h01, rx_byte);
        transfer_byte(8'h2A, rx_byte);
        transfer_byte(8'h2B, rx_byte);
        transfer_byte(8'h00, rx_byte);
        if (rx_byte !== 8'h01)
            $fatal(1, "Valid message status should be 0x01, got 0x%02h", rx_byte);
        repeat (5) @(posedge clk);
        if (led_green !== 0 || led_red !== 1)
            $fatal(1, "A valid message should turn green on and red off");

        // A5 01 2A 00 has a bad checksum.
        transfer_byte(8'hA5, rx_byte);
        transfer_byte(8'h01, rx_byte);
        transfer_byte(8'h2A, rx_byte);
        transfer_byte(8'h00, rx_byte);
        transfer_byte(8'h00, rx_byte);
        if (rx_byte !== 8'h00)
            $fatal(1, "Invalid message status should be 0x00, got 0x%02h", rx_byte);
        repeat (5) @(posedge clk);
        if (led_green !== 1 || led_red !== 0)
            $fatal(1, "An invalid message should turn red on and green off");

        $display("SPI message status test passed.");
        $finish;
    end
endmodule
