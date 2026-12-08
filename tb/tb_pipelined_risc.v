module tb_pipelined_risc();

    reg clk;
    reg reset;
    
    // --- DASHBOARD WIRES ---
    wire [15:0] pc_out;
    wire [15:0] instruction_out;
    wire [15:0] alu_result_out;
    wire        jump_taken_out;

    pipelined_risc_16bit uut (
        .clk(clk),
        .reset(reset),
        .pc_out(pc_out),
        .instruction_out(instruction_out),
        .alu_result_out(alu_result_out),
        .jump_taken_out(jump_taken_out)
    );

    always #5 clk = ~clk; 

    integer i;

    initial begin
        // 1. Initialize Memory & Registers
        for (i = 0; i < 256; i = i + 1) begin
            uut.instruction_memory[i] = 16'h0000;
            uut.data_memory[i] = 16'h0000;
        end
        for (i = 0; i < 16; i = i + 1) begin
            uut.register_file[i] = 16'h0000;
        end

        // 2. Machine Code Program - ALL 16 INSTRUCTIONS IN ORDER!
        // ------------------------------------------------------------------
        
        // 0: MVI R1, 10   -> R1 = 10 (Opcode C | Dest 1 | Data 0A)
        uut.instruction_memory[0]  = 16'hC10A; 
        
        // 1: MVI R2, 5    -> R2 = 5 (Opcode C | Dest 2 | Data 05)
        uut.instruction_memory[1]  = 16'hC205; 
        
        // 2: ADD R3, R1, R2 -> R3 = 10 + 5 = 15 (Opcode 1)
        uut.instruction_memory[2]  = 16'h1312; 
        
        // 3: SUB R4, R1, R2 -> R4 = 10 - 5 = 5 (Opcode 2)
        uut.instruction_memory[3]  = 16'h2412; 
        
        // 4: MUL R5, R1, R2 -> R5 = 10 * 5 = 50 (Opcode 3)
        uut.instruction_memory[4]  = 16'h3512; 
        
        // 5: AND R6, R1, R2 -> R6 = 10 & 5 = 0 (Opcode 4)
        uut.instruction_memory[5]  = 16'h4612; 

        // 6: OR R7, R1, R2  -> R7 = 10 | 5 = 15 (Opcode 5)
        uut.instruction_memory[6]  = 16'h5712; 

        // 7: XOR R8, R1, R2 -> R8 = 10 ^ 5 = 15 (Opcode 6)
        uut.instruction_memory[7]  = 16'h6812; 

        // 8: NOT R9, R2     -> R9 = ~5 = 65530 (Opcode 7 | Dest 9 | Rs1 2 | Rs2 0)
        uut.instruction_memory[8]  = 16'h7920; 

        // 9: SHL R10, R2    -> R10 = 5 << 1 = 10 (Opcode 8 | Dest A | Rs1 2 | Rs2 0)
        uut.instruction_memory[9]  = 16'h8A20; 

        // 10: SHR R11, R2   -> R11 = 5 >> 1 = 2 (Opcode 9 | Dest B | Rs1 2 | Rs2 0)
        uut.instruction_memory[10] = 16'h9B20; 

        // 11: INC R12, R2   -> R12 = 5 + 1 = 6 (Opcode A | Dest C | Rs1 2 | Rs2 0)
        uut.instruction_memory[11] = 16'hAC20; 

        // 12: DEC R13, R2   -> R13 = 5 - 1 = 4 (Opcode B | Dest D | Rs1 2 | Rs2 0)
        uut.instruction_memory[12] = 16'hBD20; 

        // 13: STORE (R12), R2 -> Mem[6] = 5 (Opcode E | Unused 0 | Base C | Data 2)
        uut.instruction_memory[13] = 16'hE0C2; 

        // 14: LOAD R14, (R12) -> R14 = Mem[6] = 5 (Opcode D | Dest E | Base C | Unused 0)
        uut.instruction_memory[14] = 16'hDEC0; 

        // 15: JUMP +2       -> Jump to instruction 17 (Opcode F)
        uut.instruction_memory[15] = 16'hF002; 
        
        // 16: FLUSHED       -> This should NEVER execute!
        uut.instruction_memory[16] = 16'h1F12; // ADD RF, R1, R2
        
        // 17: HLT (0)       -> STOP (Opcode 0)
        uut.instruction_memory[17] = 16'h0000; 
    end

    initial begin
        clk = 0;
        reset = 1;
        #20;
        reset = 0;
        
        // Increased time to 450ns to let all 18 instructions clear the pipeline safely
        #450; 
        
        $display("========================================");
        $display("       ALL 16 OPERATIONS TESTED!        ");
        $display("========================================");
        $display("R1  (Expected 10 - MVI):   %d", uut.register_file[1]);
        $display("R2  (Expected 5  - MVI):   %d", uut.register_file[2]);
        $display("R3  (Expected 15 - ADD):   %d", uut.register_file[3]);
        $display("R4  (Expected 5  - SUB):   %d", uut.register_file[4]);
        $display("R5  (Expected 50 - MUL):   %d", uut.register_file[5]);
        $display("R6  (Expected 0  - AND):   %d", uut.register_file[6]);
        $display("R7  (Expected 15 - OR):    %d", uut.register_file[7]);
        $display("R8  (Expected 15 - XOR):   %d", uut.register_file[8]);
        $display("R9  (Expected 65530- NOT): %d", uut.register_file[9]); // 65530 is ~5 in 16-bit unsigned
        $display("R10 (Expected 10 - SHL):   %d", uut.register_file[10]);
        $display("R11 (Expected 2  - SHR):   %d", uut.register_file[11]);
        $display("R12 (Expected 6  - INC):   %d", uut.register_file[12]);
        $display("R13 (Expected 4  - DEC):   %d", uut.register_file[13]);
        $display("R14 (Expected 5  - LOAD):  %d", uut.register_file[14]);
        $display("R15 (Expected 0 - Flushed):%d", uut.register_file[15]);
        $display("========================================");
        
        $finish;
    end

endmodule
