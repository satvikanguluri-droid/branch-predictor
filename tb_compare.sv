module tb_compare;
  logic clk = 0, rst_n = 0, update = 0, taken = 0;
  logic [31:0] pc = 0;
  logic pred_b, pred_g;              // bimodal's and gshare's guesses
  logic [3:0] idx_g;                 // counter number gshare used
  int wrong_b, wrong_g;

  bimodal u_bimodal (.clk(clk), .rst_n(rst_n), .pc(pc), .predict(pred_b),
                     .update(update), .update_pc(pc), .taken(taken));

  gshare u_gshare (.clk(clk), .rst_n(rst_n), .pc(pc), .predict(pred_g),
                     .update(update), .predict_idx(idx_g), .update_idx(idx_g), .taken(taken));

  always #5 clk = ~clk;

  task start();                      // reset before each pattern
    wrong_b = 0; wrong_g = 0;
    rst_n = 0;
    repeat (2) @(negedge clk);
    rst_n = 1;
  endtask

  task branch(input logic [31:0] addr, input logic t);
    @(negedge clk);
    pc = addr; taken = t;
    #1;

    if(pred_b !== t) wrong_b++;
    if(pred_g !== t) wrong_g++;
    update = 1;
    @(negedge clk);
    update = 0;
  endtask

  task report(input string name);    // wrong out of 1000, as a percentage
    $display("%-14s bimodal %5.1f%%   gshare %5.1f%%",
             name, wrong_b / 10.0, wrong_g / 10.0);
  endtask

  initial begin
    start();
    for (int n = 0; n < 1000; n++) branch(32'h104, 1);
    report("always taken");


    start();
    for (int n = 0; n < 1000; n++) branch(32'h104, n % 2 == 0);
    report("alternating");

    start();
    for (int n = 0; n < 1000; n++) branch(32'h104, n % 4 != 3);
    report("loop of 4");

    start();
    for (int n = 0; n < 1000; n++) branch(32'h104, 1'($urandom_range(0, 1)));
    report("random");

    $finish;
  end
endmodule