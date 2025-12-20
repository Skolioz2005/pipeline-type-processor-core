`timescale 1ns / 1ps
module CPU_Pipe(
 input wire clk, reset,
 output [PROG_ADDR_SIZE - 1 : 0] pc
 );

 localparam CMD_SIZE = 40;
 localparam DATA_SIZE = 32;
 localparam PROG_SIZE = 64;
 localparam PROG_ADDR_SIZE = $clog2(PROG_SIZE);
 localparam DATA_MEM_SIZE = 16;
 localparam RF_MEM_SIZE = 8;
 localparam COP_SIZE = 4;
 localparam RF_ADDR_SIZE = $clog2(RF_MEM_SIZE);
 localparam DATA_MEM_ADDR_SIZE = $clog2(DATA_MEM_SIZE);

    localparam NOP  = 4'd0;
    localparam LTM  = 4'd1;
    localparam MTR  = 4'd2;
    localparam RTR  = 4'd3;
    localparam JMPL = 4'd4;
    localparam INC  = 4'd5;
    localparam IMTR = 4'd7;
    localparam SUB  = 4'd8;
    localparam ADD  = 4'd9;
    localparam JMP  = 4'd10;

 reg [DATA_SIZE - 1 : 0] RF [0 : RF_MEM_SIZE - 1];
 reg [DATA_SIZE - 1 : 0] DATA_MEM [0 : DATA_MEM_SIZE - 1];
 reg [CMD_SIZE - 1 : 0] PROG_MEM [0 : PROG_SIZE - 1];

 reg [CMD_SIZE - 1 : 0] cmd_reg_0, cmd_reg_1, cmd_reg_2, cmd_reg_3;
 reg [CMD_SIZE - 1 : 0] cmd_reg_0_next, cmd_reg_1_next, cmd_reg_2_next,
cmd_reg_3_next;

 reg [DATA_SIZE - 1 : 0] opA_1, opA_2;
 reg [DATA_SIZE - 1 : 0] opA_1_next, opA_2_next;
 reg [DATA_SIZE - 1 : 0] opB;
 reg [DATA_SIZE - 1 : 0] opB_next;
 reg [2 * DATA_SIZE - 1 : 0] res, res_next;
 reg [PROG_ADDR_SIZE - 1 : 0] pc, pc_next;
// ==== initial regs ==== //
 integer i;
 initial begin
 for (i = 0; i < RF_MEM_SIZE; i = i + 1) begin
 RF[i] = {(DATA_SIZE){1'b0}};
 end
RF[1] = 1;
 for (i = 0; i < DATA_MEM_SIZE; i = i + 1) begin
 DATA_MEM[i] = {(DATA_SIZE){1'b0}};
 end

$readmemb("cmd_mem.mem", PROG_MEM);

 cmd_reg_0 = {(CMD_SIZE){1'b0}};
 cmd_reg_0_next = {(CMD_SIZE){1'b0}};
 cmd_reg_1 = {(CMD_SIZE){1'b0}};
 cmd_reg_1_next = {(CMD_SIZE){1'b0}};
 cmd_reg_2 = {(CMD_SIZE){1'b0}};
 cmd_reg_2_next = {(CMD_SIZE){1'b0}};
 cmd_reg_3 = {(CMD_SIZE){1'b0}};
 cmd_reg_3_next = {(CMD_SIZE){1'b0}};

 opA_1 = {(DATA_SIZE){1'b0}};
 opA_1_next = {(DATA_SIZE){1'b0}};
 opA_2 = {(DATA_SIZE){1'b0}};
 opA_2_next = {(DATA_SIZE){1'b0}};
 opB = {(DATA_SIZE){1'b0}};
 opB_next = {(DATA_SIZE){1'b0}};
 res = {(2 * DATA_SIZE){1'b0}};
 res_next = {(2 * DATA_SIZE){1'b0}};

 pc = {(PROG_ADDR_SIZE){1'b0}};
 pc_next = {(PROG_ADDR_SIZE){1'b0}};
 end

 // ==== First stage ==== // (fetch)
 always @(posedge clk) begin
 if (reset) begin
 cmd_reg_0 <= 0;
 end else begin
 cmd_reg_0 <= cmd_reg_0_next;
 end
 end

 always @* begin
 if (jmp_flag) begin
 cmd_reg_0_next = 0;
 cmd_reg_1_next = 0;
 cmd_reg_2_next = 0;
 cmd_reg_3_next = 0;
 end else begin
 cmd_reg_0_next = PROG_MEM[pc];
 cmd_reg_1_next = cmd_reg_0;
 cmd_reg_2_next = cmd_reg_1;
 cmd_reg_3_next = cmd_reg_2;
 end
 end


 // ==== Second stage ==== // (decode_1)
 wire [COP_SIZE - 1 : 0] cop_1 = cmd_reg_0[CMD_SIZE - 1 -: COP_SIZE];
 wire [RF_ADDR_SIZE - 1 : 0] addr_r_1_1 = cmd_reg_0[CMD_SIZE -1-  COP_SIZE -:
RF_ADDR_SIZE];
 wire [RF_ADDR_SIZE - 1 : 0] addr_r_2_1 = cmd_reg_0[CMD_SIZE -1 - COP_SIZE -
RF_ADDR_SIZE -: RF_ADDR_SIZE];

 wire [DATA_MEM_ADDR_SIZE - 1 : 0] addr_mem_1 = cmd_reg_0[CMD_SIZE - 1 -
COP_SIZE -: DATA_MEM_ADDR_SIZE];

 always @(posedge clk) begin
 if (reset) begin
 cmd_reg_1 <= 0;
 end else begin
 cmd_reg_1 <= cmd_reg_1_next;
 end
 end

always @(posedge clk) begin
 if (reset) begin
 opA_1 <= 0;
 end else begin
 opA_1 <= opA_1_next;
 end
 end

 always @* begin
 case (cop_1)
 RTR, JMPL, SUB, IMTR, ADD: begin
 if (RF_addr == addr_r_1_1 && RF_enable) begin
 opA_1_next = RF_data;
 end else begin
 opA_1_next = RF[addr_r_1_1];
 end
 end
 INC: opA_1_next = RF[1];
// RTM: begin
// if (RF_addr == addr_r_2_1 && RF_enable) begin
// opA_1_next = RF_data;
// end else begin
// opA_1_next = RF[addr_r_2_1];
// end
// end
 default: opA_1_next = opA_1;
 endcase
 end

 // ==== Third stage ==== // (decode 2)
 wire [COP_SIZE - 1 : 0] cop_2 = cmd_reg_1[CMD_SIZE - 1 -: COP_SIZE];
 wire [RF_ADDR_SIZE - 1 : 0] addr_r_1_2 = cmd_reg_1[CMD_SIZE - 1 - COP_SIZE -:
RF_ADDR_SIZE];
 wire [RF_ADDR_SIZE - 1 : 0] addr_r_2_2 = cmd_reg_1[CMD_SIZE - 1 - COP_SIZE -
RF_ADDR_SIZE -: RF_ADDR_SIZE];
 wire [DATA_MEM_ADDR_SIZE - 1 : 0] addr_mem_2 = cmd_reg_1[CMD_SIZE - 1 -
COP_SIZE -: DATA_MEM_ADDR_SIZE];



 always @(posedge clk) begin
 if (reset) begin
 cmd_reg_2 <= 0;
 end else begin
 cmd_reg_2 <= cmd_reg_2_next;
 end
 end

 always @(posedge clk) begin
 if (reset) begin
 opA_2 <= 0;
 end else begin
 opA_2 <= opA_2_next;
 end
 end
always @* begin
 opA_2_next = opA_1;
 end

 always @(posedge clk) begin
 if (reset) begin
 opB <= 0;
 end else begin
 opB <= opB_next;
 end
 end

always @* begin
 case (cop_2)
 MTR: begin
 if (mem_addr == addr_mem_2 && mem_enable) begin
 opB_next = mem_data;
 end else begin
 opB_next = DATA_MEM[addr_mem_2];
 end
 end
 JMPL, SUB, ADD: begin
 if (RF_addr == addr_r_2_2 && RF_enable) begin
 opB_next = RF_data;
 end else begin
 opB_next = RF[addr_r_2_2];
 end
 end
 INC: begin
 if (RF_addr == addr_r_1_2 && RF_enable) begin
 opB_next = RF_data;
 end else begin
 opB_next = RF[addr_r_1_2];
 end
 end
 IMTR: begin
 if (mem_addr == opA_1 && mem_enable) begin
 opB_next = mem_data;
 end else begin
 opB_next = DATA_MEM[opA_1];
 end
 end
 default: opB_next = opB;
 endcase
 end

 // ==== Fourth stage ==== // (execute)
 wire [COP_SIZE - 1 : 0] cop_3 = cmd_reg_2[CMD_SIZE - 1 -: COP_SIZE];

 always @(posedge clk) begin
 if (reset) begin
 cmd_reg_3 <= 0;
 end else begin
 cmd_reg_3 <= cmd_reg_3_next;
 end
 end

 always @(posedge clk) begin
 if (reset) begin
 res <= 0;
 end else begin
 res <= res_next;
 end
 end
always @* begin
 case (cop_3)
 RTR: res_next = opA_2;
 JMPL: res_next = opA_2 < opB;
 SUB: res_next = opA_2 - opB;
 ADD: res_next = opA_2 + opB;
 INC: res_next = opA_2 + opB;
 IMTR, MTR: res_next = opB;
 default: res_next = res;
 endcase
 end

// ==== Fiveth stage ==== // (writeback)
 wire [COP_SIZE - 1 : 0] cop_4 = cmd_reg_3[CMD_SIZE - 1 -: COP_SIZE];
 wire [DATA_MEM_ADDR_SIZE - 1 : 0] addr_mem_4 = cmd_reg_3[CMD_SIZE - 1 -
COP_SIZE -: DATA_MEM_ADDR_SIZE];
 wire [RF_ADDR_SIZE - 1 : 0] addr_r_4 = cmd_reg_3[CMD_SIZE - 1 - COP_SIZE -
DATA_MEM_ADDR_SIZE -: RF_ADDR_SIZE];
 wire [RF_ADDR_SIZE - 1 : 0] addr_r_1_4 = cmd_reg_3[CMD_SIZE - 1 - COP_SIZE -
: RF_ADDR_SIZE];
 wire [RF_ADDR_SIZE - 1 : 0] addr_r_2_4 = cmd_reg_3[CMD_SIZE - 1 - COP_SIZE -
RF_ADDR_SIZE -: RF_ADDR_SIZE];
 wire [RF_ADDR_SIZE - 1 : 0] addr_r_3_4 = cmd_reg_3[CMD_SIZE - 1 - COP_SIZE -
2*RF_ADDR_SIZE -: RF_ADDR_SIZE];
 wire [DATA_SIZE - 1 : 0] literal = cmd_reg_3[DATA_SIZE - 1 : 0];
 wire [PROG_ADDR_SIZE - 1 : 0] addr_to_jmp_4 = cmd_reg_3[PROG_ADDR_SIZE - 1 :
0];
 wire [DATA_SIZE - 1 : 0] res_lo = res[DATA_SIZE - 1 : 0];
 wire [DATA_SIZE - 1 : 0] res_hi = res[2*DATA_SIZE - 1 -: DATA_SIZE];

 reg [DATA_MEM_ADDR_SIZE - 1 : 0] mem_addr;
 reg [DATA_SIZE - 1 : 0] mem_data;
 reg [RF_ADDR_SIZE - 1 : 0] RF_addr;
 reg [DATA_SIZE - 1 : 0] RF_data;
 reg mem_enable;
 reg RF_enable;

 // ==== initial regs ==== //
 initial begin
 mem_addr = {(DATA_MEM_ADDR_SIZE){1'b0}};
 mem_data = {(DATA_SIZE){1'b0}};

 RF_addr = {(RF_ADDR_SIZE){1'b0}};
 RF_data = {(DATA_SIZE){1'b0}};

 mem_enable = 1'b0;
 RF_enable = 1'b0;
 end

 // MEM logic
 always @* begin
 case (cop_4)
 LTM: mem_addr = addr_mem_4;
 default: mem_addr = 0;
 endcase
 end

 always @* begin
 case (cop_4)
 LTM: mem_data = literal;
 default: mem_data = 0;
 endcase
 end

 always @* begin
 case (cop_4)
 LTM: mem_enable = 1;
 default: mem_enable = 0;
 endcase
 end

 always @* begin
 case (cop_4)
 MTR: RF_addr = addr_r_4;
 RTR, IMTR: RF_addr = addr_r_2_4;
 SUB, ADD: RF_addr = addr_r_3_4;
 INC: RF_addr = addr_r_1_4;
 default: RF_addr = 0;
 endcase
 end

 always @* begin
 case (cop_4)
 MTR, RTR, IMTR, SUB, INC, ADD: RF_data = res_lo;
 default: RF_data = 0;
 endcase
 end

 always @* begin
 case (cop_4)
 MTR, RTR, IMTR, SUB, INC, ADD: RF_enable = 1;
 default: RF_enable = 0;
 endcase
 end

 always @(posedge clk) begin
 if (mem_enable) begin
 DATA_MEM[mem_addr] <= mem_data;
 end
 end

 always @(posedge clk) begin
 if (RF_enable) begin
 RF[RF_addr] <= RF_data;
 end
 end

 always @(posedge clk) begin
 if (reset) begin
 pc <= 0;
 end else begin
 pc <= pc_next;
 end
 end

 always @* begin
 case (cop_4)
 JMP: pc_next = addr_to_jmp_4;
 JMPL: begin
 if (!res) pc_next = addr_to_jmp_4;
 else pc_next = pc + 1;
 end
 default: pc_next = pc + 1;
 endcase
 end

 wire jmp_flag = !res && cop_4 == JMPL || cop_4 == JMP;
 
 
 
 
 
 
 
 
// ==== ADD DEBUG ==== //
always @(posedge clk) begin
    if (!reset) begin
        // Стадия Decode 1
        if (cop_1 == ADD) begin
            $display("\n[ADD ID1] Command: %h", cmd_reg_0);
            $display("  Reading RF[%0d] for opA_1", addr_r_1_1);
            $display("  RF[%0d] = %0d", addr_r_1_1, RF[addr_r_1_1]);
        end
        
        // Стадия Decode 2  
        if (cop_2 == ADD) begin
            $display("[ADD ID2] Reading RF[%0d] for opB", addr_r_2_2);
            $display("  RF[%0d] = %0d", addr_r_2_2, RF[addr_r_2_2]);
            $display("  opA_1 = %0d, will compute: %0d + %0d", 
                     opA_1, opA_1, RF[addr_r_2_2]);
        end
        
        // Стадия Execute
        if (cop_3 == ADD) begin
            $display("[ADD EX] Computing: %0d + %0d = %0d",
                     opA_2, opB, opA_2 + opB);
        end
        
        // Стадия Writeback
        if (cop_4 == ADD && RF_enable) begin
            $display("[ADD WB] Writing RF[%0d] = %0d", RF_addr, RF_data);
            $display("  Expected: RF[%0d] = RF[%0d] + RF[%0d] = %0d + %0d = %0d",
                     addr_r_3_4, addr_r_1_4, addr_r_2_4,
                     RF[addr_r_1_4], RF[addr_r_2_4], 
                     RF[addr_r_1_4] + RF[addr_r_2_4]);
        end
    end
end
 
 

endmodule