`define R_TYPE 7'b0110011
`define I_TYPE 7'b1100111, 7'b0000011, 7'b0010011 
`define S_TYPE 7'b0100011
`define B_TYPE 7'b1100011
`define U_TYPE 7'b0110111, 7'b0010111
`define J_TYPE 7'b1101111

module execute(
    input wire clock,
    input wire rst,
    input wire [31:0] pc,
    input wire [6:0]  opcode,
    input wire [2:0]  funct3,
    input wire [31:0]  rs1,
    input wire [31:0]  rs2,
    input wire [6:0]  funct7,
    input wire [31:0] imm,
    input wire [4:0]  shamt,
    output reg [31:0] alu_result,
    output reg br_taken
);

    always @(*) begin
        br_taken = 1'b0; // default no branch taken
        case (opcode)
            `R_TYPE: begin
                case (funct3)
                    3'b000: begin
                        if (funct7 == 7'b0000000) begin
                            alu_result = rs1 + rs2; // ADD
                        end else if (funct7 == 7'b0100000) begin
                            alu_result = rs1 - rs2; // SUB
                        end
                    end
                    3'b001: begin // SLL
                        alu_result = rs1 << rs2[4:0];
                    end
                    3'b010: begin // SLT
                        alu_result = ($signed(rs1) < $signed(rs2)) ? 32'b1 : 32'b0;
                    end
                    3'b011: begin // SLTU
                        alu_result = (rs1 < rs2) ? 32'b1 : 32'b0;
                    end
                    3'b100: begin // XOR
                        alu_result = rs1 ^ rs2;
                    end
                    3'b101: begin // SRL, SRA
                        if (funct7 == 7'b0000000) begin
                            alu_result = rs1 >> rs2[4:0]; // SRL
                        end else if (funct7 == 7'b0100000) begin
                            alu_result = $signed(rs1) >>> rs2[4:0]; // SRA
                        end
                    end
                    3'b110: begin // OR
                        alu_result = rs1 | rs2;
                    end
                    3'b111: begin // AND
                        alu_result = rs1 & rs2;
                    end
                endcase
            end
            `I_TYPE: begin
                case (opcode)
                    7'b1100111: begin // JALR
                        alu_result = rs1 + imm; //return address
                    end
                    7'b0000011: begin // LW
                        alu_result = rs1 + imm; //alu gives address
                    end
                    7'b0010011: begin // immediate arithmetic
                        case (funct3)
                            3'b000: begin // ADDI
                                alu_result = rs1 + imm;
                            end
                            3'b001: begin // SLLI
                                alu_result = rs1 << shamt;
                            end
                            3'b010: begin // SLTI
                                alu_result = ($signed(rs1) < $signed(imm)) ? 32'b1 : 32'b0;
                            end
                            3'b011: begin // SLTIU
                                alu_result = (rs1 < imm) ? 32'b1 : 32'b0;
                            end
                            3'b100: begin // XORI
                                alu_result = rs1 ^ imm;
                            end
                            3'b101: begin // SRLI, SRAI
                                if (funct7 == 7'b0000000) begin
                                    alu_result = rs1 >> shamt; // SRLI
                                end else if (funct7 == 7'b0100000) begin
                                    alu_result = $signed(rs1) >>> shamt; // SRAI
                                end
                            end
                            3'b110: begin // ORI
                                alu_result = rs1 | imm;
                            end
                            3'b111: begin // ANDI
                                alu_result = rs1 & imm;
                            end
                        endcase
                    end
                    default: alu_result = 32'b0;
                endcase
            end
            `S_TYPE: begin
                alu_result = rs1 + imm; //alu gives address
            end
            `B_TYPE: begin
                case (funct3)
                    3'b000: begin // BEQ
                        br_taken = (rs1 == rs2) ? 1'b1 : 1'b0;
                        alu_result = pc + imm;
                    end
                    3'b001: begin // BNE
                        br_taken = (rs1 != rs2) ? 1'b1 : 1'b0;
                        alu_result = pc + imm;
                    end
                    3'b100: begin // BLT
                        br_taken = ($signed(rs1) < $signed(rs2)) ? 1'b1 : 1'b0;
                        alu_result = pc + imm;
                    end
                    3'b101: begin // BGE
                        br_taken = ($signed(rs1) >= $signed(rs2)) ? 1'b1 : 1'b0;
                        alu_result = pc + imm;
                    end 
                    3'b110: begin // BLTU
                        br_taken = (rs1 < rs2) ? 1'b1 : 1'b0;
                        alu_result = pc + imm;
                    end
                    3'b111: begin // BGEU
                        br_taken = (rs1 >= rs2) ? 1'b1 : 1'b0;
                        alu_result = pc + imm;
                    end
                    default: br_taken = 1'b0;
                endcase
            end
            `U_TYPE: begin
                case (opcode)
                    7'b0110111: begin // LUI: according to spec we should be doing imm << 12 but imm is already shifted in decoder
                        alu_result = imm;
                    end
                    7'b0010111: begin // AUIPC: according to spec we should be doing imm << 12 but imm is already shifted in decoder
                        alu_result = pc + imm;
                    end
                    default: alu_result = 32'b0;
                endcase
            end
            `J_TYPE: begin
                alu_result = pc + imm; //JAL
            end
            default: begin
                alu_result = 32'b0;
                br_taken = 1'b0;
            end
        endcase
    end
endmodule