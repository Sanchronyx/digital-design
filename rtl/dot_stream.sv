module dot_stream #(parameter int DEPTH=5) (
    input logic clk, rst, in_valid, last, out_ready,
    input logic signed [7:0] a, b,
    output logic in_ready, out_valid,
    output logic signed [31:0] result
);
    logic valid, ready;
    logic [16:0] head;
    fifo #(.DEPTH(DEPTH)) buffer_q (
        .clk, .rst, .in_valid, .in_ready, .in_data({last,a,b}),
        .out_valid(valid), .out_ready(ready), .out_data(head)
    );
    mac compute (
        .clk, .rst, .in_valid(valid), .in_ready(ready),
        .last(head[16]), .a(head[15:8]), .b(head[7:0]),
        .out_valid, .out_ready, .result
    );
endmodule
