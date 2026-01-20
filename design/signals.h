/* Your Code Below! Enable the following define's
 * and replace ??? with actual wires */
// ----- signals -----
// You will also need to define PC properly
`define F_PC                pc
`define F_INSN              im_instruction

`define D_PC                if_id_pc
`define D_OPCODE            id_opcode
`define D_RD                id_rd
`define D_RS1               id_rs1
`define D_RS2               id_rs2
`define D_FUNCT3            id_funct3
`define D_FUNCT7            id_funct7
`define D_IMM               id_imm
`define D_SHAMT             id_shamt

`define R_WRITE_ENABLE      wen
`define R_WRITE_DESTINATION wb_rd
`define R_WRITE_DATA        w_data
`define R_READ_RS1          id_rs1
`define R_READ_RS2          id_rs2
`define R_READ_RS1_DATA     id_r_rs1
`define R_READ_RS2_DATA     id_r_rs2

`define E_PC                ex_pc
`define E_ALU_RES           alu_result
`define E_BR_TAKEN          br_taken

`define M_PC                mem_pc
`define M_ADDRESS           m_address
`define M_RW                m_rw
`define M_SIZE_ENCODED      m_size_encoded
`define M_DATA              m_data

`define W_PC                wb_pc
`define W_ENABLE            w_enable
`define W_DESTINATION       wb_rd
`define W_DATA              w_data

`define IMEMORY             imem
`define DMEMORY             dmem

// ----- signals -----

// ----- design -----
`define TOP_MODULE                 pd
// ----- design -----
