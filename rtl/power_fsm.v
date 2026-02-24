// power_fsm.v - PCIe Link Power State Controller
// States: L0 (active), L0s (fast standby), L1 (deep standby)
// Clock domain: clk_core (250 MHz)
// Author: Hussin Abdullah
// Date: 2026-02-23

module power_fsm (
    input wire          clk_core,
    input wire          rst_n,
    input wire          link_active,    // 1 = traffic present
    input wire [7:0]    idle_count,     // cycles since last TLP
    output reg          clk_gate_en,    // 0 = gate datapath clock
    output reg [1:0]    power_state     // 0=L0 1=L0s, 2=L1
);

    localparam L0 = 2'd0;
    localparam L0s = 2'd1;
    localparam L1 = 2'd2;

    localparam L0s_THRESH = 8'd16; // 16 idle cycles -> enter L0s
    localparam L1_THRESH = 8'd64;  // 64 idle cycles -> enter L1

    reg [1:0] state;

    always @(posedge clk_core or negedge rst_n) begin
        if (!rst_n) begin
            state <= L0; clk_gate_en <= 1'b1; power_state <= L0;
        end else begin
            case (state)
                L0: begin
                    clk_gate_en <= 1'b1;
                    if (!link_active && idle_count >= L0s_THRESH)
                        state <= L0s; 
                end
                L0s: begin
                    clk_gate_en <= 1'b0; // Gate datapath clock
                    if (link_active) state <= L0;
                    else if (idle_count >= L1_THRESH) state <= L1;
                end
                L1: begin
                    clk_gate_en <= 1'b0;  // Gate datapath clock
                    if(link_active) state <= L0;
                end
                default : state <= L0;
            endcase
            power_state <= state;
        end
    end 
endmodule
