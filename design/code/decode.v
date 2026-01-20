module decoder(
    input  wire [31:0] instr,
    output wire [6:0]  opcode,
    output wire [4:0]  rd,
    output wire [2:0]  funct3,
    output wire [4:0]  rs1,
    output wire [4:0]  rs2,
    output wire [6:0]  funct7,
    output reg  [31:0] imm,
    output wire [4:0]  shamt
);

    assign opcode = instr[6:0];
    assign rd     = (opcode == 7'b1100011 || opcode == 7'b0100011) ? 5'b00000 : instr[11:7];
    assign funct3 = instr[14:12];
    assign rs1    = (opcode == 7'b0110111 || opcode == 7'b1101111) ? 5'b00000 : instr[19:15];
    assign rs2    = (opcode == 7'b0010011 || opcode == 7'b0110111 || opcode == 7'b0001111 || opcode == 7'b0000011 || opcode == 7'b1101111
                    || opcode == 7'b1100111) ? 5'b00000 : instr[24:20];
    assign shamt  = instr[24:20];
    assign funct7 = instr[31:25];

    always @(*) begin
        case (opcode)
            7'b0110111: imm = {instr[31:12], 12'b0}; // LUI
            7'b0010111: imm = {instr[31:12], 12'b0}; // AUIPC
            7'b1101111: imm = {{12{instr[31]}}, instr[19:12], instr[20], instr[30:21], 1'b0}; // JAL
            7'b1100111: imm = {{20{instr[31]}}, instr[31:20]};
            7'b1100011: imm = {{20{instr[31]}}, instr[7], instr[30:25], instr[11:8], 1'b0};
            7'b0000011: imm = {{20{instr[31]}}, instr[31:20]};
            7'b0100011: imm = {{20{instr[31]}}, instr[31:25], instr[11:7]};
            7'b0010011: imm = {{20{instr[31]}}, instr[31:20]};
            default: imm = 32'b0;
        endcase
    end
endmodule
