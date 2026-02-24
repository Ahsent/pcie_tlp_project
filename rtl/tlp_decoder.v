// tlp_decoder.v - PCIe TLP Header Decoder
// Clock domain: clk_core (250 Mhz)
/// Auther: Hussin Abdullah
// Date: 2026-02-21

module tlp_decoder (
    input wire clk_core,
    input wire rst_n,
    input wire [95:0] tlp_header, // 3DW = 96 bits
    input wire valid_in,
    output reg [1:0] tlp_fmt,
    output reg [4:0] tlp_type,
    output reg [9:0] length_dw,
    output reg [15:0] requester_id,
    output reg [7:0] tag,
    output reg [7:0] byte_enables,
    output reg [31:0] address,
    output reg valid_out,
    output reg decode_err // set if reserve fields are not zero
);
    
    always @ (posedge clk_core or negedge rst_n) begin
        if (!rst_n) begin
            {tlp_fmt, tlp_type, length_dw} <= 0;
            {requester_id, tag, byte_enables, address} <= 0;
            valid_out <= 0; decode_err <= 0;
        end else if (valid_in) begin
            decode_err <= tlp_header[88] | (|tlp_header[87:80]) | (|tlp_header[15:0]);
            tlp_fmt         <= tlp_header[95:94];
            tlp_type        <= tlp_header[93:89];
            length_dw       <= tlp_header[73:64];
            requester_id    <= tlp_header[79:64];
            tag             <= tlp_header[63:56];
            byte_enables    <= tlp_header[55:48];
            address         <= tlp_header[47:16];
            // Error check: T0 bit should always be 0
            decode_err      <=  tlp_header[88];
            valid_out       <=  1'b1;
        end else begin
            valid_out <= 1'b0; decode_err <= 1'b0;
        end
    end
endmodule
