`timescale 1ns / 1ps

interface internal_if (
    input logic clk
);
    // Internal Interface Signals
    logic        transfer;
    logic        ready;
    logic        write;
    logic [31:0] addr;
    logic [31:0] wdata;
    logic [31:0] rdata;
endinterface  //internal_if

class transaction;
    rand logic        write;
    rand logic [31:0] addr;
    rand logic [31:0] wdata;
    logic      [31:0] rdata;

    constraint c_addr {
        addr inside {[32'h1000_0000 : 32'h1000_0040]};
        {addr % 4 == 0};
    }
    constraint c_write {
        write dist {
            0 := 10,
            1 := 90
        };
    }
endclass  //transaction

class tester;
    transaction tr;
    virtual internal_if int_if;

    function new(virtual internal_if int_if);
        this.int_if = int_if;
    endfunction  //new()

    task write(input logic [31:0] addr, input logic [31:0] data);
        int_if.write    <= 1'b1;
        int_if.addr     <= addr;
        int_if.wdata    <= data;
        int_if.transfer <= 1'b1;
        @(posedge int_if.clk);
        int_if.transfer <= 1'b0;
        wait (int_if.ready);
        @(posedge int_if.clk);
        @(posedge int_if.clk);
        @(posedge int_if.clk);
    endtask  //

    task read(input logic [31:0] addr);
        int_if.write    <= 1'b0;
        int_if.addr     <= addr;
        int_if.transfer <= 1'b1;
        @(posedge int_if.clk);
        int_if.transfer <= 1'b0;
        wait (int_if.ready);
        @(posedge int_if.clk);
        @(posedge int_if.clk);
        @(posedge int_if.clk);
    endtask  //


    task run(int loop);
        repeat (loop) begin
            tr = new();
            tr.randomize();
            int_if.addr     <= tr.addr;
            int_if.write    <= tr.write;
            int_if.wdata    <= tr.wdata;
            int_if.transfer <= 1'b1;
            @(posedge int_if.clk);
            int_if.transfer <= 1'b0;
            wait (int_if.ready);
            @(posedge int_if.clk);
            @(posedge int_if.clk);
            @(posedge int_if.clk);
        end
    endtask  //
endclass  //tester



module tb_apb_bus ();

    // global signals
    logic        PCLK;
    logic        PRESET;
    // APB Interface Signals
    logic [31:0] PADDR;
    logic        PWRITE;
    logic        PENABLE;
    logic [31:0] PWDATA;

    logic        PSEL_RAM;
    logic        PSEL_P1;
    logic        PSEL_P2;
    logic        PSEL_P3;
    logic [31:0] PRDATA_RAM;
    logic [31:0] PRDATA_P1;
    logic [31:0] PRDATA_P2;
    logic [31:0] PRDATA_P3;
    logic        PREADY_RAM;
    logic        PREADY_P1;
    logic        PREADY_P2;
    logic        PREADY_P3;

    internal_if int_if (PCLK);
    tester apb_tester;

    APB_Master dut_master (
        .*,
        .PSEL0   (PSEL_RAM),
        .PSEL1   (PSEL_P1),
        .PSEL2   (PSEL_P2),
        .PSEL3   (PSEL_P3),
        .PRDATA0 (PRDATA_RAM),
        .PRDATA1 (PRDATA_P1),
        .PRDATA2 (PRDATA_P2),
        .PRDATA3 (PRDATA_P3),
        .PREADY0 (PREADY_RAM),
        .PREADY1 (PREADY_P1),
        .PREADY2 (PREADY_P2),
        .PREADY3 (PREADY_P3),
        // Internal Interface Signals
        .transfer(int_if.transfer),
        .ready   (int_if.ready),
        .write   (int_if.write),
        .addr    (int_if.addr),
        .wdata   (int_if.wdata),
        .rdata   (int_if.rdata)
    );

    RAM dut_apb_ram (
        .*,
        .PSEL  (PSEL_RAM),
        .PRDATA(PRDATA_RAM),
        .PREADY(PREADY_RAM)
    );

    APB_Slave dut_apb_p1 (
        .*,
        .PSEL  (PSEL_P1),
        .PRDATA(PRDATA_P1),
        .PREADY(PREADY_P1)
    );

    APB_Slave dut_apb_p2 (
        .*,
        .PSEL  (PSEL_P2),
        .PRDATA(PRDATA_P2),
        .PREADY(PREADY_P2)
    );

    APB_Slave dut_apb_p3 (
        .*,
        .PSEL  (PSEL_P3),
        .PRDATA(PRDATA_P3),
        .PREADY(PREADY_P3)
    );

    always #5 PCLK = ~PCLK;

    initial begin
        PCLK   = 0;
        PRESET = 1;
        #10;
        PRESET = 0;
        apb_tester = new(int_if);
        @(posedge PCLK);

        apb_tester.write(32'h1000_0000, 32'h0000_0001);
        @(posedge PCLK);
        apb_tester.write(32'h1000_1000, 32'h0000_0002);
        @(posedge PCLK);
        apb_tester.write(32'h1000_2000, 32'h0000_0003);
        @(posedge PCLK);
        apb_tester.write(32'h1000_3000, 32'h0000_0004);
        @(posedge PCLK);

        apb_tester.read(32'h1000_0000);
        @(posedge PCLK);
        apb_tester.read(32'h1000_1000);
        @(posedge PCLK);
        apb_tester.read(32'h1000_2000);
        @(posedge PCLK);
        apb_tester.read(32'h1000_3000);
        @(posedge PCLK);
        #20;
        $finish;
    end
endmodule
