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

    localparam FIFO_DEPTH = 4;
    reg [15:0] fifo_memory [0:FIFO_DEPTH-1];
    reg [1:0] fifo_write_ptr = 0;
    reg [1:0] fifo_read_ptr = 0;
    reg [2:0] fifo_count = 0;
    reg [15:0] fifo_read_data = 0;
    reg fifo_pop = 0;
    reg fifo_read_valid = 0;
    reg result_available = 0;
    reg [7:0] processed_result = 0;
    wire processor_output_valid;
    wire [7:0] processor_result;

    wire fifo_empty = (fifo_count == 0);
    wire fifo_full = (fifo_count == FIFO_DEPTH);
    wire ss_falling = (ss_sync[2:1] == 2'b10); // start of an active-low SPI transfer
    wire sck_rising = (!sck_clean && sck_sync == 3'b111);
    wire sck_falling = (sck_clean && sck_sync == 3'b000);
    wire [7:0] shift_reg_next = {shift_reg[6:0], mosi_sync[1]};

    always @(posedge clk) begin
        sck_sync <= {sck_sync[1:0], sck};
        ss_sync <= {ss_sync[1:0], ss};
        mosi_sync <= {mosi_sync[1:0], mosi};

        if (sck_rising)
            sck_clean <= 1;
        else if (sck_falling)
            sck_clean <= 0;

        data_valid <= 0;

        if (ss_falling) begin
            bit_count <= 0;
            tx_shift_reg <= response_status;
            miso <= response_status[7];
        end
        else if (ss_sync[2]) begin
            bit_count <= 0;
            miso <= 0;
        end
        else if (sck_rising) begin
            shift_reg <= shift_reg_next;

            if (bit_count == 7) begin
                received_data <= shift_reg_next;
                data_valid <= 1;
                bit_count <= 0;
            end
            else begin
                bit_count <= bit_count + 1;
            end
        end

        if (!ss_falling && !ss_sync[2] && sck_falling) begin
            tx_shift_reg <= {tx_shift_reg[6:0], 1'b0};
            miso <= tx_shift_reg[6];
        end
    end

    // Parse A5, command, value, and command XOR value.
    always @(posedge clk) begin
        message_valid <= 0;
        message_invalid <= 0;
        fifo_pop <= 0;

        if (data_valid) begin
            case (parser_state)
                2'd0: begin
                    if (received_data == 8'hA5)
                        parser_state <= 2'd1;
                    else if (received_data == 8'hF0) begin
                        if (fifo_empty) begin
                            response_status <= 8'h04;
                        end
                        else begin
                            fifo_pop <= 1;
                            response_status <= 8'h03;
                        end
                    end
                    else if (received_data == 8'hF1) begin
                        response_status <= result_available ? processed_result : 8'hFF;
                    end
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
                    parser_state <= 2'd0;
                    if (received_data != (command_byte ^ value_byte)) begin
                        message_invalid <= 1;
                        response_status <= 8'h00;
                    end
                    else if (fifo_full) begin
                        message_invalid <= 1;
                        response_status <= 8'h02;
                    end
                    else begin
                        message_valid <= 1;
                        response_status <= 8'h01;
                    end
                end
            endcase
        end
    end

    // Enqueue accepted messages and move the FIFO head to the read-side register on pop.
    always @(posedge clk) begin
        fifo_read_valid <= 0;

        if (message_valid) begin
            fifo_memory[fifo_write_ptr] <= {command_byte, value_byte};
            fifo_write_ptr <= fifo_write_ptr + 1'b1;
        end

        if (fifo_pop) begin
            fifo_read_data <= fifo_memory[fifo_read_ptr];
            fifo_read_ptr <= fifo_read_ptr + 1'b1;
            fifo_read_valid <= 1;
        end

        case ({message_valid, fifo_pop})
            2'b10: fifo_count <= fifo_count + 1'b1;
            2'b01: fifo_count <= fifo_count - 1'b1;
            default: fifo_count <= fifo_count;
        endcase
    end

    message_processor #(.PIPELINED(1)) processor (
        .clk(clk),
        .input_valid(fifo_read_valid),
        .command(fifo_read_data[15:8]),
        .value(fifo_read_data[7:0]),
        .output_valid(processor_output_valid),
        .result(processor_result)
    );

    always @(posedge clk) begin
        if (processor_output_valid) begin
            processed_result <= processor_result;
            result_available <= 1;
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

module message_processor #(
    parameter PIPELINED = 1
) (
    input wire clk,
    input wire input_valid,
    input wire [7:0] command,
    input wire [7:0] value,
    output reg output_valid = 0,
    output reg [7:0] result = 0
);
    function [7:0] execute_command;
        input [7:0] operation;
        input [7:0] operand;
        begin
            case (operation)
                8'h01: execute_command = operand + 8'd1;
                8'h02: execute_command = operand << 1;
                8'h03: execute_command = operand ^ 8'h5A;
                default: execute_command = 8'hFF;
            endcase
        end
    endfunction

    generate
        if (PIPELINED) begin : pipeline
            reg valid_stage1 = 0;
            reg valid_stage2 = 0;
            reg [7:0] command_stage1 = 0;
            reg [7:0] value_stage1 = 0;
            reg [7:0] result_stage2 = 0;

            always @(posedge clk) begin
                valid_stage1 <= input_valid;
                if (input_valid) begin
                    command_stage1 <= command;
                    value_stage1 <= value;
                end

                valid_stage2 <= valid_stage1;
                if (valid_stage1)
                    result_stage2 <= execute_command(command_stage1, value_stage1);

                output_valid <= valid_stage2;
                if (valid_stage2)
                    result <= result_stage2;
            end
        end
        else begin : sequential
            reg [1:0] state = 0;
            reg [7:0] command_reg = 0;
            reg [7:0] value_reg = 0;
            reg [7:0] calculated_result = 0;

            always @(posedge clk) begin
                output_valid <= 0;

                case (state)
                    2'd0: begin
                        if (input_valid) begin
                            command_reg <= command;
                            value_reg <= value;
                            state <= 2'd1;
                        end
                    end
                    2'd1: begin
                        calculated_result <= execute_command(command_reg, value_reg);
                        state <= 2'd2;
                    end
                    2'd2: begin
                        result <= calculated_result;
                        output_valid <= 1;
                        state <= 2'd0;
                    end
                endcase
            end
        end
    endgenerate
endmodule
