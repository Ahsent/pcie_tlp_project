// credit_fsm.v -PCIe Credit Flow Control State Machine
// States: INIT, IDLE, CHECK_CREDIT, SEND, UPDATE_CREDIT, STALL
// Clock domain: clk_core (250 Mhz)
/// Auther: Hussin Abdullah
// Date: 2026-02-21

module credit_fsm (
    input wire clk_core,
    input wire rst_n,
    input wire [7:0]    p_credits,      // Posted credits available
    input wire [7:0]    np_credits,     // Non-posted credits available
    input wire [7:0]    cpl_credits,    // Completion credits available
    input wire          send_req,       // Request to send a TLP
    input wire [1:0]    tlp_class,      // 0=posted, 1=non-posted, 2=completion
    input wire [7:0]    cred_update,    // Credits returned from receiver
    input wire          update_valid,
    output reg          send_grant,     // 1 =  OK to send
    output reg          stall,          // 1 =  cannot send
    output reg [2:0]    state_out
);
    localparam INIT             = 3'd0;
    localparam IDLE             = 3'd1;
    localparam CHECK_CREDIT     = 3'd2;
    localparam SEND             = 3'd3;
    localparam UPDATE_CREDIT    = 3'd4;
    localparam STALL_STATE      = 3'd5;

    reg [2:0] state, next_state;
    reg [7:0] p_cnt, np_cnt, cpl_cnt;

    // State register
    always @(posedge clk_core or negedge rst_n) begin
        if (!rst_n) state <= INIT;
        else        state <= next_state;
    end

    // credit Counters
    always @(posedge clk_core or negedge rst_n) begin
        if (!rst_n) begin
            p_cnt <= 8'd0; np_cnt <= 8'd0; cpl_cnt <= 8'd0;
        end else begin
            if (state == INIT) begin
                p_cnt <= p_credits; np_cnt <=  np_credits; cpl_cnt <=  cpl_credits;
            end
            if (update_valid) begin
                 p_cnt   <= p_cnt   + cred_update; 
                np_cnt  <= np_cnt  + cred_update; 
                cpl_cnt <= cpl_cnt + cred_update; 
            end
            if (state == SEND) begin
                case (tlp_class)
                    2'd0: p_cnt     <= p_cnt    - 8'd1; 
                    2'd1: np_cnt    <= np_cnt   - 8'd1;
                    2'd2: cpl_cnt   <= cpl_cnt  - 8'd1;
                    default: p_cnt  <= p_cnt;
                endcase
            end
        end
    end

    // Next-state logic
    always @(*) begin
        next_state = state;
        case (state)
            INIT: next_state = IDLE;
            IDLE: next_state = send_req ? CHECK_CREDIT : IDLE;
            CHECK_CREDIT: begin
                case(tlp_class)
                2'd0: next_state = (p_cnt   > 0) ?  SEND : STALL_STATE;
                2'd1: next_state = (np_cnt  > 0) ?  SEND : STALL_STATE;
                2'd2: next_state = (cpl_cnt > 0) ?  SEND : STALL_STATE;
                default: next_state = STALL_STATE;
                endcase
            end
            SEND: next_state = update_valid ? UPDATE_CREDIT : IDLE;
            UPDATE_CREDIT: next_state = IDLE;
            STALL_STATE: next_state = IDLE;
            default: next_state = IDLE;
        endcase
    end

    // Output logic
    always @(*) begin
        send_grant = (state == SEND);
        stall = (state == STALL_STATE);
        state_out = state;
    end
endmodule
