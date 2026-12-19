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

    always #5 clk = ~clk; // 100 MHz simulated FPGA clock

    task send_byte(input [7:0] value);
        integer i;
        begin
            ss = 0;
            repeat (5) @(posedge clk);

            for (i = 7; i >= 0; i = i - 1) begin // send seven bits of
                mosi = value[i];       // send most-significant bit first
                repeat (5) @(posedge clk);
                sck = 1;               // receiver samples on rising edge
                repeat (5) @(posedge clk);
                sck = 0;
                repeat (5) @(posedge clk);
            end

            ss = 1;
            repeat (10) @(posedge clk);
        end
    endtask

    initial begin
        $dumpfile("spi_receive.vcd");
        $dumpvars(0, top_tb);

        send_byte(8'hA5);
        $finish;
    end
endmodule