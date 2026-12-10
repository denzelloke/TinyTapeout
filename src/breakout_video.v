// SPDX-License-Identifier: Apache-2.0
`default_nettype none
`ifndef ARCADE_CONSTANTS_VH
`include "arcade_constants.vh"
`endif

module breakout_video (
    input wire clk, rst_n,
    output reg [9:0] h, v,
    output wire active, hs, vs, frame
);
    always @(posedge clk) begin
        if (!rst_n) begin h <= 0; v <= 0; end
        else if (h == `ARC_VGA_H_LAST) begin
            h <= 0;
            v <= (v == `ARC_VGA_V_LAST) ? 10'd0 : v + 1'b1;
        end else h <= h + 1'b1;
    end
    assign active = h < `ARC_VGA_H_ACTIVE && v < `ARC_VGA_V_ACTIVE;
    assign hs = !(h >= `ARC_VGA_H_SYNC_START && h < `ARC_VGA_H_SYNC_END);
    assign vs = !(v >= `ARC_VGA_V_SYNC_START && v < `ARC_VGA_V_SYNC_END);
    // Update game state at the start of vertical blanking to avoid tearing.
    assign frame = h == 0 && v == `ARC_VGA_V_ACTIVE;
endmodule
`default_nettype wire
