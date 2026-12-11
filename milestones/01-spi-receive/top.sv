
module top (
    input wire clk,
    input wire sck,
    input wire mosi,
    input wire ss,

    output reg led_green = 1,
);
    reg [7:0] received_data = 0;
    reg data_valid = 0;

    reg [2:0] sck_sync = 0;
    reg [2:0] ss_sync = 3'b111;
    reg [2:0] mosi_sync = 0;

    reg [7:0] shift_reg = 0;
    reg [2:0] bit_count = 0;

    wire sck_rising = (sck_sync[2:1] == 2'b01);

    always @(posedge clk) begin

        sck_sync <= {sck_sync[1:0], sck};
        ss_sync <= {ss_sync[1:0], ss};
        mosi_sync <= {mosi_sync[1:0], mosi};

        data_valid <= 0;

        if (ss_sync[2]) begin
            bit_count <= 0;
        end
        else if (sck_rising) begin

            shift_reg <= {
                shift_reg[6:0],
                mosi_sync[2]
            };

            if (bit_count == 7) begin
                received_data <= {
                    shift_reg[6:0],
                    mosi_sync[2]
                };

                data_valid <= 1;
                bit_count <= 0;
            end
            else begin
                bit_count <= bit_count + 1;
            end
        end
    end

    always @(posedge clk) begin
        if (data_valid && received_data == 8'hA5)
            led_green <= ~led_green;
    end

endmodule
