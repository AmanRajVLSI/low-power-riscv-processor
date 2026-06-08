`timescale 1ns / 1ps
`include "pipeline_config.vh"
`include "riscv_defs.vh"

module pipeline_core (
    input  wire        clk,
    input  wire        reset,
    output wire [31:0] debug_pc,
    output wire [31:0] debug_x3,
    output wire [31:0] debug_x5,
    output wire        halted
);
    localparam NOP = 32'h0000_0013;
    localparam HALT = 32'h0000_006f;

    reg [31:0] pc;
    reg [31:0] if_id_instr;
    reg [31:0] if_id_pc;
    reg [31:0] ex_mem_alu_result;
    reg [31:0] ex_mem_store_data;
    reg [4:0]  ex_mem_rd;
    reg        ex_mem_reg_write;
    reg        ex_mem_mem_write;
    reg        ex_mem_mem_to_reg;
    reg        halt_seen;

    wire core_active = !halt_seen;
    wire pipeline_enable = (`USE_ENABLE_CONTROL == 0) ? 1'b1 : core_active;
    wire data_active = (`USE_DATA_GATING == 0) ? 1'b1 : core_active;
    wire power_active = (`USE_POWER_GATING == 0) ? 1'b1 : core_active;

    wire [31:0] instr_raw;
    wire [31:0] instr = power_active ? instr_raw : NOP;

    reg [31:0] imem [0:255];
    reg [31:0] dmem [0:255];
    reg [31:0] regs [0:31];

    integer i;
    initial begin
        for (i = 0; i < 256; i = i + 1) begin
            imem[i] = NOP;
            dmem[i] = 32'h0;
        end
        for (i = 0; i < 32; i = i + 1)
            regs[i] = 32'h0;

        imem[0]  = 32'h00a0_0093; // addi x1, x0, 10
        imem[1]  = NOP;
        imem[2]  = NOP;
        imem[3]  = 32'h0140_0113; // addi x2, x0, 20
        imem[4]  = NOP;
        imem[5]  = NOP;
        imem[6]  = 32'h0020_81b3; // add x3, x1, x2
        imem[7]  = NOP;
        imem[8]  = NOP;
        imem[9]  = 32'h4011_8233; // sub x4, x3, x1
        imem[10] = NOP;
        imem[11] = NOP;
        imem[12] = 32'h0040_2023; // sw x4, 0(x0)
        imem[13] = NOP;
        imem[14] = NOP;
        imem[15] = 32'h0000_2283; // lw x5, 0(x0)
        imem[16] = NOP;
        imem[17] = NOP;
        imem[18] = 32'h0042_8463; // beq x5, x4, +8
        imem[19] = 32'h0010_0313; // addi x6, x0, 1
        imem[20] = HALT;
    end

    assign instr_raw = imem[pc[9:2]];

    wire [6:0] opcode = if_id_instr[6:0];
    wire [4:0] rd = if_id_instr[11:7];
    wire [2:0] funct3 = if_id_instr[14:12];
    wire [4:0] rs1 = if_id_instr[19:15];
    wire [4:0] rs2 = if_id_instr[24:20];
    wire [6:0] funct7 = if_id_instr[31:25];

    wire [31:0] rs1_data_raw = (rs1 == 5'd0) ? 32'h0 : regs[rs1];
    wire [31:0] rs2_data_raw = (rs2 == 5'd0) ? 32'h0 : regs[rs2];
    wire [31:0] rs1_data = power_active ? rs1_data_raw : 32'h0;
    wire [31:0] rs2_data = power_active ? rs2_data_raw : 32'h0;

    wire [31:0] imm_i = {{20{if_id_instr[31]}}, if_id_instr[31:20]};
    wire [31:0] imm_s = {{20{if_id_instr[31]}}, if_id_instr[31:25], if_id_instr[11:7]};
    wire [31:0] imm_b = {{19{if_id_instr[31]}}, if_id_instr[31], if_id_instr[7], if_id_instr[30:25], if_id_instr[11:8], 1'b0};

    reg reg_write;
    reg mem_write;
    reg mem_to_reg;
    reg alu_src_imm;
    reg branch;
    reg [3:0] alu_op;

    always @(*) begin
        reg_write = 1'b0;
        mem_write = 1'b0;
        mem_to_reg = 1'b0;
        alu_src_imm = 1'b0;
        branch = 1'b0;
        alu_op = `ALU_ADD;

        case (opcode)
            `OPCODE_OP: begin
                reg_write = 1'b1;
                case ({funct7, funct3})
                    {7'b0100000, 3'b000}: alu_op = `ALU_SUB;
                    {7'b0000000, 3'b111}: alu_op = `ALU_AND;
                    {7'b0000000, 3'b110}: alu_op = `ALU_OR;
                    {7'b0000000, 3'b100}: alu_op = `ALU_XOR;
                    default: alu_op = `ALU_ADD;
                endcase
            end
            `OPCODE_OP_IMM: begin
                reg_write = 1'b1;
                alu_src_imm = 1'b1;
                case (funct3)
                    3'b111: alu_op = `ALU_AND;
                    3'b110: alu_op = `ALU_OR;
                    3'b100: alu_op = `ALU_XOR;
                    default: alu_op = `ALU_ADD;
                endcase
            end
            `OPCODE_LOAD: begin
                reg_write = 1'b1;
                mem_to_reg = 1'b1;
                alu_src_imm = 1'b1;
            end
            `OPCODE_STORE: begin
                mem_write = 1'b1;
                alu_src_imm = 1'b1;
            end
            `OPCODE_BRANCH: begin
                branch = 1'b1;
                alu_op = `ALU_SUB;
            end
        endcase
    end

    wire [31:0] alu_a = data_active ? rs1_data : 32'h0;
    wire [31:0] alu_b_pre = alu_src_imm ? ((opcode == `OPCODE_STORE) ? imm_s : imm_i) : rs2_data;
    wire [31:0] alu_b = data_active ? alu_b_pre : 32'h0;

    reg [31:0] alu_result;
    always @(*) begin
        case (alu_op)
            `ALU_SUB: alu_result = alu_a - alu_b;
            `ALU_AND: alu_result = alu_a & alu_b;
            `ALU_OR:  alu_result = alu_a | alu_b;
            `ALU_XOR: alu_result = alu_a ^ alu_b;
            default:  alu_result = alu_a + alu_b;
        endcase
    end

    wire take_branch = branch && (funct3 == 3'b000) && (alu_result == 32'h0);
    wire [31:0] next_pc = take_branch ? (if_id_pc + imm_b) : (pc + 32'd4);
    wire [31:0] mem_read_data_raw = dmem[ex_mem_alu_result[9:2]];
    wire [31:0] mem_read_data = power_active ? mem_read_data_raw : 32'h0;
    wire [31:0] wb_data = ex_mem_mem_to_reg ? mem_read_data : ex_mem_alu_result;

    always @(posedge clk) begin
        if (reset) begin
            pc <= 32'h0;
            if_id_instr <= NOP;
            if_id_pc <= 32'h0;
            ex_mem_alu_result <= 32'h0;
            ex_mem_store_data <= 32'h0;
            ex_mem_rd <= 5'h0;
            ex_mem_reg_write <= 1'b0;
            ex_mem_mem_write <= 1'b0;
            ex_mem_mem_to_reg <= 1'b0;
            halt_seen <= 1'b0;
            for (i = 0; i < 32; i = i + 1)
                regs[i] <= 32'h0;
        end else begin
            if (ex_mem_reg_write && ex_mem_rd != 5'd0)
                regs[ex_mem_rd] <= wb_data;

            if (ex_mem_mem_write)
                dmem[ex_mem_alu_result[9:2]] <= ex_mem_store_data;

            if (if_id_instr == HALT)
                halt_seen <= 1'b1;

            if (pipeline_enable) begin
                pc <= next_pc;
                if_id_instr <= take_branch ? NOP : instr;
                if_id_pc <= pc;
                ex_mem_alu_result <= alu_result;
                ex_mem_store_data <= data_active && mem_write ? rs2_data : 32'h0;
                ex_mem_rd <= rd;
                ex_mem_reg_write <= reg_write;
                ex_mem_mem_write <= mem_write;
                ex_mem_mem_to_reg <= mem_to_reg;
            end
        end
    end

    assign debug_pc = pc;
    assign debug_x3 = regs[3];
    assign debug_x5 = regs[5];
    assign halted = halt_seen;
endmodule
