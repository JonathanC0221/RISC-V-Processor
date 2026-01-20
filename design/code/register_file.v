
module register_file (
    input  wire clock,
    input  wire [4:0] addr_rs1,
    input  wire [4:0] addr_rs2,
    input  wire [4:0] addr_rd,
    input  wire [31:0] data_rd,
    output reg [31:0] data_rs1,
    output reg [31:0] data_rs2,
    input  wire write_enable
);
    // duplicate storage so each read port maps cleanly onto block RAM
    (* ram_style = "block" *) reg [31:0] registers_rs1 [0:31];
    (* ram_style = "block" *) reg [31:0] registers_rs2 [0:31];
    integer i;

    initial begin
        for (i = 0; i < 32; i = i + 1) begin
            registers_rs1[i] = 32'b0;
            registers_rs2[i] = 32'b0;
        end
        registers_rs1[2] = 32'h01000000 + `MEM_DEPTH; //register x2
        registers_rs2[2] = 32'h01000000 + `MEM_DEPTH;
    end

    //read
    // synchronous read + write: register-file outputs change on clock edge
    always @(posedge clock) begin
        // write (happens on posedge)
        if (write_enable) begin
            registers_rs1[addr_rd] <= data_rd;
            registers_rs2[addr_rd] <= data_rd;
        end

        // synchronous read: present data for provided addresses
        data_rs1 <= (addr_rs1 == 0) ? 32'b0 : registers_rs1[addr_rs1];
        data_rs2 <= (addr_rs2 == 0) ? 32'b0 : registers_rs2[addr_rs2];
    end

endmodule
