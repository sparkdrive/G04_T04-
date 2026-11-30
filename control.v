`default_nettype none
`include "rv16_defs.vh"

module control (
    input  wire                   id_valid,
    input  wire [31:0]            id_inst,
    input  wire [15:0]            id_pc,
    input  wire [5:0]             inst_id,
    input  wire [1:0]             priv,
    input  wire                   id_exc_in,
    input  wire [3:0]             id_exc_cause_in,
    input  wire [15:0]            id_exc_tval_in,
    output reg  [`CTRL_W-1:0]     id_ctrl,
    output reg  [2:0]             imm_type,
    output reg                    uses_rs1,
    output reg                    uses_rs2,
    output reg                    id_exc,
    output reg  [3:0]             id_exc_cause,
    output reg  [15:0]            id_exc_tval
);
    reg  [`CTRL_W-1:0] c;
    wire [2:0]         funct3   = id_inst[14:12];
    wire [4:0]         rs1_zimm = id_inst[19:15];

    always @* begin
        c            = {`CTRL_W{1'b0}};
        imm_type     = `IMM_I;
        uses_rs1     = 1'b0;
        uses_rs2     = 1'b0;
        id_exc       = 1'b0;
        id_exc_cause = 4'd0;
        id_exc_tval  = 16'd0;

        case (inst_id)
            `I_LUI: begin
                c[`C_RF_WEN] = 1'b1;
                c[`C_A_SEL]  = `A_ZERO;
                c[`C_B_SEL]  = `B_IMM;
                c[`C_ALU_OP] = `ALU_ADD;
                imm_type     = `IMM_U;
            end
            `I_AUIPC: begin
                c[`C_RF_WEN] = 1'b1;
                c[`C_A_SEL]  = `A_PC;
                c[`C_B_SEL]  = `B_IMM;
                imm_type     = `IMM_U;
            end

            `I_JAL: begin
                c[`C_RF_WEN] = 1'b1;
                c[`C_JAL]    = 1'b1;
                c[`C_A_SEL]  = `A_PC;
                c[`C_B_SEL]  = `B_FOUR;
                imm_type     = `IMM_J;
            end
            `I_JALR: begin
                c[`C_RF_WEN] = 1'b1;
                c[`C_JALR]   = 1'b1;
                c[`C_A_SEL]  = `A_PC;
                c[`C_B_SEL]  = `B_FOUR;
                imm_type     = `IMM_I;
                uses_rs1     = 1'b1;
            end

            `I_BEQ, `I_BNE, `I_BLT, `I_BGE, `I_BLTU, `I_BGEU: begin
                c[`C_BR]     = 1'b1;
                c[`C_BR_F3]  = funct3;
                imm_type     = `IMM_B;
                uses_rs1     = 1'b1;
                uses_rs2     = 1'b1;
            end

            `I_LB: begin
                c[`C_RF_WEN]   = 1'b1;
                c[`C_MEM_RD]   = 1'b1;
                c[`C_WB_SEL]   = `WB_MEM;
                c[`C_A_SEL]    = `A_RS1;
                c[`C_B_SEL]    = `B_IMM;
                c[`C_MEM_SIZE] = `SZ_B;
                imm_type       = `IMM_I;
                uses_rs1       = 1'b1;
            end
            `I_LH: begin
                c[`C_RF_WEN]   = 1'b1;
                c[`C_MEM_RD]   = 1'b1;
                c[`C_WB_SEL]   = `WB_MEM;
                c[`C_A_SEL]    = `A_RS1;
                c[`C_B_SEL]    = `B_IMM;
                c[`C_MEM_SIZE] = `SZ_H;
                imm_type       = `IMM_I;
                uses_rs1       = 1'b1;
            end
            `I_LBU: begin
                c[`C_RF_WEN]   = 1'b1;
                c[`C_MEM_RD]   = 1'b1;
                c[`C_WB_SEL]   = `WB_MEM;
                c[`C_A_SEL]    = `A_RS1;
                c[`C_B_SEL]    = `B_IMM;
                c[`C_MEM_SIZE] = `SZ_B;
                c[`C_MEM_UNS]  = 1'b1;
                imm_type       = `IMM_I;
                uses_rs1       = 1'b1;
            end

            `I_SB: begin
                c[`C_MEM_WR]   = 1'b1;
                c[`C_A_SEL]    = `A_RS1;
                c[`C_B_SEL]    = `B_IMM;
                c[`C_MEM_SIZE] = `SZ_B;
                imm_type       = `IMM_S;
                uses_rs1       = 1'b1;
                uses_rs2       = 1'b1;
            end
            `I_SH: begin
                c[`C_MEM_WR]   = 1'b1;
                c[`C_A_SEL]    = `A_RS1;
                c[`C_B_SEL]    = `B_IMM;
                c[`C_MEM_SIZE] = `SZ_H;
                imm_type       = `IMM_S;
                uses_rs1       = 1'b1;
                uses_rs2       = 1'b1;
            end

            `I_ADDI:  begin c[`C_RF_WEN]=1'b1; c[`C_A_SEL]=`A_RS1; c[`C_B_SEL]=`B_IMM; c[`C_ALU_OP]=`ALU_ADD;  imm_type=`IMM_I; uses_rs1=1'b1; end
            `I_SLTI:  begin c[`C_RF_WEN]=1'b1; c[`C_A_SEL]=`A_RS1; c[`C_B_SEL]=`B_IMM; c[`C_ALU_OP]=`ALU_SLT;  imm_type=`IMM_I; uses_rs1=1'b1; end
            `I_SLTIU: begin c[`C_RF_WEN]=1'b1; c[`C_A_SEL]=`A_RS1; c[`C_B_SEL]=`B_IMM; c[`C_ALU_OP]=`ALU_SLTU; imm_type=`IMM_I; uses_rs1=1'b1; end
            `I_XORI:  begin c[`C_RF_WEN]=1'b1; c[`C_A_SEL]=`A_RS1; c[`C_B_SEL]=`B_IMM; c[`C_ALU_OP]=`ALU_XOR;  imm_type=`IMM_I; uses_rs1=1'b1; end
            `I_ORI:   begin c[`C_RF_WEN]=1'b1; c[`C_A_SEL]=`A_RS1; c[`C_B_SEL]=`B_IMM; c[`C_ALU_OP]=`ALU_OR;   imm_type=`IMM_I; uses_rs1=1'b1; end
            `I_ANDI:  begin c[`C_RF_WEN]=1'b1; c[`C_A_SEL]=`A_RS1; c[`C_B_SEL]=`B_IMM; c[`C_ALU_OP]=`ALU_AND;  imm_type=`IMM_I; uses_rs1=1'b1; end
            `I_SLLI:  begin c[`C_RF_WEN]=1'b1; c[`C_A_SEL]=`A_RS1; c[`C_B_SEL]=`B_IMM; c[`C_ALU_OP]=`ALU_SLL;  imm_type=`IMM_I; uses_rs1=1'b1; end
            `I_SRLI:  begin c[`C_RF_WEN]=1'b1; c[`C_A_SEL]=`A_RS1; c[`C_B_SEL]=`B_IMM; c[`C_ALU_OP]=`ALU_SRL;  imm_type=`IMM_I; uses_rs1=1'b1; end
            `I_SRAI:  begin c[`C_RF_WEN]=1'b1; c[`C_A_SEL]=`A_RS1; c[`C_B_SEL]=`B_IMM; c[`C_ALU_OP]=`ALU_SRA;  imm_type=`IMM_I; uses_rs1=1'b1; end

            `I_ADD:  begin c[`C_RF_WEN]=1'b1; c[`C_A_SEL]=`A_RS1; c[`C_B_SEL]=`B_RS2; c[`C_ALU_OP]=`ALU_ADD;  uses_rs1=1'b1; uses_rs2=1'b1; end
            `I_SUB:  begin c[`C_RF_WEN]=1'b1; c[`C_A_SEL]=`A_RS1; c[`C_B_SEL]=`B_RS2; c[`C_ALU_OP]=`ALU_SUB;  uses_rs1=1'b1; uses_rs2=1'b1; end
            `I_SLL:  begin c[`C_RF_WEN]=1'b1; c[`C_A_SEL]=`A_RS1; c[`C_B_SEL]=`B_RS2; c[`C_ALU_OP]=`ALU_SLL;  uses_rs1=1'b1; uses_rs2=1'b1; end
            `I_SLT:  begin c[`C_RF_WEN]=1'b1; c[`C_A_SEL]=`A_RS1; c[`C_B_SEL]=`B_RS2; c[`C_ALU_OP]=`ALU_SLT;  uses_rs1=1'b1; uses_rs2=1'b1; end
            `I_SLTU: begin c[`C_RF_WEN]=1'b1; c[`C_A_SEL]=`A_RS1; c[`C_B_SEL]=`B_RS2; c[`C_ALU_OP]=`ALU_SLTU; uses_rs1=1'b1; uses_rs2=1'b1; end
            `I_XOR:  begin c[`C_RF_WEN]=1'b1; c[`C_A_SEL]=`A_RS1; c[`C_B_SEL]=`B_RS2; c[`C_ALU_OP]=`ALU_XOR;  uses_rs1=1'b1; uses_rs2=1'b1; end
            `I_SRL:  begin c[`C_RF_WEN]=1'b1; c[`C_A_SEL]=`A_RS1; c[`C_B_SEL]=`B_RS2; c[`C_ALU_OP]=`ALU_SRL;  uses_rs1=1'b1; uses_rs2=1'b1; end
            `I_SRA:  begin c[`C_RF_WEN]=1'b1; c[`C_A_SEL]=`A_RS1; c[`C_B_SEL]=`B_RS2; c[`C_ALU_OP]=`ALU_SRA;  uses_rs1=1'b1; uses_rs2=1'b1; end
            `I_OR:   begin c[`C_RF_WEN]=1'b1; c[`C_A_SEL]=`A_RS1; c[`C_B_SEL]=`B_RS2; c[`C_ALU_OP]=`ALU_OR;   uses_rs1=1'b1; uses_rs2=1'b1; end
            `I_AND:  begin c[`C_RF_WEN]=1'b1; c[`C_A_SEL]=`A_RS1; c[`C_B_SEL]=`B_RS2; c[`C_ALU_OP]=`ALU_AND;  uses_rs1=1'b1; uses_rs2=1'b1; end

            `I_MUL, `I_MULH, `I_MULHSU, `I_MULHU,
            `I_DIV, `I_DIVU, `I_REM, `I_REMU: begin
                c[`C_RF_WEN] = 1'b1;
                c[`C_MD_EN]  = 1'b1;
                c[`C_MD_OP]  = funct3;
                c[`C_A_SEL]  = `A_RS1;
                c[`C_B_SEL]  = `B_RS2;
                uses_rs1     = 1'b1;
                uses_rs2     = 1'b1;
            end

            `I_CSRRW: begin
                c[`C_RF_WEN] = 1'b1;
                c[`C_CSR_EN] = 1'b1;
                c[`C_WB_SEL] = `WB_CSR;
                c[`C_A_SEL]  = `A_RS1;
                c[`C_B_SEL]  = `B_ZERO;
                c[`C_CSR_OP] = `CSR_W;
                uses_rs1     = 1'b1;
            end
            `I_CSRRS: begin
                c[`C_RF_WEN] = 1'b1;
                c[`C_CSR_EN] = 1'b1;
                c[`C_WB_SEL] = `WB_CSR;
                c[`C_A_SEL]  = `A_RS1;
                c[`C_B_SEL]  = `B_ZERO;
                c[`C_CSR_OP] = (rs1_zimm == 5'd0) ? `CSR_READ : `CSR_S;
                uses_rs1     = 1'b1;
            end
            `I_CSRRC: begin
                c[`C_RF_WEN] = 1'b1;
                c[`C_CSR_EN] = 1'b1;
                c[`C_WB_SEL] = `WB_CSR;
                c[`C_A_SEL]  = `A_RS1;
                c[`C_B_SEL]  = `B_ZERO;
                c[`C_CSR_OP] = (rs1_zimm == 5'd0) ? `CSR_READ : `CSR_C;
                uses_rs1     = 1'b1;
            end

            `I_CSRRWI: begin
                c[`C_RF_WEN] = 1'b1;
                c[`C_CSR_EN] = 1'b1;
                c[`C_WB_SEL] = `WB_CSR;
                c[`C_A_SEL]  = `A_ZERO;
                c[`C_B_SEL]  = `B_IMM;
                c[`C_CSR_OP] = `CSR_W;
                imm_type     = `IMM_Z;
            end
            `I_CSRRSI: begin
                c[`C_RF_WEN] = 1'b1;
                c[`C_CSR_EN] = 1'b1;
                c[`C_WB_SEL] = `WB_CSR;
                c[`C_A_SEL]  = `A_ZERO;
                c[`C_B_SEL]  = `B_IMM;
                c[`C_CSR_OP] = (rs1_zimm == 5'd0) ? `CSR_READ : `CSR_S;
                imm_type     = `IMM_Z;
            end
            `I_CSRRCI: begin
                c[`C_RF_WEN] = 1'b1;
                c[`C_CSR_EN] = 1'b1;
                c[`C_WB_SEL] = `WB_CSR;
                c[`C_A_SEL]  = `A_ZERO;
                c[`C_B_SEL]  = `B_IMM;
                c[`C_CSR_OP] = (rs1_zimm == 5'd0) ? `CSR_READ : `CSR_C;
                imm_type     = `IMM_Z;
            end

            `I_MRET: begin
                if (priv == `PRIV_M) c[`C_MRET] = 1'b1;
            end


            default: ;
        endcase



        
    
   


        if (id_exc_in) begin
            id_exc       = 1'b1;
            id_exc_cause = id_exc_cause_in;
            id_exc_tval  = id_exc_tval_in;
        end else if ((inst_id == `I_ILLEGAL) || ((inst_id == `I_MRET) && (priv == `PRIV_U))) begin
            id_exc       = 1'b1;
            id_exc_cause = `CAUSE_ILLEGAL;
            id_exc_tval  = 16'd0;
        end else if (inst_id == `I_EBREAK) begin
            id_exc       = 1'b1;
            id_exc_cause = `CAUSE_BREAKPOINT;
            id_exc_tval  = id_pc;
        end else if (inst_id == `I_ECALL) begin
            id_exc       = 1'b1;
            id_exc_cause = (priv == `PRIV_U) ? `CAUSE_ECALL_U : `CAUSE_ECALL_M;
            id_exc_tval  = 16'd0;
        end

        if (id_exc) begin
            c[`C_RF_WEN] = 1'b0;
            c[`C_MEM_RD] = 1'b0;
            c[`C_MEM_WR] = 1'b0;
            c[`C_BR]     = 1'b0;
            c[`C_JAL]    = 1'b0;
            c[`C_JALR]   = 1'b0;
            c[`C_MD_EN]  = 1'b0;
            c[`C_CSR_EN] = 1'b0;
            c[`C_MRET]   = 1'b0;
        end

         if (!id_valid) begin
            id_ctrl      = {`CTRL_W{1'b0}};
            id_exc       = 1'b0;
            imm_type     = 3'd0;
            uses_rs1     = 1'b0;
            uses_rs2     = 1'b0;
            id_exc_cause = 4'd0;
            id_exc_tval  = 16'd0;
        end else begin
            id_ctrl      = c;
        end

        end

endmodule

`default_nettype wire