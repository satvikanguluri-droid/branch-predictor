module tb_gshare_pipeline;
  localparam int IDX_BITS = 4;
  localparam int N = 1 << IDX_BITS;
  localparam int DEPTH = 4;            // branches in the pipeline at once

  logic clk = 0, rst_n = 0, update = 0, taken = 0, predict;
  logic [31:0] pc = 0;
  logic [IDX_BITS - 1:0] predict_idx, update_idx = 0;
  int errors = 0, checks = 0;
  int model [N];                       // the reference model
  int hist = 0;

  int          k_queue  [$];           // counter number from the model
  logic [IDX_BITS - 1:0] idx_queue [$];           // counter number from the design

  gshare #(.IDX_BITS(IDX_BITS)) dut (
    .clk(clk), .rst_n(rst_n), .pc(pc), .predict_idx(predict_idx),
    .update_idx(update_idx), .update(update), .taken(taken),.predict(predict)
  );

  always #5 clk = ~clk;

  // A branch enters the pipeline: check its prediction, then let it wait
  task predict_branch(input logic [31:0] addr);
    int   k;
    logic expected;
    k = ((addr / 4) % N) ^ hist;

    @(negedge clk);
    pc = addr;
    #1;
    expected = (model[k] >= 2);
    checks++;
    if (predict !== expected) begin
      errors++;
      if (errors <= 5)                 // print only the first 5 failures
        $display("FAIL t=%0t pc=%h predict=%b expected=%b", $time, addr, predict, expected);
    end

    k_queue.push_back(k);
    idx_queue.push_back(predict_idx);

  endtask

  // The oldest branch leaves the pipeline: its real result is now known
  task resolve_oldest(input logic t);
    int k;
    @(negedge clk);
    k = k_queue.pop_front();
    update_idx = idx_queue.pop_front();

    update = 1; taken = t;
    @(negedge clk);
    update = 0;

    if (t) begin
      if (model[k] < 3) model[k] = model[k] + 1;
    end else begin
      if (model[k] > 0) model[k] = model[k] - 1;
    end
    hist = (hist * 2 + t) % N;
  endtask

  initial begin
    for (int j = 0; j < N; j++) model[j] = 2;
    repeat (2) @(negedge clk);
    rst_n = 1;

    // Fill the pipeline
    repeat (DEPTH) predict_branch($urandom_range(0, 63) * 4);

    // Then keep it full: one branch leaves, a new one enters
    repeat (1000) begin
      resolve_oldest(1'($urandom_range(0, 1)));
      predict_branch($urandom_range(0,63) * 4);
    end

    if (errors == 0) $display("ALL %0d CHECKS PASSED", checks);
    else             $display("%0d ERRORS in %0d checks", errors, checks);
    $finish;
  end
endmodule
