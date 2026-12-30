module uart_tx_tb;
  reg clk = 0;
  
  uart_tx dut (.clk(clk));
  
  always #5 clk = ~clk;

  initial begin
    #30000 $finish;
  end

  always @(posedge dut.tick) begin
    $display("tx = %b", dut.tx);
  end

endmodule
