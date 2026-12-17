`timescale 1ns / 1ps

module sync_fifo #(
    parameter DATA_WIDTH         = 8,
    parameter DEPTH              = 16,
    parameter ALMOST_FULL_LEVEL  = 14,
    parameter ALMOST_EMPTY_LEVEL = 2,
    parameter ADDR_WIDTH         = 4,
    parameter COUNT_WIDTH        = 5
)(
    input wire clk,
    input wire rst,
    input wire rd_en,
    input wire wr_en,
    input wire [DATA_WIDTH-1:0] data_in,

    output reg [DATA_WIDTH-1:0] data_out,

    output wire full,
    output wire empty,
    output wire almost_full,
    output wire almost_empty,

    output reg overflow,
    output reg underflow,
    output reg data_valid,

    output reg [COUNT_WIDTH-1:0] data_count
);

    // Memory declaration
    reg [DATA_WIDTH-1:0] memory [0:DEPTH-1];

    // Read and write pointers
    reg [ADDR_WIDTH-1:0] write_ptr;
    reg [ADDR_WIDTH-1:0] read_ptr;

    // Operation acceptance
    wire read_accept;
    wire write_accept;

    // Read and write acceptance
    assign read_accept  = rd_en && !empty;
    assign write_accept = wr_en && (!full || read_accept);

    // FIFO status flags
    assign full         = (data_count == DEPTH);
    assign empty        = (data_count == 0);
    assign almost_full  = (data_count >= ALMOST_FULL_LEVEL);
    assign almost_empty = (data_count <= ALMOST_EMPTY_LEVEL);

    // Memory operations and pointer control
    always @(posedge clk) begin
        if (rst) begin
            read_ptr  <= 0;
            write_ptr <= 0;
            data_out  <= 0;
        end
        else begin
            // Write operation
            if (write_accept) begin
                memory[write_ptr] <= data_in;

                if (write_ptr == DEPTH-1)
                    write_ptr <= 0;
                else
                    write_ptr <= write_ptr + 1'b1;
            end

            // Read operation
            if (read_accept) begin
                data_out <= memory[read_ptr];

                if (read_ptr == DEPTH-1)
                    read_ptr <= 0;
                else
                    read_ptr <= read_ptr + 1'b1;
            end
        end
    end

    // Occupancy counter
    always @(posedge clk) begin
        if (rst) begin
            data_count <= 0;
        end
        else begin
            case ({read_accept, write_accept})
                2'b10: data_count <= data_count - 1'b1;
                2'b01: data_count <= data_count + 1'b1;
                default: data_count <= data_count;
            endcase
        end
    end

    // Error and data-valid flags
    always @(posedge clk) begin
        if (rst) begin
            overflow   <= 0;
            underflow  <= 0;
            data_valid <= 0;
        end
        else begin
            overflow   <= wr_en && !write_accept;
            underflow  <= rd_en && !read_accept;
            data_valid <= read_accept;
        end
    end

endmodule
