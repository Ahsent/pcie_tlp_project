// tb_pcie_tlp_top.sv -  Self-checking PCIe TLP testbench.
// Author: Hussin Abdulllah
// Date: February 2026
`timescale 1ns/1ps
module tb_pcie_tlp_top;

    // Clock generation
    logic clk_core, clk_phy, rst_n;
    initial clk_core = 0;
    always #2 clk_core = ~clk_core;
    initial clk_phy = 0;
    always #4 clk_phy = ~clk_phy;

    initial begin
        rst_n = 0; #20; rst_n = 1;
    end

    // DUT signals
    logic [1:0]  tlp_fmt;
    logic [4:0]  tlp_type;
    logic [9:0]  length_dw;
    logic [15:0] req_id;
    logic [7:0]  tag, be;
    logic [31:0] address;
    logic        enc_valid_in, enc_valid_out;
    logic [95:0] enc_header;
    logic [1:0]  dec_fmt;
    logic [4:0]  dec_type;
    logic [9:0]  dec_len;
    logic [31:0] dec_addr;
    logic        dec_valid_out, dec_err;

    // DUT instantiation
    tlp_encoder #(.DATA_WIDTH(64)) u_enc (
        .clk_core(clk_core), .rst_n(rst_n),
        .tlp_fmt(tlp_fmt), .tlp_type(tlp_type),
        .traffic_class(3'b0), .length_dw(length_dw),
        .requester_id(req_id), .tag(tag),
        .byte_enables(be), .address(address),
        .valid_in(enc_valid_in),
        .tlp_header(enc_header), .valid_out(enc_valid_out)
    );

    tlp_decoder u_dec (
        .clk_core(clk_core), .rst_n(rst_n),
        .tlp_header(enc_header), .valid_in(enc_valid_out),
        .tlp_fmt(dec_fmt), .tlp_type(dec_type),
        .length_dw(dec_len), .address(dec_addr),
        .valid_out(dec_valid_out), .decode_err(dec_err),
        .requester_id(), .tag(), .byte_enables()
    );

    // SVA Assertions
    property p_fmt_match;
        @(posedge clk_core) disable iff (!rst_n)
        dec_valid_out |-> (dec_fmt === tlp_fmt);
    endproperty
    assert property (p_fmt_match) else $fatal(1, "ASSERTION FAIL: FMT mismatch");

    property p_addr_match;
        @(posedge clk_core) disable iff (!rst_n)
        dec_valid_out |-> (dec_addr === address);
    endproperty
    assert property (p_addr_match) else $fatal(1, "ASSERTION FAIL: Address mismatch");

    property p_no_err;
        @(posedge clk_core) disable iff (!rst_n)
        dec_valid_out |-> !dec_err;
    endproperty
    assert property (p_no_err) else $fatal(1, "ASSERTION FAIL: Unexpected decode error");

    // Send TLP task
    task send_tlp(input [1:0] fmt, input [4:0] typ,
                  input [9:0] len, input [31:0] addr);
        @(posedge clk_core);
        tlp_fmt = fmt; tlp_type = typ; length_dw = len;
        address = addr; req_id = 16'hABCD; tag = 8'hAB;
        be = 8'hFF; enc_valid_in = 1;
        @(posedge clk_core);
        enc_valid_in = 0;
        repeat(3) @(posedge clk_core);
    endtask

    // Test stimulus
    initial begin
        enc_valid_in = 0; tlp_fmt = 0; tlp_type = 0;
        length_dw = 0; req_id = 0; tag = 0; be = 0; address = 0;
        @(posedge rst_n);
        repeat(2) @(posedge clk_core);

        $display("TEST 1: Memory Read TLPs");
        send_tlp(2'b00, 5'b00000, 10'd1,   32'hA0000000);
        send_tlp(2'b00, 5'b00000, 10'd16,  32'hB0000000);
        send_tlp(2'b00, 5'b00000, 10'd128, 32'hC0000000);

        $display("TEST 2: Memory Write TLPs");
        send_tlp(2'b10, 5'b00000, 10'd1,   32'hD0000000);
        send_tlp(2'b10, 5'b00000, 10'd16,  32'hE0000000);
        send_tlp(2'b10, 5'b00000, 10'd128, 32'hF0000000);

        $display("TEST 3: Completion TLPs");
        send_tlp(2'b01, 5'b01010, 10'd1,   32'h10000000);
        send_tlp(2'b01, 5'b01010, 10'd16,  32'h20000000);
        send_tlp(2'b01, 5'b01010, 10'd128, 32'h30000000);

        $display("TEST 4: Boundary cases");
        send_tlp(2'b10, 5'b00000, 10'd1,   32'h00000000);
        send_tlp(2'b10, 5'b00000, 10'd128, 32'hFFFFFFFC);
        send_tlp(2'b00, 5'b00000, 10'd1,   32'hDEADBEF0);

        $display("ALL TESTS PASSED - 0 assertion violations");
        $finish;
    end

    initial begin
        $dumpfile("sim/pcie_tlp_waves.vcd");
        $dumpvars(0, tb_pcie_tlp_top);
        #50000; $display("TIMEOUT"); $finish;
    end

endmodule 