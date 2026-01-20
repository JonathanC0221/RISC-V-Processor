module pd(
  input clock,
  input reset
);
  reg [31:0] pc;

  wire [31:0] im_instruction;
  wire [31:0] imem_instruction;

  // IF/ID pipeline register
  reg [31:0] if_id_pc;
  reg [31:0] if_id_instruction;

  wire [6:0]  id_opcode;
  wire [4:0]  id_rd;
  wire [2:0]  id_funct3;
  wire [4:0]  id_rs1;
  wire [4:0]  id_rs2;
  wire [6:0]  id_funct7;
  wire [31:0] id_imm;
  wire [4:0]  id_shamt;
  wire [31:0] id_r_rs1;
  wire [31:0] id_r_rs2;

  // ID/EX pipeline registers
  reg [6:0]  ex_opcode;
  reg [4:0]  ex_rd;
  reg [2:0]  ex_funct3;
  reg [4:0]  ex_rs1;
  reg [4:0]  ex_rs2;
  reg [6:0]  ex_funct7;
  reg [31:0] ex_imm;
  reg [4:0]  ex_shamt;
  reg [31:0] ex_r_rs1;
  reg [31:0] ex_r_rs2;
  reg [31:0] ex_pc;

  // EX stage outputs
  wire [31:0] alu_result;
  wire br_taken;

  // EX/MEM pipeline registers
  reg [31:0] mem_alu_result;
  reg        mem_br_taken;
  reg [31:0] mem_rs2; // data to write to memory
  reg [4:0]  mem_rs2_addr; // reg2 addr for forwarding
  reg [4:0]  mem_rd;
  reg [2:0]  mem_funct3;
  reg [6:0]  mem_opcode;
  reg [31:0] mem_pc;

  // MEM stage outputs
  wire [31:0] mem_data;

  // MEM/WB pipeline registers
  reg [31:0] wb_mem_data;
  reg [31:0] wb_alu_result;
  reg [4:0]  wb_rd;
  reg [6:0]  wb_opcode;
  reg [31:0] wb_pc;
  reg [2:0] wb_funct3;


  wire [31:0] wb_mem_mem_data = (wb_funct3 == 3'b000) ? {{24{mem_data[7]}}, mem_data[7:0]} : // LB
                              (wb_funct3 == 3'b001) ? {{16{mem_data[15]}}, mem_data[15:0]} : // LH
                              (wb_funct3 == 3'b010) ? mem_data : // LW
                              (wb_funct3 == 3'b100) ? {24'b0, mem_data[7:0]} : // LBU
                              (wb_funct3 == 3'b101) ? {16'b0, mem_data[15:0]} : // LHU
                              32'bx;

  // helper signals  
  wire mem_writes = (mem_opcode != 7'b0100011) && (mem_opcode != 7'b1100011);
  wire mem_is_load = (mem_opcode == 7'b0000011);
  wire wb_writes = (wb_opcode != 7'b0100011) && (wb_opcode != 7'b1100011);

  // Stall = (D/X.insn.Operation == LOAD) &&
  //         ((F/D.insn.rs1 == D/X.insn.rd) ||
  //          ((F/D.insn.rs2 == D/X.insn.rd) && (F/D.insn.Operation!=STORE)))
  wire ex_is_load = (ex_opcode == 7'b0000011);
  wire fd_rs1_eq_ex_rd = (id_rs1 != 5'b0) && (id_rs1 == ex_rd);
  wire fd_rs2_eq_ex_rd = (id_rs2 != 5'b0) && (id_rs2 == ex_rd);
  wire fd_is_store = (id_opcode == 7'b0100011);
  wire misordered_ops = wb_writes && mem_rd != wb_rd && ex_rd != wb_rd && ((id_rs1 != 5'd0 && id_rs1 == wb_rd) || (id_rs2 != 5'd0 && id_rs2 == wb_rd));
  
  wire stall = (ex_is_load && (fd_rs1_eq_ex_rd || fd_rs2_eq_ex_rd && ~fd_is_store)) || misordered_ops;

  // Flush = when branch/jump is taken
  wire flush = (br_taken || ex_opcode == 7'b1101111 || ex_opcode == 7'b1100111);
  assign im_instruction = delayed_reset ? 32'b0 : (delayed_flush ? 32'h00000013 : imem_instruction);

  // WB control / outputs
  wire is_load_wb  = (wb_opcode == 7'b0000011);
  wire is_store_wb = (wb_opcode == 7'b0100011);
  wire w_enable = (~is_store_wb) && (wb_opcode != 7'b1100011) && (wb_opcode != 7'b0000000) && (wb_opcode != 7'b1110011);
  wire [31:0] w_data = (wb_opcode == 7'b1101111 || wb_opcode == 7'b1100111) ? (wb_pc + 4) :
                       (is_load_wb ? wb_mem_mem_data : wb_alu_result);

  wire wen = w_enable;

  imemory imem(
    .clock(clock),
    .address(pc),
    .data_in(32'b0),
    .data_out(imem_instruction),
    .read_write(1'b0),
    .enable(!stall && !flush)
  );

  decoder dickodor (
    .instr(im_instruction),
    .opcode(id_opcode),
    .rd(id_rd),
    .funct3(id_funct3),
    .rs1(id_rs1),
    .rs2(id_rs2),
    .funct7(id_funct7),
    .imm(id_imm),
    .shamt(id_shamt)
  );

  register_file rf (
    .clock(clock),
    .addr_rs1(id_rs1),
    .addr_rs2(id_rs2),
    .addr_rd(wb_rd),
    .data_rd(w_data),
    .data_rs1(id_r_rs1),
    .data_rs2(id_r_rs2),
    .write_enable(wen & ~reset)
  );

  // forwarding MX and WX. MX takes priority
  wire [31:0] ex_operand1 = (ex_rs1 != 5'b0 && mem_writes && (ex_rs1 == mem_rd)) ?
                             (mem_is_load ? mem_data : mem_alu_result) :
                             ((ex_rs1 != 5'b0 && wb_writes && (ex_rs1 == wb_rd)) ?
                               ((wb_opcode == 7'b0000011) ? wb_mem_mem_data : wb_alu_result) :
                               id_r_rs1);

  wire [31:0] ex_operand2 = (ex_rs2 != 5'b0 && mem_writes && (ex_rs2 == mem_rd)) ?
                             (mem_is_load ? mem_data : mem_alu_result) :
                             ((ex_rs2 != 5'b0 && wb_writes && (ex_rs2 == wb_rd)) ?
                               ((wb_opcode == 7'b0000011) ? wb_mem_mem_data : wb_alu_result) :
                               id_r_rs2);

  execute ex (
    .clock(clock),
    .rst(reset),
    .pc(ex_pc),
    .opcode(ex_opcode),
    .funct3(ex_funct3),
    .rs1(ex_operand1),
    .rs2(ex_operand2),
    .funct7(ex_funct7),
    .imm(ex_imm),
    .shamt(ex_shamt),
    .alu_result(alu_result),
    .br_taken(br_taken)
  );


  // dmem wires
  wire [31:0] m_address = mem_alu_result;
  wire [31:0] m_data = (mem_rs2_addr != 5'b0 && wb_writes && (mem_rs2_addr == wb_rd)) ?
                        ((wb_opcode == 7'b0000011) ? wb_mem_mem_data : wb_alu_result) : mem_rs2;
  wire        m_rw = (mem_opcode == 7'b0100011) ? 1'b1 : 1'b0;
  wire [1:0]  m_size_encoded = mem_funct3[1:0];

  dmemory dmem(
    .clock(clock),
    .address(m_address),
    .data_in(m_data),
    .read_write(m_rw),
    .access_size(m_size_encoded),
    .data_out(mem_data)
  );

  // PC and IF/ID
  always @(posedge clock) begin
    if (reset) begin
      pc <= 32'h01000000;
      if_id_pc <= 32'b0;
      if_id_instruction <= 32'b0;
    end else begin
      if (stall && !flush) begin
        // hold PC and IF/ID when stalling (insert bubble in ID/EX). Branch takes precedence over stall 
        pc <= pc;
        if_id_pc <= if_id_pc;
        if_id_instruction <= if_id_instruction;
      end else begin
        // PC update based on branch decision from EX stage (branch resolved in EX)
        if (flush) begin
          pc <= alu_result;
          if_id_instruction <= 32'h00000013;
          if_id_pc <= 32'b0;
        end else begin
          pc <= pc + 4;
          if_id_instruction <= im_instruction;
          if_id_pc <= pc;
        end
      end
    end
  end

  reg delayed_reset;
  reg delayed_flush;

  // ID/EX pipeline registers
  always @(posedge clock) begin
    delayed_reset <= reset;
    delayed_flush <= flush;
    if (reset) begin
      ex_opcode <= 7'b0;
      ex_rd <= 5'b0;
      ex_funct3 <= 3'b0;
      ex_rs1 <= 5'b0;
      ex_rs2 <= 5'b0;
      ex_funct7 <= 7'b0;
      ex_imm <= 32'b0;
      ex_shamt <= 5'b0;
      ex_r_rs1 <= 32'b0;
      ex_r_rs2 <= 32'b0;
      ex_pc <= 32'b0;
    end else begin
      if (stall) begin
        // insert NOP
        ex_opcode <= 7'b0010011; 
        ex_rd <= 5'b00000;
        ex_funct3 <= 3'b000;   
        ex_rs1 <= 5'b00000;
        ex_rs2 <= 5'b00000;
        ex_funct7 <= 7'b0000000;
        ex_imm <= 32'b0;
        ex_shamt <= 5'b0;
        ex_r_rs1 <= 32'b0;
        ex_r_rs2 <= 32'b0;
        ex_pc <= if_id_pc;
      end else if (flush) begin
        // flush ID/EX by inserting a NOP so wrong-path instruction is squashed
        ex_opcode <= 7'b0010011;
        ex_rd <= 5'b00000;
        ex_funct3 <= 3'b000;
        ex_rs1 <= 5'b00000;
        ex_rs2 <= 5'b00000;
        ex_funct7 <= 7'b0000000;
        ex_imm <= 32'b0;
        ex_shamt <= 5'b0;
        ex_r_rs1 <= 32'b0;
        ex_r_rs2 <= 32'b0;
        ex_pc <= if_id_pc;
      end else begin
        ex_opcode <= id_opcode;
        ex_rd <= id_rd;
        ex_funct3 <= id_funct3;
        ex_rs1 <= id_rs1;
        ex_rs2 <= id_rs2;
        ex_funct7 <= id_funct7;
        ex_imm <= id_imm;
        ex_shamt <= id_shamt;
        ex_r_rs1 <= id_r_rs1;
        ex_r_rs2 <= id_r_rs2;
        ex_pc <= if_id_pc;
      end
    end
  end

  // EX/MEM pipeline registers
  always @(posedge clock) begin
    if (reset) begin
      mem_alu_result <= 32'b0;
      mem_br_taken <= 1'b0;
      mem_rs2 <= 32'b0;
      mem_rs2_addr <= 5'b0;
      mem_rd <= 5'b0;
      mem_funct3 <= 3'b0;
      mem_opcode <= 7'b0;
      mem_pc <= 32'b0;
    end else begin
      mem_alu_result <= alu_result;
      mem_br_taken <= br_taken;
      mem_rs2 <= ex_operand2;
      mem_rs2_addr <= ex_rs2;
      mem_rd <= ex_rd;
      mem_funct3 <= ex_funct3;
      mem_opcode <= ex_opcode;
      mem_pc <= ex_pc;
    end
  end

  // MEM/WB pipeline registers
  always @(posedge clock) begin
    if (reset) begin
      wb_mem_data <= 32'b0;
      wb_alu_result <= 32'b0;
      wb_rd <= 5'b0;
      wb_opcode <= 7'b0;
      wb_pc <= 32'b0;
      wb_funct3 <= 3'b0;
    end else begin
      wb_mem_data <= mem_data;
      wb_alu_result <= mem_alu_result;
      wb_rd <= mem_rd;
      wb_opcode <= mem_opcode;
      wb_pc <= mem_pc;
      wb_funct3 <= mem_funct3;
    end
  end

endmodule