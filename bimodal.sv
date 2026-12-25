module bimodal #(
  parameter int IDX_BITS = 4              // 2^4 = 16 counters
)(
  input  logic        clk, rst_n,
  input  logic [31:0] pc,                 // branch to predict
  output logic        predict,
  input  logic        update,             // 1 = a result has arrived
  input  logic [31:0] update_pc,          // which branch it belongs to
  input  logic        taken
);
  localparam int N = 1 << IDX_BITS;

  logic [IDX_BITS-1:0] idx, update_idx;
  logic [N-1:0]        predictions;       // one bit from each counter


  assign idx = pc[IDX_BITS + 1 : 2];
  assign update_idx = update_pc[IDX_BITS + 1 : 2];

  genvar i;
  generate
    for (i = 0; i < N; i++) begin : g_table
      sat_counter u_cnt (
        .clk     (clk),
        .rst_n   (rst_n),
        .update  ( update && (update_idx == i) ),
        .taken   (taken),
        .predict ( predictions[i] )
      );
    end
  endgenerate

  assign predict = predictions[idx];

endmodule