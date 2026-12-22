// First-word-visible FIFO. DEPTH >= 2, including non-powers of two.
module fifo #(parameter int WIDTH=17, DEPTH=5) (
    input logic clk, rst, in_valid, out_ready,
    input logic [WIDTH-1:0] in_data,
    output logic in_ready, out_valid,
    output logic [WIDTH-1:0] out_data
);
    localparam int P = $clog2(DEPTH);
    localparam int C = $clog2(DEPTH+1);
    logic [WIDTH-1:0] mem [0:DEPTH-1];
    logic [P-1:0] rd, wr;
    logic [C-1:0] used;

    assign out_valid = used != 0;
    assign out_data = mem[rd];
    wire pop = out_valid && out_ready;
    // The consumer samples the old head before the write takes effect.
    assign in_ready = used < C'(DEPTH) || pop;
    wire push = in_valid && in_ready;

    function automatic logic [P-1:0] next_ptr(input logic [P-1:0] p);
        return p == P'(DEPTH-1) ? '0 : p + 1'b1;
    endfunction

    always_ff @(posedge clk) begin
        if (rst) begin
            rd <= 0;
            wr <= 0;
            used <= 0;
        end else begin
            if (push) begin
                mem[wr] <= in_data;
                wr <= next_ptr(wr);
            end
            if (pop) rd <= next_ptr(rd);
            case ({push,pop})
                2'b10: used <= used + 1'b1;
                2'b01: used <= used - 1'b1;
                default: used <= used;
            endcase
        end
    end
endmodule
