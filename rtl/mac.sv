// Accumulate signed byte pairs until last. One registered output slot.
module mac (
    input logic clk, rst, in_valid, last, out_ready,
    input logic signed [7:0] a, b,
    output logic in_ready, out_valid,
    output logic signed [31:0] result
);
    logic signed [31:0] acc;
    wire signed [15:0] product = a * b;
    wire signed [31:0] sum = acc + {{16{product[15]}},product};
    assign in_ready = !out_valid || out_ready;

    always_ff @(posedge clk) begin
        if (rst) begin
            acc <= 0;
            result <= 0;
            out_valid <= 0;
        end else if (in_ready) begin
            out_valid <= in_valid && last;
            if (in_valid) begin
                acc <= last ? 0 : sum;
                if (last) result <= sum;
            end
        end
    end
endmodule
