=========(2026.12.23)=========

[Base Instruction Format & Immediate Encoding Variants]

RV321 encodes every instructions in 32 bits. The lowest lowest 7 bits are always the opcode,
which tells the CPU which format the CPU should read the rest of the bits. 

- R (register) is used for (arithmetic and logical) operations between two registers
  ex: add, sub, and, or, xor, etc.

- I (immediate) is used for arithmetic with constants, loads, register jumps, system instrutions.
  ex: addi, andi, ori, xori, lw, lh, lb, ecall, ebreak, etc.

- S (store) is used to store data to memory. 
  ex: sw, sh, sb

- U (upper immediate) is used to build large value constants and PC-relative addresses.
  ex: lui, auipc

- B (branch) is used for conditional branches (like compare two reg and jmp if true).
  ex: beq, bne, blt, bge, bltu, bgeu

- J (jump) is used for unconditional jumps that save the return address. 
  ex: jel

* general design principle is that rd, rs1, and rs2 are always in the same bit positions
  in all format. This is because CPU begins to read registers even before it figures out 
  which instruction type this particular instruction belongs to. 

[Opcodes for reference]

0110011 => OP (register arithmetic) ; R format
0010011 => OP-IMM (arithmetic with immediate) ; I format
0000011 => LOAD ; I format 
1100111 => JALR ; I format
1110011 => SYSTEM ; I format
0100011 => STORE ; S format
1100011 => BRANCH ; B format
0110111 => LUI ; U format
0010111 => AUIPC ; U format
1101111 => JAL ; J format

[Decoding by hand (example exercise)]
Decode 0x00500093 by hand:

Step 1: 
  hex -> binary (where each hex value becomes 4 bits)
  00500093 => 0000 0000 0101 0000 0000 0000 1001 0011

Step 2: 
  read the opcode (lowest 7 bits)
  0010011 => OP-IMM group => I format

Step 3:
  segment bits based on I-type fields:
  [000000000101] imm => value is 5
  [00000] rs1        => value is x0 
  [000] funct3       => ADDI (within OP-IMM)
  [00001] rd         => x1 (desitation register address)
  [0010011] opcode   => OP-IMM group

Step 4: 
  translates to addi x1, x0, 5
  which means x1 = x0 + 5 = 5
  since x0 is always zero, this simply loads the constant 5 into x1


=========(2026.12.24)=========

[Instruction Counter] 

Instruction counter iterates through the instructions (hex-valued machine code) by:
(1) generate register imem that has 256 slots of memory space where each slot of memory
    has 32-bit worth of value. 
(2) read the machine code into imem
(3) create a wire (instr = imem[pc[9:2]]) that reads a single line of instruction from imem
    using pc. 
    L * It is important to note that we don't directly use pc but instead use pc[9:2]. 
        This is because pc increments by a factor of 32-bit (a line of instruction is 
        32-bit) while imem increments by a factor of 1 to move to the next line of instruction
        (think of imem as a nested array, where the first array corresponds to the instruction
        row, while the second array coresponds to the individual bits of the instruction in
        that particular row.) 
        
        In order to account for this discrepency, we must divide the pc by 4 which we do 
        by removing the two lower bits (pc[9:2]).

[Decoding] 

Decoding consists of two steps:
  (1) extracting opcode, rd, rs1, rs2, funct3
  (2) immediate generator

   Many instructions contain a 'constant number' that is used to execute
   that instruction. CPU requires this 'constant number' to be in 32-bit
   format, which it isn't when it is deivered inside instruction. 
   (Additionally, constant numbers are sometimes scattered within the instruction)

   Based on the opcode from step 1, the generator will know which places to 
   look to generate the immediates. But in simple practice, it generates all five 
   versions and leaves it to the CPU to use what it needs. 

  There are five versions of immediates: 
  - (ALU) imm_i
  - (Store addresses) imm_s
  - (Branch target) imm_b
  - (lui, auipc) imm_u
  - (Jump target) imm_j

Example Case: "10302023 // sw x3, 256(x0) (memory[0x100] = 15)" <- S-type instruction

Step 1: Collect the scattered bits
instr = 0001 0000 0011 0000 0010 0000 0010 0011
S-type has imm scattered at imm[11:7] and imm[31:25], which should be concatenated
as {imm[31:25], imm[11:7]}.

Step 2: Extending to 32-bits (sign-extensions matter!)
{imm[31:25], imm[11:7]} has 12-bits, so it should sign-extended to 32-bits like below:
wire [31:0] imm_s = {20{imm[31]}, {imm[31:25], imm[11:7]}};


=========(2026.12.25)=========

[Register files]

Register file has 32 registers that have 32-bit sized storage space. The CPU is able to 
use this register storage space to load and store values for the different instruction 
operations. 

There is one register (regfile) and four wires (rs1_data, rs2_data, reg_write, wb_data):
- register has 32 slots where each slot has 32-bits worth of memory space. One slot will hold 
  one value / data. 
- rs1_data and rs2_data holds the value that is in rs1, rs2, respectively. It first checks if
  the two registers (rs1, rs2) are x0, and if so it returns 0 as value (as x0 register should 
  store zero in RISC-V). If else, it returns whatever regfile holds for that slot. 
- reg_write is a wire that checks the opcode to see if the instruction writes
  back to the regfile. OP, OP_IMM, LOAD, LUI, AUIPC and JAL do, whereas STORE
  and BRANCH do not (they have no rd). When it is 1, wb_data is written into
  regfile[rd] at the next clock edge.

The writeback is specific to writing back to rd (register desitnation). 

=========(2026.12.26 ~ 30)=========

[ALU] 

ALU uses two transistors (alu_a and alu_b) in order to execute (including both arithmetic 
and non-arithmetic) instructions. 

There are four wires (alu_a, alu_b, is_sub, add_sub) and one register (alu_result): 
- alu_a simply gets the value of rs1_data, extracted from the instriction.
- alu_b gets imm_i for OP_IMM or LOAD, gets imm_s fore STORE, else gets rs2_data. 
- is_sub checks that the opcode is OP and if funct7 = 0100000 to distinguish if this
  arithmetic operation is a subtraction or an addition. 
  L *OP can be either arithmetic or logical bitwise operation, where the two are categorized
     by funct3. Then for the arithmetic operation, whether to add or subtract is further 
     distinguished by funct7. 
- add_sub is a multiplexer that calculates arithmetic between alu_a and alu_b based on 
  the distinguishment from is_sub. 
- register alu_result stores the result 


[Branch Comparison]

take_branch is a wire that sets a flag to distinguish whether to make a branch off of 
the current sequence of instructions for a function call or if/else clause. 

[Data Memory]

Data memory is a storage space that holds data or addresses triggered by the STORE opcode. 
It has a register (dmem) and two wires (mem_write, mem_data):
- dmem has 256 slots (each stores 32-bits) that stores the data memory.
