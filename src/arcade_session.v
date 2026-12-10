// SPDX-License-Identifier: Apache-2.0
`default_nettype none
`ifndef ARCADE_CONSTANTS_VH
`include "arcade_constants.vh"
`endif

// Shared life counter and serve/play/game-over/win state machine.
module arcade_session (
    input wire clk, rst_n, ena, frame, launch, lost, won,
    output reg [1:0] lives, state,
    output wire restart
);
    assign restart = state[1] && launch;
    always @(posedge clk) begin
        if (!rst_n) begin lives <= `ARC_START_LIVES; state <= `ARC_STATE_SERVE; end
        else if (ena && frame) begin
            case (state)
                `ARC_STATE_SERVE: if (launch) state <= `ARC_STATE_PLAY;
                `ARC_STATE_PLAY: begin
                    if (won) state <= `ARC_STATE_WON;
                    else if (lost) begin
                        lives <= lives - 1'b1;
                        state <= lives == `ARC_LAST_LIFE ? `ARC_STATE_OVER : `ARC_STATE_SERVE;
                    end
                end
                default: if (launch) begin lives <= `ARC_START_LIVES; state <= `ARC_STATE_SERVE; end
            endcase
        end
    end
endmodule
`default_nettype wire
