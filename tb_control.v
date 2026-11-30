`timescale 1ns/1ps
`default_nettype none
`include "rv16_defs.vh"

module tb_control;

    reg         clk;
    reg         id_valid;
    reg  [31:0] id_inst;
    reg  [15:0] id_pc;
    reg  [5:0]  inst_id;
    reg  [1:0]  priv;
    reg         id_exc_in;
    reg  [3:0]  id_exc_cause_in;
    reg  [15:0] id_exc_tval_in;

    wire [29:0] id_ctrl;
    wire [2:0]  imm_type;
    wire        uses_rs1;
    wire        uses_rs2;
    wire        id_exc;
    wire [3:0]  id_exc_cause;
    wire [15:0] id_exc_tval;

    wire        rf_wen = id_ctrl[`C_RF_WEN];
    wire [3:0]  alu_op = id_ctrl[`C_ALU_OP];
    wire [1:0]  wb_sel = id_ctrl[`C_WB_SEL];
    wire        mem_rd = id_ctrl[`C_MEM_RD];
    wire        br     = id_ctrl[`C_BR];
    wire        mret   = id_ctrl[`C_MRET];

    integer errors;
    integer i;

    reg [29:0] exp_ctrl;
    reg [2:0]  exp_imm;
    reg        exp_rs1;
    reg        exp_rs2;
    reg        exp_exc;
    reg [3:0]  exp_cause;
    reg [15:0] exp_tval;

    initial clk = 1'b0;
    always #10 clk = ~clk;

    control dut (
        .id_valid(id_valid),
        .id_inst(id_inst),
        .id_pc(id_pc),
        .inst_id(inst_id),
        .priv(priv),
        .id_exc_in(id_exc_in),
        .id_exc_cause_in(id_exc_cause_in),
        .id_exc_tval_in(id_exc_tval_in),
        .id_ctrl(id_ctrl),
        .imm_type(imm_type),
        .uses_rs1(uses_rs1),
        .uses_rs2(uses_rs2),
        .id_exc(id_exc),
        .id_exc_cause(id_exc_cause),
        .id_exc_tval(id_exc_tval)
    );

    // Generate the expected outputs for one instruction.
    task run_case;
        input [5:0]  test_id;
        input [31:0] test_inst;
        input [1:0]  test_priv;
        input        test_valid;
        input        test_if_exc;
        input [3:0]  test_if_cause;
        input [15:0] test_if_tval;

        reg [29:0] c;
        reg [2:0]  im;
        reg        r1;
        reg        r2;
        reg        ex;
        reg [3:0]  cause;
        reg [15:0] tval;

        begin
            id_valid       = test_valid;
            id_inst        = test_inst;
            id_pc          = 16'h1234;
            inst_id        = test_id;
            priv           = test_priv;
            id_exc_in      = test_if_exc;
            id_exc_cause_in = test_if_cause;
            id_exc_tval_in  = test_if_tval;

            c     = 30'd0;
            im    = `IMM_I;
            r1    = 1'b0;
            r2    = 1'b0;
            ex    = 1'b0;
            cause = 4'd0;
            tval  = 16'd0;

            case (test_id)

                `I_LUI: begin
                    c[`C_RF_WEN] = 1'b1;
                    c[`C_A_SEL]  = `A_ZERO;
                    c[`C_B_SEL]  = `B_IMM;
                    c[`C_ALU_OP] = `ALU_ADD;
                    im = `IMM_U;
                end

                `I_AUIPC: begin
                    c[`C_RF_WEN] = 1'b1;
                    c[`C_A_SEL]  = `A_PC;
                    c[`C_B_SEL]  = `B_IMM;
                    im = `IMM_U;
                end

                `I_JAL: begin
                    c[`C_RF_WEN] = 1'b1;
                    c[`C_JAL]    = 1'b1;
                    c[`C_A_SEL]  = `A_PC;
                    c[`C_B_SEL]  = `B_FOUR;
                    im = `IMM_J;
                end

                `I_JALR: begin
                    c[`C_RF_WEN] = 1'b1;
                    c[`C_JALR]   = 1'b1;
                    c[`C_A_SEL]  = `A_PC;
                    c[`C_B_SEL]  = `B_FOUR;
                    im = `IMM_I;
                    r1 = 1'b1;
                end

                `I_BEQ, `I_BNE, `I_BLT,
                `I_BGE, `I_BLTU, `I_BGEU: begin
                    c[`C_BR]    = 1'b1;
                    c[`C_BR_F3] = test_inst[14:12];
                    im = `IMM_B;
                    r1 = 1'b1;
                    r2 = 1'b1;
                end

                `I_LB, `I_LH, `I_LBU: begin
                    c[`C_RF_WEN] = 1'b1;
                    c[`C_MEM_RD] = 1'b1;
                    c[`C_WB_SEL] = `WB_MEM;
                    c[`C_A_SEL]  = `A_RS1;
                    c[`C_B_SEL]  = `B_IMM;
                    im = `IMM_I;
                    r1 = 1'b1;

                    if (test_id == `I_LH)
                        c[`C_MEM_SIZE] = `SZ_H;
                    else
                        c[`C_MEM_SIZE] = `SZ_B;

                    if (test_id == `I_LBU)
                        c[`C_MEM_UNS] = 1'b1;
                end

                `I_SB, `I_SH: begin
                    c[`C_MEM_WR] = 1'b1;
                    c[`C_A_SEL]  = `A_RS1;
                    c[`C_B_SEL]  = `B_IMM;
                    im = `IMM_S;
                    r1 = 1'b1;
                    r2 = 1'b1;

                    if (test_id == `I_SH)
                        c[`C_MEM_SIZE] = `SZ_H;
                    else
                        c[`C_MEM_SIZE] = `SZ_B;
                end

                `I_ADDI, `I_SLTI, `I_SLTIU,
                `I_XORI, `I_ORI, `I_ANDI,
                `I_SLLI, `I_SRLI, `I_SRAI: begin
                    c[`C_RF_WEN] = 1'b1;
                    c[`C_A_SEL]  = `A_RS1;
                    c[`C_B_SEL]  = `B_IMM;
                    im = `IMM_I;
                    r1 = 1'b1;

                    case (test_id)
                        `I_SLTI:  c[`C_ALU_OP] = `ALU_SLT;
                        `I_SLTIU: c[`C_ALU_OP] = `ALU_SLTU;
                        `I_XORI:  c[`C_ALU_OP] = `ALU_XOR;
                        `I_ORI:   c[`C_ALU_OP] = `ALU_OR;
                        `I_ANDI:  c[`C_ALU_OP] = `ALU_AND;
                        `I_SLLI:  c[`C_ALU_OP] = `ALU_SLL;
                        `I_SRLI:  c[`C_ALU_OP] = `ALU_SRL;
                        `I_SRAI:  c[`C_ALU_OP] = `ALU_SRA;
                        default:  c[`C_ALU_OP] = `ALU_ADD;
                    endcase
                end

                `I_ADD, `I_SUB, `I_SLL, `I_SLT,
                `I_SLTU, `I_XOR, `I_SRL, `I_SRA,
                `I_OR, `I_AND: begin
                    c[`C_RF_WEN] = 1'b1;
                    c[`C_A_SEL]  = `A_RS1;
                    c[`C_B_SEL]  = `B_RS2;
                    r1 = 1'b1;
                    r2 = 1'b1;

                    case (test_id)
                        `I_SUB:  c[`C_ALU_OP] = `ALU_SUB;
                        `I_SLL:  c[`C_ALU_OP] = `ALU_SLL;
                        `I_SLT:  c[`C_ALU_OP] = `ALU_SLT;
                        `I_SLTU: c[`C_ALU_OP] = `ALU_SLTU;
                        `I_XOR:  c[`C_ALU_OP] = `ALU_XOR;
                        `I_SRL:  c[`C_ALU_OP] = `ALU_SRL;
                        `I_SRA:  c[`C_ALU_OP] = `ALU_SRA;
                        `I_OR:   c[`C_ALU_OP] = `ALU_OR;
                        `I_AND:  c[`C_ALU_OP] = `ALU_AND;
                        default: c[`C_ALU_OP] = `ALU_ADD;
                    endcase
                end

                `I_MUL, `I_MULH, `I_MULHSU, `I_MULHU,
                `I_DIV, `I_DIVU, `I_REM, `I_REMU: begin
                    c[`C_RF_WEN] = 1'b1;
                    c[`C_MD_EN]  = 1'b1;
                    c[`C_MD_OP]  = test_inst[14:12];
                    c[`C_A_SEL]  = `A_RS1;
                    c[`C_B_SEL]  = `B_RS2;
                    r1 = 1'b1;
                    r2 = 1'b1;
                end

                `I_CSRRW, `I_CSRRS, `I_CSRRC: begin
                    c[`C_RF_WEN] = 1'b1;
                    c[`C_CSR_EN] = 1'b1;
                    c[`C_WB_SEL] = `WB_CSR;
                    c[`C_A_SEL]  = `A_RS1;
                    c[`C_B_SEL]  = `B_ZERO;
                    r1 = 1'b1;

                    case (test_id)
                        `I_CSRRW: c[`C_CSR_OP] = `CSR_W;
                        `I_CSRRS: begin
                            if (test_inst[19:15] == 5'd0)
                                c[`C_CSR_OP] = `CSR_READ;
                            else
                                c[`C_CSR_OP] = `CSR_S;
                        end
                        `I_CSRRC: begin
                            if (test_inst[19:15] == 5'd0)
                                c[`C_CSR_OP] = `CSR_READ;
                            else
                                c[`C_CSR_OP] = `CSR_C;
                        end
                    endcase
                end

                `I_CSRRWI, `I_CSRRSI, `I_CSRRCI: begin
                    c[`C_RF_WEN] = 1'b1;
                    c[`C_CSR_EN] = 1'b1;
                    c[`C_WB_SEL] = `WB_CSR;
                    c[`C_A_SEL]  = `A_ZERO;
                    c[`C_B_SEL]  = `B_IMM;
                    im = `IMM_Z;

                    case (test_id)
                        `I_CSRRWI: c[`C_CSR_OP] = `CSR_W;
                        `I_CSRRSI: begin
                            if (test_inst[19:15] == 5'd0)
                                c[`C_CSR_OP] = `CSR_READ;
                            else
                                c[`C_CSR_OP] = `CSR_S;
                        end
                        `I_CSRRCI: begin
                            if (test_inst[19:15] == 5'd0)
                                c[`C_CSR_OP] = `CSR_READ;
                            else
                                c[`C_CSR_OP] = `CSR_C;
                        end
                    endcase
                end

                `I_MRET: begin
                    if (test_priv == `PRIV_M)
                        c[`C_MRET] = 1'b1;
                end

                // FENCE and WFI have no control effects.
                // ECALL, EBREAK and illegal instructions are handled below.

                default: begin
                    // No normal control signals.
                end
            endcase

            // Exception priority
            if (test_if_exc) begin
                ex    = 1'b1;
                cause = test_if_cause;
                tval  = test_if_tval;
            end
            else if ((test_id == `I_ILLEGAL) ||
                     ((test_id == `I_MRET) &&
                      (test_priv == `PRIV_U))) begin
                ex    = 1'b1;
                cause = 4'd2;
                tval  = 16'd0;
            end
            else if (test_id == `I_EBREAK) begin
                ex    = 1'b1;
                cause = 4'd3;
                tval  = 16'h1234;
            end
            else if (test_id == `I_ECALL) begin
                ex = 1'b1;
                if (test_priv == `PRIV_U)
                    cause = 4'd8;
                else
                    cause = 4'd11;
                tval = 16'd0;
            end

            // Exceptions must not cause side effects.
            if (ex) begin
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

            // Invalid ID-stage entry must produce all-zero outputs.
            if (!test_valid) begin
                c     = 30'd0;
                im    = 3'd0;
                r1    = 1'b0;
                r2    = 1'b0;
                ex    = 1'b0;
                cause = 4'd0;
                tval  = 16'd0;
            end

            exp_ctrl  = c;
            exp_imm   = im;
            exp_rs1   = r1;
            exp_rs2   = r2;
            exp_exc   = ex;
            exp_cause = cause;
            exp_tval  = tval;

            #20;

            if ((id_ctrl !== exp_ctrl) ||
                (imm_type !== exp_imm) ||
                (uses_rs1 !== exp_rs1) ||
                (uses_rs2 !== exp_rs2) ||
                (id_exc !== exp_exc) ||
                (id_exc_cause !== exp_cause) ||
                (id_exc_tval !== exp_tval)) begin

                errors = errors + 1;

                $display("ERROR: inst_id=%0d valid=%b priv=%b",
                         test_id, test_valid, test_priv);
                $display("  CTRL: expected=%h actual=%h",
                         exp_ctrl, id_ctrl);
                $display("  IMM : expected=%h actual=%h",
                         exp_imm, imm_type);
                $display("  RS1/RS2: expected=%b%b actual=%b%b",
                         exp_rs1, exp_rs2, uses_rs1, uses_rs2);
                $display("  EXC : expected=%b actual=%b",
                         exp_exc, id_exc);
                $display("  CAUSE: expected=%h actual=%h",
                         exp_cause, id_exc_cause);
                $display("  TVAL : expected=%h actual=%h",
                         exp_tval, id_exc_tval);
            end
        end
    endtask

    initial begin
        errors = 0;

        $dumpfile("tb_control.vcd");
        $dumpvars(0, tb_control);

        id_valid        = 1'b1;
        id_inst         = 32'd0;
        id_pc           = 16'h0010;
        id_exc_in       = 1'b0;
        id_exc_cause_in = 4'd0;
        id_exc_tval_in  = 16'd0;

        @(posedge clk); inst_id = `I_ADDI;  priv = `PRIV_M;
        @(posedge clk); inst_id = `I_LH;    priv = `PRIV_M;
        @(posedge clk); inst_id = `I_BEQ;   priv = `PRIV_M;
        @(posedge clk); inst_id = `I_MRET;  priv = `PRIV_M;
        @(posedge clk); inst_id = `I_MRET;  priv = `PRIV_U;
        @(posedge clk); inst_id = `I_ECALL; priv = `PRIV_U;
        @(posedge clk);

        $display("Starting control unit tests");

       
        // T04-1: Check all 53 instruction IDs.

        $display("T04-1: Checking all instruction IDs");

        for (i = 0; i <= 53; i = i + 1) begin
            run_case(i, ((i % 8) << 12) | (1 << 15),
                     `PRIV_M, 1'b1, 1'b0, 4'd0, 16'd0);
        end

      
        // T04-2: CSR operation selection.
     
        $display("T04-2: Checking CSR operation selection");

        run_case(`I_CSRRW,  32'd0, `PRIV_M, 1'b1, 0, 0, 0);
        run_case(`I_CSRRS,  32'd0, `PRIV_M, 1'b1, 0, 0, 0);
        run_case(`I_CSRRS,  (1 << 15), `PRIV_M, 1'b1, 0, 0, 0);
        run_case(`I_CSRRC,  32'd0, `PRIV_M, 1'b1, 0, 0, 0);
        run_case(`I_CSRRC,  (1 << 15), `PRIV_M, 1'b1, 0, 0, 0);

        run_case(`I_CSRRWI, 32'd0, `PRIV_M, 1'b1, 0, 0, 0);
        run_case(`I_CSRRSI, 32'd0, `PRIV_M, 1'b1, 0, 0, 0);
        run_case(`I_CSRRSI, (1 << 15), `PRIV_M, 1'b1, 0, 0, 0);
        run_case(`I_CSRRCI, 32'd0, `PRIV_M, 1'b1, 0, 0, 0);
        run_case(`I_CSRRCI, (1 << 15), `PRIV_M, 1'b1, 0, 0, 0);

       
        // T04-3: MRET in M-mode and U-mode.
  
        $display("T04-3: Checking MRET privilege");

        run_case(`I_MRET, 32'd0, `PRIV_M, 1'b1, 0, 0, 0);
        run_case(`I_MRET, 32'd0, `PRIV_U, 1'b1, 0, 0, 0);


        // T04-4: ECALL and EBREAK exceptions.
  
        $display("T04-4: Checking ECALL and EBREAK");

        run_case(`I_ECALL, 32'd0, `PRIV_U, 1'b1, 0, 0, 0);
        run_case(`I_ECALL, 32'd0, `PRIV_M, 1'b1, 0, 0, 0);
        run_case(`I_EBREAK, 32'd0, `PRIV_M, 1'b1, 0, 0, 0);


        // T04-5: Incoming IF exception has highest priority.
 
        $display("T04-5: Checking incoming exception priority");

        run_case(`I_ILLEGAL, 32'd0, `PRIV_M, 1'b1,
                 1'b1, 4'd1, 16'hABCD);

        run_case(`I_ECALL, 32'd0, `PRIV_U, 1'b1,
                 1'b1, 4'd5, 16'h5678);

        // T04-6: Invalid instruction must give all zeros.
     
        $display("T04-6: Checking id_valid = 0");

        for (i = 0; i <= 53; i = i + 1) begin
            run_case(i, 32'hFFFFFFFF, `PRIV_M, 1'b0,
                     1'b1, 4'd3, 16'hFFFF);
        end

        // T04-7: Check exception side effects.
  
        $display("T04-7: Checking side effects during exceptions");

        run_case(`I_ILLEGAL, 32'd0, `PRIV_M, 1'b1, 0, 0, 0);
        run_case(`I_MRET, 32'd0, `PRIV_U, 1'b1, 0, 0, 0);
        run_case(`I_EBREAK, 32'd0, `PRIV_M, 1'b1, 0, 0, 0);
        run_case(`I_ECALL, 32'd0, `PRIV_U, 1'b1, 0, 0, 0);
        run_case(`I_ECALL, 32'd0, `PRIV_M, 1'b1, 0, 0, 0);
        run_case(`I_ADD, 32'd0, `PRIV_M, 1'b1,
                 1'b1, 4'd4, 16'h4321);

 
        // T04-8: Check register-use flags.

        $display("T04-8: Checking register-use flags");

        run_case(`I_LUI,    32'd0, `PRIV_M, 1'b1, 0, 0, 0);
        run_case(`I_AUIPC,  32'd0, `PRIV_M, 1'b1, 0, 0, 0);
        run_case(`I_JAL,    32'd0, `PRIV_M, 1'b1, 0, 0, 0);
        run_case(`I_JALR,   32'd0, `PRIV_M, 1'b1, 0, 0, 0);
        run_case(`I_BEQ,    32'd0, `PRIV_M, 1'b1, 0, 0, 0);
        run_case(`I_LB,     32'd0, `PRIV_M, 1'b1, 0, 0, 0);
        run_case(`I_SB,     32'd0, `PRIV_M, 1'b1, 0, 0, 0);
        run_case(`I_ADDI,   32'd0, `PRIV_M, 1'b1, 0, 0, 0);
        run_case(`I_ADD,    32'd0, `PRIV_M, 1'b1, 0, 0, 0);
        run_case(`I_CSRRW,  32'd0, `PRIV_M, 1'b1, 0, 0, 0);
        run_case(`I_CSRRWI, 32'd0, `PRIV_M, 1'b1, 0, 0, 0);

        if (errors == 0)
            $display("PASS");
        else
            $display("FAIL: %0d errors", errors);

        $finish;
    end

endmodule

`default_nettype wire