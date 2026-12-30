//Copyright (c) 2026 

module cpu(
  input wire clk,
  input wire rst
);
  // --------------- Opcodes --------------- 
  localparam OP = 7'b0110011;      // R-format
  localparam OP_IMM = 7'b0010011;  // I-format
  localparam LOAD = 7'b0000011;    // I format
  localparam STORE = 7'b0100011;   // S-format
  localparam BRANCH = 7'b1100011;  // B-format
  localparam JAL = 7'b1101111;     // J-format
  localparam JALR = 7'b1100111;    // I-format
  localparam LUI = 7'b0110111;     // U-format
  localparam AUIPC = 7'b0010111;   // U-format

  // ------- PROGRAM COUNTER--------
  // program counter is a 32-bit register that holds the 
  // current address in the instruction memory
  reg [31:0] pc;
  wire [31:0] pc_plus4 = pc + 32'd4;
  wire [31:0] pc_next;

  always @(posedge clk) begin
    if (rst) pc <= 32'h0;
    else pc <= pc_next;
  end

  // ----------- INSTRUCTION COUNTER -----------
  // An array with 256 slot (each slots with 32bit), filled with 
  // instructions from machine code using $readmemh. 
  //
  // PC is a word address (1byte) but instruction memory is indexed by 
  // word, so pc[9:2] drops the lower two bits to compensate.
  reg [31:0] imem [0:255]; 
  initial $readmemh("program.hex", imem);
  wire [31:0] instr = imem[pc[9:2]]; 

  // ----------------- DECODE ----------------- 
  // opcode, rd, funct3, rs1, rs2 are given set locations
  // within the instruction fields. 
  wire [6:0] opcode = instr[6:0];
  wire [4:0] rd = instr[11:7];
  wire [2:0] funct3 = instr[14:12];
  wire [4:0] rs1 = instr[19:15];
  wire [4:0] rs2 = instr[24:20];
  wire [6:0] funct7 = instr[31:25]; 

  // -----------Immediate Generator----------- 
  wire [31:0] imm_i = { {20{instr[31]}}, instr[31:20] };
  wire [31:0] imm_s = { {20{instr[31]}}, instr[31:25], instr[11:7] };
  wire [31:0] imm_b = { {19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'b0 };
  wire [31:0] imm_j = { {12{instr[31]}}, instr[19:12], instr[20],  instr[30:21], 1'b0 };
  wire [31:0] imm_u = { instr[31:12], 12'b0 };
  
  // ----------- Register File ----------- 
  reg [31:0] regfile [31:0];
  wire [31:0] rs1_data = (rs1 == 5'd0) ? 32'd0 : regfile[rs1];
  wire [31:0] rs2_data = (rs2 == 5'd0) ? 32'd0 : regfile[rs2];
  wire reg_write;
  wire [31:0] wb_data;

  always @(posedge clk) begin
    if (reg_write) regfile[rd] <= wb_data;
  end
  
  // ----------- ALU ----------- 
  wire [31:0] alu_a = rs1_data;
  wire [31:0] alu_b = (opcode == OP_IMM || opcode == LOAD) ? imm_i :
                      (opcode == STORE) ? imm_s : 
                      rs2_data;
  wire is_sub = (opcode == OP) && (funct7 == 7'b0100000);
  wire [31:0] add_sub = is_sub ? (alu_a - alu_b) : (alu_a + alu_b);
  reg [31:0] alu_result;
  always @(*) begin
    case (funct3)
      3'b000, 3'b010: alu_result = add_sub;
      3'b110: alu_result = alu_a | alu_b;
      3'b111: alu_result = alu_a & alu_b;
      3'b100: alu_result = alu_a ^ alu_b;
      default: alu_result = add_sub;
    endcase
  end

  // ----------- Branch Comparison ----------- 
  wire take_branch = (opcode == BRANCH) && (rs1_data == rs2_data);
  
  // ----------- Data Memory ----------- 
  reg [31:0] dmem [255:0];
  wire mem_write = (opcode == STORE);
  always @(posedge clk) begin
    if (mem_write) dmem[alu_result[9:2]] <= rs2_data;
  end
  wire [31:0] mem_data = dmem[alu_result[9:2]];
  
  // ----------- Write Back ----------- 
  assign wb_data = (opcode == LOAD) ? mem_data : 
                   (opcode == LUI) ? imm_u : 
                   (opcode == AUIPC) ? (pc + imm_u) :
                   (opcode == JAL) ? pc_plus4 : alu_result;

  assign reg_write = (opcode == OP || opcode == OP_IMM || opcode == LOAD || 
                      opcode == LUI || opcode == AUIPC || opcode == JAL);
  
  // ----------- Next PC ----------- 
  assign pc_next = (take_branch) ? (pc + imm_b) :
                    (opcode == JAL) ? (pc + imm_j) : pc_plus4; 

endmodule
