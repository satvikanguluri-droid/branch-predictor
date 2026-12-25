module sat_counter (
  input  logic clk, rst_n,
  input  logic update,   // 1 = a branch result has arrived
  input  logic taken,    // actual result
  output logic predict   // 1 = predict taken
  
);

reg[1:0] count;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        count <= 2'b10;
    end else if (update) begin
        if(taken) begin
          if(count != 2'b11)
              count <= count + 1'b1;
        end else begin
          if (count != 2'b00)
              count <= count - 1'b1;
        end
    end
  end

  assign predict = count[1];

endmodule