`timescale 1ns / 1ps

module CPU;

    reg clk;
    reg reset;
    wire [4:0] pc;
    
    CPU_Pipe uut (
        .clk(clk),
        .reset(reset),
        .pc(pc)
    );
    
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
    initial begin
        $display("=== НАЧАЛО ТЕСТА ===");
        $display("Программа: вычисление 3 - 1 + 4 - 2");
        
        reset = 1;
        #100;
        reset = 0;
        
      
    end
    
endmodule