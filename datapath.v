`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 08/14/2024 05:07:58 PM
// Design Name: 
// Module Name: datapath
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////
module datapath(
    input clk
    );
//// 32-bit signals
      wire [31:0] pc, nextPc, inst;
      wire [31:0] regout1, regout2, imm_out, mux32_out, aluout, memout;
      wire [31:0] mux32b_out, inst_d, imm32_x, regOut1_x, regOut2_x, aluOut_m, regOut2_m, aluOut_b, memOut_b, BackData, aluin1_f, aluin2_f;
      wire stall;
// 5-bit signals (used for register addresses)
      wire [4:0] rt_x, rd_x, rs_x, writeAddr_m, writeAddr_b;

// 5-bit output from the register destination mux
      wire [4:0] mux5b_out;

// 4-bit ALU control signals
      wire [3:0] alucontrol, aluControl_x;
      wire [1:0] forwarda,forwardb;
      
// Single-bit control signals
      wire alusrc, memwrite, memRead, memtoreg, regdst, regwrite;
      wire regWrite_x, memToReg_x, memWrite_x, aluSrc_x, regDst_x, memRead_x;
      wire regWrite_m, memToReg_m, memWrite_m, memRead_m;
      wire regWrite_b, memToReg_b;

// 16-bit immediate value
      wire [15:0] imm_in;

    program_counter pcmodule(.clk(clk), .stall(stall), .nextPc(nextPc), .pc(pc));
    pc_adder pa(.pc(pc), .offset(32'd4), .nextPc(nextPc));
    
    // Instruction Memory
    inst_mem im(.pc(pc), .inst(inst));
    
    //register
    register_file rf(
    .readAddr1(inst_d[25:21]),
    .readAddr2(inst_d[20:16]), 
    .writeAddr(writeAddr_b), 
    .writeData(BackData), 
    .regWrite(regWrite_b), 
    .clk(clk), 
    .regOut1(regout1), 
    .regOut2(regout2));
    
    //control_unit
    control_unit cu(
    .op(inst_d[31:26]),
    .func(inst[5:0]),
    .stall(stall), // added stall signal
    .regWrite(regwrite),
    .memToReg(memtoreg),
    .memWrite(memwrite),
    .aluSrc(alusrc),
    .regDst(regdst),
    .memRead(memRead),
    .aluControl(alucontrol)
    );
    
    //
    imm_extend ie(.imm(inst_d[15:0]), .imm32(imm_out));
    
    mux_2x1_32b mx32(.in0(aluin2_f), .in1(imm32_x), .sel(aluSrc_x), .out(mux32_out));
    
    alu alum(.aluIn1(aluin1_f), .aluIn2(mux32_out), .aluControl(aluControl_x), .aluOut(aluout));
    
    data_mem dm(.clk(clk), .memWrite(memWrite_m), .memRead(memRead_m), .addr(aluOut_m), .memIn(regOut2_m), 
    .memOut(memout));
    
    mux_2x1_32b mx32b(.in0(aluOut_b), .in1(memOut_b), .sel(memToReg_b), .out(BackData));
    
    mux_2x1_5b mx5b(.in0(rt_x), .in1(rd_x), .sel(regDst_x), .out(mux5b_out));
    
    // IF/ID pipeline register
    if_id_pep_reg ifpr(
        .clk(clk),
        .stall(stall), //added stall signal
        .inst(inst), 
        .inst_d(inst_d));
      
    // ID/EX register
    id_ex_pep_reg idex(
        .clk(clk),
        .regWrite_input(regwrite),
        .memToReg_input(memtoreg),
        .memWrite_input(memwrite),
        .aluSrc_input(alusrc),
        .regDst_input(regdst),
        .memRead_input(memRead),
        .regOut1_input(regout1), 
        .regOut2_input(regout2), 
        .imm32_input(imm_out), 
        .rt_input(inst_d[20:16]), 
        .rd_input(inst_d[15:11]), 
        .rs_input(inst_d[25:21]),
        .aluControl_input(alucontrol), 
        
        .regWrite_x(regWrite_x), 
        .memToReg_x(memToReg_x), 
        .memWrite_x(memWrite_x), 
        .regDst_x(regDst_x), 
        .memRead_x(memRead_x), 
        .regOut1_x(regOut1_x), 
        .regOut2_x(regOut2_x), 
        .imm32_x(imm32_x), 
        .rt_x(rt_x),
        .rd_x(rd_x), 
        .rs_x(rs_x),
        .aluControl_x(aluControl_x),
        .aluSrc_x(aluSrc_x));
        
    //EX/MEM register
   ex_mem_reg exmem(
        .clk(clk), 
        .regWrite_input_x(regWrite_x), 
        .memToReg_input_x(memToReg_x), 
        .memWrite_input_x(memWrite_x), 
        .memRead_input_x(memRead_x), 
        .aluOut_input(aluout), 
        .regOut2_input_x(aluIn2_forw), 
        .writeAddr_input(mux5b_out), 
        
        .regWrite_m(regWrite_m), 
        .memToReg_m(memToReg_m), 
        .memWrite_m(memWrite_m), 
        .memRead_m(memRead_m), 
        .aluOut_m(aluOut_m), 
        .regOut2_m(regOut2_m), 
        .writeAddr_m(writeAddr_m));
        
  //MEM/WB
   mem_wb_reg memwb(
        .clk(clk),
        .regWrite_input_m(regWrite_m), 
        .memToReg_input_m(memToReg_m), 
        .aluOut_input_m(aluOut_m), 
        .memOut_input(memout),
        .writeAddr_input_m(writeAddr_m),
        
        .regWrite_b(regWrite_b), 
        .memToReg_b(memToReg_b), 
        .aluOut_b(aluOut_b), 
        .memOut_b(memOut_b),
        .writeAddr_b(writeAddr_b));
   
   //Muxex
   mux_3x1_32b forward_a(.in1(regOut1_x), .in2(BackData), .in3(aluOut_m), .sel(forwarda), .out(aluin1_f));
   mux_3x1_32b forward_b(.in1(regOut2_x), .in2(BackData), .in3(aluOut_m), .sel(forwardb), .out(aluin2_f));
   //forward_unit
   forward_control forward_unit(
   .writeAddr_m(writeAddr_m), 
   .writeAddr_b(writeAddr_b), 
   .rs_x(rs_x),
   .rt_x(rt_x), 
   .regWrite_m(regWrite_m),
   .regWrite_b(regWrite_b),
   .forwardA(forwarda),
   .forwardB(forwardb));
   
   //hazard unit implementation
   hazard_unit h_u(
   .rs_d(inst_d[25:21]), 
   .rt_d(inst_d[20:16]),
   .rt_x(rt_x),
   .memRead_x(memRead_x), 
   .stall(stall));
endmodule

/* ================= Modules to implement for HW1 =====================*/
module program_counter(
    input clk,
    input stall, //added stall input
    input [31:0] nextPc,
    output reg [31:0] pc
    );
    initial begin
        pc = 32'd96; // PC initialized to start from 100.
    end
    // ==================== Students fill here BEGIN ====================
    always@(posedge clk) begin
        if(! stall)begin //if stall is 0, update, otherwise not
              pc <= nextPc;
    end
    end
    // ==================== Students fill here END ======================
endmodule

module pc_adder(
    input [31:0] pc, offset,
    output reg [31:0] nextPc
    );
    // ==================== Students fill here BEGIN ====================
    always@(*)
    begin
    nextPc = pc + offset;
    end
    // ==================== Students fill here END ======================
endmodule

/* ================= Modules to implement for HW3 =====================*/
module inst_mem(
    input [31:0] pc,
    output reg [31:0] inst
    );
    
    // This is an instruction memory that holds 64 instructions, 32b each.
    reg [31:0] memory [0:63];
    
    // Initializing instruction memory.
    initial begin   
    //original memory    
//        memory[25] = {6'b100011, 5'd0, 5'd1, 16'd0};
//        memory[26] = {6'b100011, 5'd0, 5'd2, 16'd4};
//        memory[27] = {6'b000000, 5'd1, 5'd2, 5'd3, 11'b00000100010};
//        memory[28] = {6'b100011, 5'd3, 5'd4, 16'hFFFC};
       // 7 inst
        memory[25] = {6'b100011, 5'd0, 5'd1, 16'd0};
        memory[26] = {6'b100011, 5'd0, 5'd2, 16'd4};
        memory[27] = {6'b100011, 5'd0, 5'd3, 16'd8}; 
        memory[28] = {6'b100011, 5'd0, 5'd4, 16'd16};
        memory[29] = {6'b000000, 5'd1, 5'd2, 5'd5, 11'b00000100000};
        memory[30] = {6'b100011, 5'd3, 5'd6, 16'hFFFC};
        memory[31] = {6'b000000, 5'd4, 5'd3, 5'd7, 11'b00000100010}; 
//5 inst
//        memory[25] = {6'b100011, 5'd0, 5'd1, 16'd0};
//        memory[26] = {6'b100011, 5'd0, 5'd2, 16'd4};
//        memory[27] = {6'b100011, 5'd0, 5'd4, 16'd16};
//        memory[28] = {6'b000000, 5'd1, 5'd2, 5'd3, 11'b00000100010};
//        memory[29] = {6'b100011, 5'd3, 5'd4, 16'hFFFC};  
    end
    // ==================== Students fill here BEGIN ====================
    always@(*) begin
        inst = memory[pc[31:2]];//4 byte addresses
    end
        
    // ==================== Students fill here END ======================
endmodule

module register_file(
    input [4:0] readAddr1, readAddr2, writeAddr,
    input [31:0] writeData,
    input regWrite, clk,
    output reg [31:0] regOut1, regOut2
    );
    
    // Initializing registers. Do not touch here.
    reg [31:0] register [0:31]; // 32 registers, 32b each.
    integer i;
    initial begin
        for (i=0; i<32; i=i+1) begin
            register[i] = 32'd0; // Initialize to zero
        end
    end
    // ==================== Students fill here BEGIN ====================
    always@(*)
    begin
        regOut1 = register[readAddr1[4:0]];
        regOut2 = register[readAddr2[4:0]];
    end
    always@(negedge clk)begin //function start at negative clock edge
        if (regWrite == 1'b1)begin
            register[writeAddr] <= writeData; //assign register through writeAddr to writeData
        end
        end
    // ==================== Students fill here END ======================
endmodule

module control_unit(
    input [5:0] op, func,
    input stall,
    output reg regWrite, memToReg, memWrite, aluSrc, regDst, memRead,
    output reg [3:0] aluControl
    );
    // ==================== Students fill here BEGIN ====================
    always@(*)
    begin
    if(stall)begin
        regWrite = 0;
        memToReg = 0;
        memWrite = 0;
        aluSrc = 0;
        regDst = 0;
        memRead = 0;
        aluControl = 4'b0000; 
        end
    else begin
       case(op)//check the opcode, for operations that have same opcode check the func
            6'b100011:begin  // lw
            regWrite = 1;
            memToReg = 1;
            memWrite = 0;
            aluSrc = 1;
            regDst = 0;
            memRead = 1;
            aluControl = 4'b0010; 
            end
            
            
            6'b101011: begin //sw
            regWrite = 0;
            memWrite = 1;
            aluSrc = 1;
            memRead = 0;
            aluControl = 4'b0010; 
            end
            
            
            6'b000000: 
            case(func)
                6'b100000: begin//add
                    regWrite = 1;
                    memToReg = 0;
                    memWrite = 0;
                    aluSrc = 0;
                    regDst = 1;
                    memRead = 0;
                    aluControl = 4'b0010; 
                end
                6'b100010:begin //sub
                    regWrite = 1;
                    memToReg = 0;
                    memWrite = 0;
                    aluSrc = 0;
                    regDst = 1;
                    memRead = 0;
                    aluControl = 4'b0110; 
                end
            endcase
            default:begin
                regWrite = 0;
                memToReg = 0;
                memWrite = 0;
                aluSrc = 0;
                regDst = 0;
                memRead = 0;
                aluControl = 1'bx;
            end
        endcase
    end
    end
    // ==================== Students fill here END ======================
endmodule

/* ================= Modules to implement for HW4 =====================*/
module imm_extend(
    input [15:0] imm,
    output reg [31:0] imm32
    );
    // ==================== Students fill here BEGIN ====================
    always@(*) begin
    if (imm[15] == 1'b0) begin
        imm32 = 32'h00000000 | imm;
    end
    else if (imm[15] == 1'b1) begin
        imm32 = 32'hffff0000 | imm;
    end
    end
    // ==================== Students fill here END ======================
endmodule

module mux_2x1_32b(
    input [31:0] in0, in1,
    input sel,
    output reg [31:0] out
    );
    // ==================== Students fill here BEGIN ====================
    always@(*) begin
    if (sel == 1'b0) begin
        out = in0;
    end
    else if (sel == 1'b1) begin
        out = in1;
    end
    end
        
    // ==================== Students fill here END ======================
endmodule

module alu(
    input [31:0] aluIn1, aluIn2,
    input [3:0] aluControl,
    output reg [31:0] aluOut
    );

    // ==================== Students fill here BEGIN ====================
    always@(*) begin
    if (aluControl == 4'b0010) begin
        aluOut = aluIn1 + aluIn2;
    end
    else if (aluControl == 4'b0110) begin
        aluOut = aluIn1 - aluIn2;
    end
    else begin
        aluOut = 32'dx;
    end
    end

    // ==================== Students fill here END ======================
endmodule

module data_mem(
    input clk, memWrite, memRead,
    input [31:0] addr, memIn,
    output reg [31:0] memOut
    );
    
    reg [31:0] memory [0:63]; // 64x32 memory
    
    // Initialize data memory. Do not touch this part.
    initial begin
        memory[0] = 32'd16817;
        memory[1] = 32'd16801;
        memory[2] = 32'd16;
        memory[3] = 32'hDEAD_BEEF;
        memory[4] = 32'h4242_4242;
    end
    
    // ==================== Students fill here BEGIN ====================
    always@(*) begin
        if (memRead == 1'b1) begin
            memOut = memory[addr[7:2]];
        end  
        else if (memRead == 1'b0) begin
            memOut = 32'dx;
        end
        end         
   always@(negedge clk) begin
        if (memWrite == 1'b1) begin
            memory[addr[7:2]] <= memIn;
        end 
        end  
        
    // ==================== Students fill here END ======================
endmodule

/* ================= Modules to implement for HW5 =====================*/
module mux_2x1_5b(
    input [4:0] in0, in1,
    input sel,
    output reg [4:0] out
    );
    // ==================== Students fill here BEGIN ====================
    always@(*) begin //same implementation as mux32b but different connection
    if (sel == 1'b0) begin
        out = in0; //sel = 0, out = in0
    end
    else if (sel == 1'b1) begin
        out = in1; //sel = 1, out = in1
    end
    end
    // ==================== Students fill here END ======================
endmodule
// IF/ID register module//
module if_id_pep_reg(
    input clk,
    input stall, // insert stall
    input [31:0] inst,
    output reg [31:0] inst_d
    );
    always@(posedge clk) begin
        if(! stall) begin //if stall is 0, update inst_d
        inst_d <= inst;
    end
    end   
endmodule

// ID_EX register 
module id_ex_pep_reg(
    input clk,regWrite_input, memToReg_input, memWrite_input, aluSrc_input, regDst_input, memRead_input,
    input [31:0] regOut1_input,regOut2_input,imm32_input,
    input [4:0] rt_input,rs_input,rd_input,
    input [3:0]aluControl_input,
    
    output reg regWrite_x, memToReg_x, memWrite_x, aluSrc_x, regDst_x, memRead_x,
    output reg [31:0] regOut1_x, regOut2_x,imm32_x,
    output reg [4:0] rt_x,rs_x, rd_x,
    output reg [3:0] aluControl_x
    );
    always@(posedge clk)
    begin
        regWrite_x <= regWrite_input;
        memToReg_x <= memToReg_input;
        aluSrc_x <= aluSrc_input;
        regDst_x <= regDst_input;
        memRead_x <= memRead_input;
        
        regOut1_x <= regOut1_input;
        regOut2_x <= regOut2_input;
        imm32_x <= imm32_input;
        rt_x <= rt_input;
        rd_x <= rd_input;
        rs_x <= rs_input;
        aluControl_x <=aluControl_input;
    end
endmodule

//EX/MEM
module ex_mem_reg(
    input clk, regWrite_input_x, memToReg_input_x, memWrite_input_x,memRead_input_x,
    input [31:0] aluOut_input, regOut2_input_x,
    input [4:0] writeAddr_input,
    output reg regWrite_m, memToReg_m, memWrite_m, memRead_m,
    output reg [31:0] aluOut_m, regOut2_m, 
    output reg [4:0] writeAddr_m
    );
    always @(posedge clk)
    begin
        regWrite_m <= regWrite_input_x;
        memToReg_m <= memToReg_input_x;
        memWrite_m <= memWrite_input_x;
        memRead_m <= memRead_input_x;
        aluOut_m <= aluOut_input;
        regOut2_m <= regOut2_input_x;
        writeAddr_m <= writeAddr_input;
    end
endmodule
    
 //MEM/WB 
 module mem_wb_reg(
    input clk, regWrite_input_m, memToReg_input_m,
    input [31:0] aluOut_input_m, memOut_input,
    input [4:0] writeAddr_input_m,
    output reg regWrite_b, memToReg_b,
    output reg [31:0] aluOut_b, memOut_b, 
    output reg [4:0] writeAddr_b
    );
    always @ (posedge clk)
    begin
        regWrite_b <= regWrite_input_m;
        memToReg_b <= memToReg_input_m;
        aluOut_b <= aluOut_input_m;
        memOut_b <= memOut_input;
        writeAddr_b <= writeAddr_input_m;
    end
endmodule

//added mux
module mux_3x1_32b(
    input [31:0] in1,in2,in3,
    input [1:0] sel,
    output reg [31:0] out 
    );
    always@(*)
    begin
    case(sel)
        2'b00:begin
            out = in1;
            end
        2'b01:begin
            out = in2;
            end
        2'b10:begin
            out = in3;
            end
   endcase
   end
 endmodule
 
 //forward_control
 module forward_control(
    input regWrite_m, regWrite_b,
    input [4:0] writeAddr_m, writeAddr_b, rs_x, rt_x,
    output reg [1:0] forwardA, forwardB 
    );
    /*both signals set to not forwarding*/
    initial begin       
        forwardA = 2'b00;
        forwardB = 2'b00;  
        end
        /*set to default value everytime*/
    always@(*)
    begin
    forwardA = 2'b00; 
    forwardB = 2'b00;
    /*first type of hazard processing*/
    if(regWrite_m && (writeAddr_m != 0))
        begin
            if (writeAddr_m == rs_x)
                begin
                forwardA = 2'b10;
                end
            if (writeAddr_m == rt_x)
                begin
                forwardB = 2'b10;
                end
        end
    /*second type of hazard processing*/
    if(regWrite_b && (writeAddr_b!= 0) && !(regWrite_m&&(writeAddr_m != 0)&&(writeAddr_m==rs_x))&&(writeAddr_b==rs_x))
        begin
        forwardA = 2'b01;
        end
    if(regWrite_b && (writeAddr_b != 0) && !(regWrite_m&&(writeAddr_m != 0)&&(writeAddr_m == rt_x))&&(writeAddr_b == rt_x))
        begin
        forwardB = 2'b01;
        end
    end
    endmodule
/*hazard unit implementation*/
module hazard_unit(
    input [4:0] rt_x, rt_d, rs_d,
    input memRead_x, 
    output reg stall
    );
    initial begin
    stall = 1'b0;
    end
    always@(*)
    begin
        if(memRead_x &&((rt_x == rs_d) || (rt_x == rt_d)))
        begin
        stall = 1'b1;
        end
        else begin
        stall = 1'b0; //if not stall set to 0
        end
    end
endmodule