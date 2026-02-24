// async_fifo.v - Asynchronous FIFO for Clock Domain Crossing
// Write domain: clk_core (250 Mhz)
// Read domain:  clk_phy  (125 Mhz)
// Author: Hussin Abdullah
// Date: 2026-02-22

module async_fifo #(
    parameter DATA_WIDTH = 96, // TLP header width
    parameter ADDR_WIDTH = 4
) (
    // Write port (clk_core domain)
    input wire                  wr_clk,
    input wire                  wr_rst_n,
    input wire                  wr_en,
    input wire [DATA_WIDTH-1:0] wr_data,
    output wire                 full,
    // Read port (clk_phy domain)
    input wire                  rd_clk,
    input wire                  rd_rst_n,
    input wire                  rd_en,
    output reg [DATA_WIDTH-1:0] rd_data,
    output wire                 empty
);
localparam DEPTH = 1 << ADDR_WIDTH;
reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];

// Binary and Gray-code pointers
reg [ADDR_WIDTH:0] wr_ptr_bin, rd_ptr_bin;
wire [ADDR_WIDTH:0] wr_ptr_gray, rd_ptr_gray;

// 2-FF synchronises - one per domain
reg [ADDR_WIDTH:0] wr_gray_sync1, wr_gray_sync2; // in rd_clk domain
reg [ADDR_WIDTH:0] rd_gray_sync1, rd_gray_sync2; // in wr_clk domain

// Binary-to-Gray conversion
assign wr_ptr_gray = wr_ptr_bin ^ (wr_ptr_bin >> 1);
assign rd_ptr_gray = rd_ptr_bin ^ (rd_ptr_bin >> 1);

// 2-FF sync: rd_ptr_gray --> wr_clk domain
always @(posedge wr_clk or negedge wr_rst_n) begin
    if (!wr_rst_n) {rd_gray_sync2, rd_gray_sync1} <= 0;
    else           {rd_gray_sync2, rd_gray_sync1} <= {rd_gray_sync1, rd_ptr_gray};
end

// 2-FF sync: wr_ptr_gray --> rd_clk domain
always @(posedge rd_clk or negedge rd_rst_n) begin
    if (!rd_rst_n) {wr_gray_sync2, wr_gray_sync1} <= 0;
    else           {wr_gray_sync2, wr_gray_sync1} <= {wr_gray_sync1, wr_ptr_gray};
end 

// Full / Empty flags
assign full = (wr_ptr_gray == {~rd_gray_sync2[ADDR_WIDTH:ADDR_WIDTH-1], rd_gray_sync2[ADDR_WIDTH-2:0]});
assign empty = (rd_ptr_gray == wr_gray_sync2);

// Write logic
always @(posedge wr_clk or negedge wr_rst_n) begin
    if (!wr_rst_n) begin
        wr_ptr_bin <= 0;
    end else if (wr_en && !full) begin
        mem[wr_ptr_bin[ADDR_WIDTH-1:0]] <= wr_data;
        wr_ptr_bin <= wr_ptr_bin + 1;
    end
end

// Read logic
always @(posedge rd_clk or negedge rd_rst_n) begin
    if (!rd_rst_n) begin
        rd_ptr_bin <= 0;
    end else if (rd_en && !empty) begin
        rd_data    <= mem[rd_ptr_bin[ADDR_WIDTH-1:0]];
        rd_ptr_bin <= rd_ptr_bin + 1;
    end
end

always @(posedge rd_clk or negedge rd_rst_n)
    if (!rd_rst_n) rd_ptr_bin <= 0;

endmodule
