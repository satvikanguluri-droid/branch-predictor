module tb_gshare;
  localparam int IDX_BITS = 4;
  localparam int N = 1 << IDX_BITS;

  logic clk = 0, rst_n = 0, update = 0, taken = 0, predict;
  logic [31:0] pc = 0;
  logic [IDX_BITS-1:0] predict_idx, update_idx = 0;
  int errors = 0, checks = 0;
  int model [N];                     // the reference model
  int hist = 0;

  gshare #(.IDX_BITS(IDX_BITS)) dut (
    .clk(clk),.rst_n(rst_n),.update(update),.taken(taken),.predict(predict),
    .predict_idx(predict_idx),.update_idx(update_idx),.pc(pc)
  );

  always #5 clk = ~clk;

  task branch(input logic [31:0] addr, input logic t);
    int   k;
    logic expected;
    k = (addr / 4) % N ^ hist;              // counter number, by arithmetic

    @(negedge clk);
    pc = addr;
    #1;                              // let predict settle

    expected = (model[k] >= 2) ? 1'b1 : 1'b0;
    checks++;

    if(predict !== expected)begin
      errors = errors + 1;
      $display("FAIL t=%0t pc=%h predict=%b expected=%b", $time, addr, predict, expected);
    end


    update = 1; update_idx = predict_idx; taken = t;
    @(negedge clk);
    update = 0;

    if(t)begin
      if(model[k] < 3) model[k] = model[k] + 1;
    end else begin
      if(model[k] > 0) model[k] = model[k] - 1;
    end

  hist = (hist * 2 + taken) % N;
  endtask

  initial begin

    for (int k = 0; k < (1 << IDX_BITS); k = k + 1) begin
      model[k] = 2;
    end

    repeat (2) @(negedge clk);
    rst_n = 1;

    branch(32'h104, 0);              // directed tests first
    branch(32'h108, 1);
    branch(32'h144, 1);              // shares a counter with 0x104

    repeat (1000)                    // then random branches
      branch($urandom_range(0, 63) * 4, 1'($urandom_range(0, 1)));

    if (errors == 0) $display("ALL %0d CHECKS PASSED", checks);
    else             $display("%0d ERRORS in %0d checks", errors, checks);
    $finish;
  end
endmodule