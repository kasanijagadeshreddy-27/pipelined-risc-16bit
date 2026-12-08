// ============================================================================
// MODULE: 16-bit 5-Stage Pipelined RISC Processor (UPDATED TO NEW ISA TABLE)
// ============================================================================
module pipelined_risc_16bit (
    input wire clk,
    input wire reset,
    
    // --- DASHBOARD OUTPUTS ---
    output wire [15:0] pc_out,
    output wire [15:0] instruction_out,
    output wire [15:0] alu_result_out,
    output wire        jump_taken_out
);

    // --------------------------------------------------------
    // INTERNAL MEMORY & REGISTERS
    // --------------------------------------------------------
    reg [15:0] instruction_memory [0:255]; 
    reg [15:0] data_memory [0:255];        
    reg [15:0] register_file [0:15];       
    reg [15:0] pc;                         

    wire Jump_Taken; 

    // --------------------------------------------------------
    // PIPELINE REGISTERS (Declared FIRST to avoid warnings)
    // --------------------------------------------------------
    reg [15:0] IF_ID_PC, IF_ID_Inst;
    
    reg [15:0] ID_EX_PC, ID_EX_RegData1, ID_EX_RegData2, ID_EX_Offset;
    reg [3:0]  ID_EX_ALUOp, ID_EX_DestReg, ID_EX_Rs1, ID_EX_Rs2;
    reg        ID_EX_MemRead, ID_EX_MemWrite, ID_EX_RegWrite, ID_EX_MemToReg;
    reg        ID_EX_Jump;
    
    reg [15:0] EX_MEM_ALUResult, EX_MEM_WriteData;
    reg [3:0]  EX_MEM_DestReg;
    reg        EX_MEM_MemRead, EX_MEM_MemWrite, EX_MEM_RegWrite, EX_MEM_MemToReg;
    
    reg [15:0] MEM_WB_MemData, MEM_WB_ALUResult;
    reg [3:0]  MEM_WB_DestReg;
    reg        MEM_WB_RegWrite, MEM_WB_MemToReg;

    wire [15:0] Target_PC;
    reg  [1:0]  ForwardA;
    reg  [1:0]  ForwardB;
    reg  [15:0] alu_input_1;
    reg  [15:0] alu_input_2;
    wire [15:0] wb_data = MEM_WB_MemToReg ? MEM_WB_MemData : MEM_WB_ALUResult;

    // --------------------------------------------------------
    // ASSIGN DASHBOARD OUTPUTS (Used SECOND)
    // --------------------------------------------------------
    assign pc_out = pc;
    assign instruction_out = IF_ID_Inst;
    assign alu_result_out = EX_MEM_ALUResult;
    assign jump_taken_out = Jump_Taken;

    // ========================================================
    // STAGE 1: INSTRUCTION FETCH (IF)
    // ========================================================
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            pc <= 16'b0;
            IF_ID_Inst <= 16'b0;
            IF_ID_PC <= 16'b0;
        end else begin
            if (Jump_Taken) begin
                pc <= Target_PC;      // Jump!
                IF_ID_Inst <= 16'b0;  // FLUSH: Insert NOP
                IF_ID_PC <= 16'b0;
            end else begin
                pc <= pc + 1;         
                IF_ID_Inst <= instruction_memory[pc];
                IF_ID_PC <= pc;
            end
        end
    end

       // ========================================================
    // STAGE 2: INSTRUCTION DECODE (ID) & REGISTER READ
    // ========================================================
    always @(posedge clk or posedge reset) begin
        if (reset || Jump_Taken) begin
            ID_EX_PC <= 0; ID_EX_RegData1 <= 0; ID_EX_RegData2 <= 0; ID_EX_Offset <= 0;
            ID_EX_ALUOp <= 0; ID_EX_DestReg <= 0; ID_EX_Rs1 <= 0; ID_EX_Rs2 <= 0;
            ID_EX_MemRead <= 0; ID_EX_MemWrite <= 0; ID_EX_RegWrite <= 0; ID_EX_MemToReg <= 0;
            ID_EX_Jump <= 0;
        end else begin
            ID_EX_ALUOp   <= IF_ID_Inst[15:12]; 
            ID_EX_DestReg <= IF_ID_Inst[11:8];
            ID_EX_Rs1     <= IF_ID_Inst[7:4];
            ID_EX_Rs2     <= IF_ID_Inst[3:0];
            ID_EX_Offset  <= {8'b0, IF_ID_Inst[7:0]}; // Zero extended for MVI/JUMP
            
            // ---- CHANGED: bypass WB data into ID when the same register is being written ----
            ID_EX_RegData1 <= (MEM_WB_RegWrite && MEM_WB_DestReg != 0 && MEM_WB_DestReg == IF_ID_Inst[7:4])
                              ? wb_data : register_file[IF_ID_Inst[7:4]];
            ID_EX_RegData2 <= (MEM_WB_RegWrite && MEM_WB_DestReg != 0 && MEM_WB_DestReg == IF_ID_Inst[3:0])
                              ? wb_data : register_file[IF_ID_Inst[3:0]];
            // ---------------------------------------------------------------------------------

            ID_EX_PC       <= IF_ID_PC;
            
            // EXACT MAPPING TO YOUR IMAGE TABLE
            case (IF_ID_Inst[15:12])
                4'h0: begin // HLT (NOP)
                    ID_EX_RegWrite <= 0; ID_EX_MemRead <= 0; ID_EX_MemWrite <= 0; ID_EX_MemToReg <= 0; ID_EX_Jump <= 0; end
                4'h1, 4'h2, 4'h3, 4'h4, 4'h5, 4'h6, 4'h7, 4'h8, 4'h9, 4'ha, 4'hb, 4'hc: begin 
                    // ADD, SUB, MUL, AND, OR, XOR, NOT, SHL, SHR, INC, DEC, MVI
                    ID_EX_RegWrite <= 1; ID_EX_MemRead <= 0; ID_EX_MemWrite <= 0; ID_EX_MemToReg <= 0; ID_EX_Jump <= 0; end
                4'hd: begin // LOAD
                    ID_EX_RegWrite <= 1; ID_EX_MemRead <= 1; ID_EX_MemWrite <= 0; ID_EX_MemToReg <= 1; ID_EX_Jump <= 0; end
                4'he: begin // STORE
                    ID_EX_RegWrite <= 0; ID_EX_MemRead <= 0; ID_EX_MemWrite <= 1; ID_EX_MemToReg <= 0; ID_EX_Jump <= 0; end
                4'hf: begin // JUMP
                    ID_EX_RegWrite <= 0; ID_EX_MemRead <= 0; ID_EX_MemWrite <= 0; ID_EX_MemToReg <= 0; ID_EX_Jump <= 1; end
            endcase
        end
    end

    // ========================================================
    // FORWARDING UNIT
    // ========================================================
    always @(*) begin
        ForwardA = 2'b00; ForwardB = 2'b00;
        if (EX_MEM_RegWrite && (EX_MEM_DestReg != 0) && (EX_MEM_DestReg == ID_EX_Rs1)) ForwardA = 2'b10;
        if (EX_MEM_RegWrite && (EX_MEM_DestReg != 0) && (EX_MEM_DestReg == ID_EX_Rs2)) ForwardB = 2'b10;
        if (MEM_WB_RegWrite && (MEM_WB_DestReg != 0) && !(EX_MEM_RegWrite && (EX_MEM_DestReg != 0) && (EX_MEM_DestReg == ID_EX_Rs1)) && (MEM_WB_DestReg == ID_EX_Rs1)) ForwardA = 2'b01;
        if (MEM_WB_RegWrite && (MEM_WB_DestReg != 0) && !(EX_MEM_RegWrite && (EX_MEM_DestReg != 0) && (EX_MEM_DestReg == ID_EX_Rs2)) && (MEM_WB_DestReg == ID_EX_Rs2)) ForwardB = 2'b01;
    end
    // ========================================================
    // STAGE 3: EXECUTE (EX)
    // ========================================================
    assign Target_PC = ID_EX_PC + ID_EX_Offset;
    assign Jump_Taken = ID_EX_Jump;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            EX_MEM_ALUResult <= 0; EX_MEM_WriteData <= 0; EX_MEM_DestReg <= 0;
            EX_MEM_MemRead <= 0; EX_MEM_MemWrite <= 0; EX_MEM_RegWrite <= 0; EX_MEM_MemToReg <= 0;
        end else begin
            EX_MEM_MemRead  <= ID_EX_MemRead;
            EX_MEM_MemWrite <= ID_EX_MemWrite;
            EX_MEM_RegWrite <= ID_EX_RegWrite;
            EX_MEM_MemToReg <= ID_EX_MemToReg;
            EX_MEM_DestReg  <= ID_EX_DestReg;

            case (ForwardA)
                2'b00: alu_input_1 = ID_EX_RegData1;
                2'b10: alu_input_1 = EX_MEM_ALUResult;
                2'b01: alu_input_1 = (MEM_WB_MemToReg) ? MEM_WB_MemData : MEM_WB_ALUResult;
                default: alu_input_1 = ID_EX_RegData1;
            endcase

            case (ForwardB)
                2'b00: alu_input_2 = ID_EX_RegData2;
                2'b10: alu_input_2 = EX_MEM_ALUResult;
                2'b01: alu_input_2 = (MEM_WB_MemToReg) ? MEM_WB_MemData : MEM_WB_ALUResult;
                default: alu_input_2 = ID_EX_RegData2;
            endcase

            EX_MEM_WriteData <= alu_input_2; // For STORE

            // EXACT MAPPING TO YOUR IMAGE TABLE
            case (ID_EX_ALUOp)
                4'h1: EX_MEM_ALUResult <= alu_input_1 + alu_input_2; // ADD
                4'h2: EX_MEM_ALUResult <= alu_input_1 - alu_input_2; // SUB
                4'h3: EX_MEM_ALUResult <= alu_input_1 * alu_input_2; // MUL
                4'h4: EX_MEM_ALUResult <= alu_input_1 & alu_input_2; // AND
                4'h5: EX_MEM_ALUResult <= alu_input_1 | alu_input_2; // OR
                4'h6: EX_MEM_ALUResult <= alu_input_1 ^ alu_input_2; // XOR
                4'h7: EX_MEM_ALUResult <= ~alu_input_1;              // NOT
                4'h8: EX_MEM_ALUResult <= alu_input_1 << 1;          // SHL (Shift left by 1)
                4'h9: EX_MEM_ALUResult <= alu_input_1 >> 1;          // SHR (Shift right by 1)
                4'ha: EX_MEM_ALUResult <= alu_input_1 + 1;           // INC
                4'hb: EX_MEM_ALUResult <= alu_input_1 - 1;           // DEC
                4'hc: EX_MEM_ALUResult <= ID_EX_Offset;              // MVI (Move Immediate)
                default: EX_MEM_ALUResult <= alu_input_1;            // LOAD/STORE base addresses
            endcase
        end
    end

    // ========================================================
    // STAGE 4: MEMORY ACCESS (MEM) & STAGE 5: WRITE BACK (WB)
    // ========================================================
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            MEM_WB_MemData <= 0; MEM_WB_ALUResult <= 0; MEM_WB_DestReg <= 0; MEM_WB_RegWrite <= 0; MEM_WB_MemToReg <= 0;
        end else begin
            if (EX_MEM_MemWrite) data_memory[EX_MEM_ALUResult] <= EX_MEM_WriteData;
            if (EX_MEM_MemRead) MEM_WB_MemData <= data_memory[EX_MEM_ALUResult];
            else MEM_WB_MemData <= 16'b0;
            
            MEM_WB_ALUResult <= EX_MEM_ALUResult; MEM_WB_DestReg <= EX_MEM_DestReg;
            MEM_WB_RegWrite <= EX_MEM_RegWrite; MEM_WB_MemToReg <= EX_MEM_MemToReg;
        end
    end

    always @(posedge clk) begin
        if (MEM_WB_RegWrite && MEM_WB_DestReg != 0) begin
            if (MEM_WB_MemToReg) register_file[MEM_WB_DestReg] <= MEM_WB_MemData;
            else register_file[MEM_WB_DestReg] <= MEM_WB_ALUResult;
        end
    end
endmodule
