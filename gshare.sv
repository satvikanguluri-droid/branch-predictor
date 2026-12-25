module gshare #(
  parameter int IDX_BITS = 4              // 2^4 = 16 counters
)(
  input  logic        clk, rst_n,
  input  logic [31:0] pc,                 // branch to predict
  output logic        predict,
  output logic [IDX_BITS - 1:0] predict_idx,    // counter used for this prediction
  input  logic        update,             // 1 = a result has arrived
  input  logic [IDX_BITS - 1:0] update_idx,     // that same number, sent back with the result
  input  logic        taken
);
  localparam int N = 1 << IDX_BITS;

  logic [IDX_BITS - 1:0] idx,history;
  logic [N-1:0]        predictions;       // one bit from each counter


  assign idx = pc[IDX_BITS + 1 : 2] ^ history;
  assign predict_idx = idx;

  always_ff @(posedge clk or negedge rst_n) begin
  if (!rst_n)
    history <= 0;                              // no branches seen yet
  else if (update)                                  // only when a result arrives
    history <= {history[IDX_BITS-2:0],taken};     // the newest result
end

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