module tb_sat_counter;
  logic clk = 0, rst_n = 0, update = 0, taken = 0;
  logic predict;
  int   errors = 0;

  sat_counter dut(

    .clk(clk),.rst_n(rst_n),.update(update),.taken(taken),.predict(predict)

  );

  always #5 clk = ~clk;

  task check(input logic expected);

    if( predict !== expected) begin
    
      errors = errors + 1;
      $display("FAIL t=%0t predict=%b expected=%b", $time, predict, expected);
   
    end

  endtask

  // Send one branch result, then check the new prediction
  task step(input logic t, input logic expected);
    @(negedge clk);
    update = 1; taken = t;
    @(negedge clk);
    update = 0;
    check(expected);
  endtask

  initial begin
    repeat (2) @(negedge clk);
    rst_n = 1;
    check(1);          // after reset: weakly taken

    step(0, 0);        // not taken: 2 -> 1, predict 0
    step(1'b1, 1'b1); // 01 -> 10: predict = 1
    step(1'b1, 1'b1); // 10 -> 11: predict = 1
    step(1'b0, 1'b1); // 11 -> 10: predict = 1
    step(1'b0, 1'b0); // 10 -> 01: predict = 0
    step(1'b0, 1'b0); // 01 -> 00: predict = 0

    // Added sequence: not taken, not taken, taken, taken
    step(1'b0, 1'b0); // 00 -> 00 (saturates at 00): predict = 0
    step(1'b0, 1'b0); // 00 -> 00 (saturates at 00): predict = 0
    step(1'b1, 1'b0); // 00 -> 01 (Weakly Not Taken): predict = 0
    step(1'b1, 1'b1);
    step(1'b1, 1'b1);
    step(1'b1, 1'b1);

  
    if (errors == 0) $display("ALL TESTS PASSED");
    else             $display("%0d ERRORS", errors);
    $finish;
  end

endmodule