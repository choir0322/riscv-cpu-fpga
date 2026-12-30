// Simulation to test cpu.v

module cpu_tb;
  reg clk = 0;
  reg rst = 1;
  
  cpu dut (.clk(clk), .rst(rst));
  
  always #5 clk = ~clk;

  initial begin
    #12 rst = 0;
    #130 $finish;
  end

  always @(negedge clk) begin
    // $display("PC = %h x1 = %d x2 = %d x3 = %d x4 = %d x5 = %d x6 = %d alu_result = %d dm_store = %d", 
    //   dut.pc, dut.regfile[1], dut.regfile[2], dut.regfile[3], dut.regfile[4], dut.regfile[5], dut.regfile[6], dut.alu_result, dut.dmem[64]);

    $display("PC = %h beq = %d x11 = %h", dut.pc, dut.take_branch, dut.regfile[11]);
  end

endmodule
