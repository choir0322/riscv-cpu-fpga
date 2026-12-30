// Transmitter that holds each bit for 234 clock ticks (115200 bits per second)
// FPGA board(Sipeed Tang Primer 20) has a clock speed of 27Mhz  (27,000,000 cycles per second)
// UART at 115200 baud sends 115,200 bits per second.
// Thus, each bit has to stay on the tx wire for:
//        27,000,000 / 115,200 = approx 234 clock cycles. 

module uart_tx(
  input wire clk,
  output wire tx
);
  reg [7:0] count = 8'd0;
  wire tick = (count == 8'd233); 

  // tick turn "on" only when count is 233, thus bit is iteratively read every
  // 234rd clock cycle. 
  always @(posedge clk) begin
    if (tick) count <= 0;
    else count <= count + 8'd1;
  end

  wire [15:0] frame = {7'b1111111, 8'h41, 1'b0}; // 16-bits to send to the Pi
  reg [3:0] bit_index = 4'd0; // specific index to choose from the frame

  always @(posedge clk) begin
    if (tick) bit_index <= bit_index + 1;
  end
  
  assign tx = frame[bit_index];


endmodule
