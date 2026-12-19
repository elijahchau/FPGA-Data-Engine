
module top (
    input wire clk,
    input wire sck,
    input wire mosi,
    input wire ss,

    output reg miso = 0,
    output reg led_green = 1,
    output reg led_red = 1
);
    reg [7:0] received_data = 0;
    reg data_valid = 0; // flag to indicate that a full byte has been received
    reg [1:0] parser_state = 0;
    reg [7:0] command_byte = 0;
    reg [7:0] value_byte = 0;
    reg message_valid = 0;
    reg message_invalid = 0;
    reg [7:0] response_status = 0;

    reg [2:0] sck_sync = 0;
    reg sck_clean = 0; // filtered SCK, only changes after 3 matching samples
    reg [2:0] ss_sync = 3'b111;
    reg [2:0] mosi_sync = 0;

    reg [7:0] shift_reg = 0;
    reg [7:0] tx_shift_reg = 0;
    reg [2:0] bit_count = 0;

    wire ss_falling = (ss_sync[2:1] == 2'b10); // start of an active-low SPI transfer
    wire sck_rising = (!sck_clean && sck_sync == 3'b111);
    wire sck_falling = (sck_clean && sck_sync == 3'b000);
    wire [7:0] shift_reg_next = {shift_reg[6:0], mosi_sync[1]};

    always @(posedge clk) begin

        sck_sync <= {sck_sync[1:0], sck}; // shift in the current SCK value into the sync register
        ss_sync <= {ss_sync[1:0], ss}; // shift in the current SS value into the sync register
        mosi_sync <= {mosi_sync[1:0], mosi}; // shift in the current MOSI value into the sync register

        if (sck_rising) sck_clean <= 1;
        else if (sck_falling) sck_clean <= 0;

        data_valid <= 0; // assign data_valid to 0 at beginning of clock cycle

        // reset bit_count when SS is high (active low)
        if (ss_falling) begin
            bit_count <= 0;
            tx_shift_reg <= response_status;
            miso <= response_status[7];
        end
        else if (ss_sync[2]) begin
            bit_count <= 0;
            miso <= 0;
        end
        else if (sck_rising) begin // at rising edge
            shift_reg <= shift_reg_next; // shift in the new MOSI bit into the shift register

            if (bit_count == 7) begin // if all 8 bits of byte received
                received_data <= shift_reg_next; // assign the received byte to received_data
                data_valid <= 1; // set data_valid to 1 to indicate that a full byte has been received
                bit_count <= 0; // reset bit_count for next byte
            end
            else begin
                bit_count <= bit_count + 1; // increment bit_count for next bit
            end
        end
        
        // transmit data on MISO on falling edge of SCK
        if (!ss_falling && !ss_sync[2] && sck_falling) begin
            tx_shift_reg <= {tx_shift_reg[6:0], 1'b0};
            miso <= tx_shift_reg[6];
        end
    end

    // FSM to parse received bytes and validate message
    always @(posedge clk) begin
        message_valid <= 0; // default false
        message_invalid <= 0;

        // FSM sequence: A5 01 2A 2B
        if (data_valid) begin
            case (parser_state)
                2'd0: begin
                    if (received_data == 8'hA5)
                        parser_state <= 2'd1;
                end
                2'd1: begin
                    command_byte <= received_data;
                    parser_state <= 2'd2;
                end
                2'd2: begin
                    value_byte <= received_data;
                    parser_state <= 2'd3;
                end
                2'd3: begin
                    // The checksum is the command byte XOR the value byte.
                    if (received_data == (command_byte ^ value_byte)) begin
                        message_valid <= 1;
                        response_status <= 8'h01;
                    end
                    else begin
                        message_invalid <= 1;
                        response_status <= 8'h00;
                    end
                    parser_state <= 2'd0;
                end
            endcase
        end
    end

    always @(posedge clk) begin
        if (message_valid) begin
            led_green <= 0;
            led_red <= 1;
        end
        else if (message_invalid) begin
            led_green <= 1;
            led_red <= 0;
        end
    end

endmodule
