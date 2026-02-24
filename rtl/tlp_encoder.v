// tlp_encoder.v -PCIe TLP Header Encoder
// Encodes Memory Read, Memory Write, and Completion TLP headers.
// Clock domain: clk_core (250 Mhz)
/// Auther: Hussin Abdullah
// Date: 2026-02-21

module tlp_encoder #(
    parameter DATA_WIDTH = 64 // 64 or 128 bits
) (
    input wire clk_core,
    input wire rst_n,
    // TLP fields in
    input wire [1:0] tlp_fmt,   // 00 = MRd 3DW, 10 = MRw 3DW, others..
    input wire [4:0] tlp_type,  
    input wire [2:0] traffic_class,
    input wire [9:0] length_dw, 
    input wire [15:0] requester_id,
    input wire [7:0] tag,
    input wire [7:0] byte_enables,
    input wire [31:0] address,
    input wire        valid_in,

    // Header out
    output reg [95:0] tlp_header, // 3DW = 96 bits
    output reg        valid_out
);
    always @(posedge clk_core or negedge rst_n) begin
        if (!rst_n) begin
            tlp_header <= 96'h0;
            valid_out <= 1'b0;
        end else if (valid_in) begin
            tlp_header[95:80] <= {tlp_fmt, tlp_type, 1'b0, traffic_class, 4'b0, length_dw[9:0]};
            tlp_header[79:64] <= requester_id;          // DW1 upper
            tlp_header[63:56] <= tag;                   // DW1 mid
            tlp_header[55:48] <= byte_enables;          // DW1 lower
            tlp_header[47:16] <= address;               // DW2 address
            tlp_header[15:0]  <= 16'h0;                 
            valid_out <= 1'b1;
        end else begin
            valid_out <= 1'b0;
        end
    end
endmodule 