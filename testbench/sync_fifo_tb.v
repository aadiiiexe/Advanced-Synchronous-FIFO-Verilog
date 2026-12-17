`timescale 1ns / 1ps

module sync_fifo_tb;

// TEST CONFIGURATION
localparam DATA_WIDTH = 8;
localparam DEPTH = 4;
localparam ADDR_WIDTH = 2;
localparam COUNT_WIDTH = 3;

localparam ALMOST_FULL_LEVEL = 3;
localparam ALMOST_EMPTY_LEVEL = 1;


// INPUTS
reg clk;
reg rst;
reg wr_en;
reg rd_en;
reg [DATA_WIDTH-1:0] data_in;


// OUTPUTS
wire [DATA_WIDTH-1:0] data_out;
wire full;
wire empty;
wire almost_full;
wire almost_empty;
wire overflow;
wire underflow;
wire data_valid;
wire [COUNT_WIDTH-1:0] data_count;


// TEST COUNTERS
integer pass_count;
integer fail_count;


// DUT INSTANTIATION
sync_fifo #(
    .DATA_WIDTH(DATA_WIDTH),
    .DEPTH(DEPTH),
    .ALMOST_FULL_LEVEL(ALMOST_FULL_LEVEL),
    .ALMOST_EMPTY_LEVEL(ALMOST_EMPTY_LEVEL),
    .ADDR_WIDTH(ADDR_WIDTH),
    .COUNT_WIDTH(COUNT_WIDTH)
)
DUT (
    .clk(clk),
    .rst(rst),
    .wr_en(wr_en),
    .rd_en(rd_en),
    .data_in(data_in),

    .data_out(data_out),
    .full(full),
    .empty(empty),
    .almost_full(almost_full),
    .almost_empty(almost_empty),

    .overflow(overflow),
    .underflow(underflow),
    .data_valid(data_valid),
    .data_count(data_count)
);


// CLOCK GENERATION
always #5 clk = ~clk;


// SELF-CHECKING TASK
task check;
    input condition;
    input [8*64-1:0] message;

    begin
        if (condition) begin
            $display("PASS: %0s", message);
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: %0s", message);
            fail_count = fail_count + 1;
        end
    end
endtask


// WRITE TASK
task write_byte;
    input [7:0] value;

    begin
        @(negedge clk);

        data_in = value;
        wr_en = 1'b1;
        rd_en = 1'b0;

        @(posedge clk);
        #1;

        @(negedge clk);
        wr_en = 1'b0;
    end
endtask


// READ AND CHECK TASK
task read_byte;
    input [7:0] expected;

    begin
        @(negedge clk);

        rd_en = 1'b1;
        wr_en = 1'b0;

        @(posedge clk);
        #1;

        check(
            (data_valid === 1'b1) &&
            (data_out === expected),
            "FIFO read data matches expected data"
        );

        @(negedge clk);
        rd_en = 1'b0;

        @(posedge clk);
        #1;

    end
endtask


// MAIN TEST SEQUENCE
initial begin

    // INITIALIZATION
    clk = 0;
    rst = 1;
    wr_en = 0;
    rd_en = 0;
    data_in = 0;

    pass_count = 0;
    fail_count = 0;


    // RESET TEST
    repeat(2) @(posedge clk);
    #1;

    check(
        (empty === 1'b1) &&
        (full === 1'b0) &&
        (data_count == 0),
        "Reset initializes FIFO as empty"
    );

    @(negedge clk);
    rst = 0;


    // TEST 1: UNDERFLOW
    @(negedge clk);
    rd_en = 1;

    @(posedge clk);
    #1;

    check(
        (underflow === 1'b1) &&
        (data_valid === 1'b0) &&
        (data_count == 0),
        "Underflow detected on empty FIFO"
    );

    @(negedge clk);
    rd_en = 0;

    @(posedge clk);
    #1;

    check(
        (underflow === 1'b0),
        "Underflow pulse clears"
    );


    // TEST 2: NORMAL WRITES
    write_byte(8'hA1);
    write_byte(8'hB2);
    write_byte(8'hC3);

    check(
        (data_count == 3) &&
        (almost_full === 1'b1) &&
        (full === 1'b0),
        "Almost full detected"
    );


    // TEST 3: FILL FIFO
    write_byte(8'hD4);

    check(
        (data_count == 4) &&
        (full === 1'b1),
        "FIFO becomes full"
    );


    // TEST 4: OVERFLOW
    @(negedge clk);

    data_in = 8'hEE;
    wr_en = 1;

    @(posedge clk);
    #1;

    check(
        (overflow === 1'b1) &&
        (data_count == 4) &&
        (full === 1'b1),
        "Overflow detected and write rejected"
    );

    @(negedge clk);
    wr_en = 0;

    @(posedge clk);
    #1;


    // TEST 5: SIMULTANEOUS READ/WRITE WHILE FULL
    @(negedge clk);

    wr_en = 1;
    rd_en = 1;
    data_in = 8'hE5;

    @(posedge clk);
    #1;

    check(
        (data_out === 8'hA1) &&
        (data_count == 4) &&
        (data_valid === 1'b1) &&
        (full === 1'b1) &&
        (overflow === 1'b0),
        "Full FIFO read and replace"
    );

    @(negedge clk);
    wr_en = 0;
    rd_en = 0;

    @(posedge clk);
    #1;


    // TEST 6: FIFO ORDER
    read_byte(8'hB2);
    read_byte(8'hC3);
    read_byte(8'hD4);
    read_byte(8'hE5);

    check(
        (empty === 1'b1) &&
        (data_count == 0) &&
        (almost_empty === 1'b1),
        "FIFO becomes empty"
    );


    // TEST 7: SIMULTANEOUS READ/WRITE WHILE EMPTY
    @(negedge clk);

    wr_en = 1;
    rd_en = 1;
    data_in = 8'hF6;

    @(posedge clk);
    #1;

    check(
        (data_count == 1) &&
        (underflow === 1'b1) &&
        (data_valid === 1'b0) &&
        (overflow === 1'b0),
        "Empty FIFO accepts write but rejects read"
    );

    @(negedge clk);
    wr_en = 0;
    rd_en = 0;

    @(posedge clk);
    #1;


    // TEST 8: READ NEWLY WRITTEN DATA
    read_byte(8'hF6);

    check(
        (empty === 1'b1) &&
        (data_count == 0),
        "FIFO returns to empty"
    );


    // TEST 9: SIMULTANEOUS READ/WRITE IN NORMAL CONDITION
    write_byte(8'h11);
    write_byte(8'h22);

    @(negedge clk);

    wr_en = 1;
    rd_en = 1;
    data_in = 8'h33;

    @(posedge clk);
    #1;

    check(
        (data_out === 8'h11) &&
        (data_count == 2) &&
        (data_valid === 1'b1),
        "Normal simultaneous read and write"
    );

    @(negedge clk);
    wr_en = 0;
    rd_en = 0;

    @(posedge clk);
    #1;

    read_byte(8'h22);
    read_byte(8'h33);


    // FINAL RESULTS
    $display("--------------------------------");
    $display("FIFO TESTING COMPLETED");
    $display("PASSED = %d", pass_count);
    $display("FAILED = %d", fail_count);
    $display("--------------------------------");

    $finish;

end


// SIMULATION TIMEOUT
initial begin

    #100000;

    $display("ERROR: SIMULATION TIMEOUT");
    $finish;

end

endmodule
