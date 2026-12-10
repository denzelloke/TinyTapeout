// SPDX-License-Identifier: Apache-2.0
`default_nettype none
`ifndef ARCADE_CONSTANTS_VH
`include "arcade_constants.vh"
`endif

module breakout_controls (
    input wire clk, rst_n, frame,
    input wire [7:0] ui,
    output wire left, right, launch, up, down,
    input wire pacman_mode
);
    reg [5:0] sync1, sync2;
    wire [5:0] raw = {ui[6:4], ui[2:0]};
    reg serial_prev, latch_prev;
    reg [11:0] shift;
    reg [4:0] pad;
    reg [5:0] age;
    reg dip_previous, dip_stable; // Launch only; directions use synchronized inputs.
    reg launch_previous;
    wire report = sync2[`ARC_INPUT_LATCH] && !latch_prev;
    wire serial_rise = sync2[`ARC_INPUT_CLOCK] && !serial_prev;
    wire fire = dip_stable | pad[`ARC_PAD_FIRE];
    wire unused = &{1'b0, ui[`ARC_PIN_MODE_HIGH], ui[`ARC_PIN_MODE_LOW]};

    always @(posedge clk) begin
        if (!rst_n) begin
            sync1 <= 0; sync2 <= 0;
            serial_prev <= 0; latch_prev <= 0;
            shift <= `ARC_PAD_DISCONNECTED; pad <= 0; age <= `ARC_PAD_TIMEOUT_COUNT;
            dip_previous <= 0; dip_stable <= 0; launch_previous <= 0;
        end else begin
            sync1 <= raw; sync2 <= sync1;
            serial_prev <= sync2[`ARC_INPUT_CLOCK]; latch_prev <= sync2[`ARC_INPUT_LATCH];
            if (serial_rise) shift <= {shift[10:0], sync2[`ARC_INPUT_DATA]};
            if (frame) begin
                // Two matching frame samples qualify launch; directions bypass debounce.
                dip_previous <= sync2[`ARC_INPUT_LAUNCH];
                if (dip_previous == sync2[`ARC_INPUT_LAUNCH]) dip_stable <= sync2[`ARC_INPUT_LAUNCH];
                launch_previous <= fire;
                if (age != `ARC_PAD_TIMEOUT_COUNT) age <= age + 1'b1;
                if (age == `ARC_PAD_TIMEOUT_COUNT) pad <= 0; // Disconnect/stale report: release buttons.
            end
            if (report) begin
                // Last 12 bits are controller 1: B,Y,Select,Start,U,D,L,R,A,X,L,R.
                // FFF is the PMOD's disconnected-controller marker.
                pad <= (shift == `ARC_PAD_DISCONNECTED) ? 5'b0 :
                       {shift[`ARC_SNES_UP], shift[`ARC_SNES_DOWN], shift[`ARC_SNES_START] | shift[`ARC_SNES_A], shift[`ARC_SNES_RIGHT], shift[`ARC_SNES_LEFT]};
                age <= 0;
            end
        end
    end
    // DIP 2 selects the vertical axis in Pacman; gamepad directions are unchanged.
    // Reuse the launch synchronizer and latched game mode: no extra state.
    wire vertical = pacman_mode && sync2[`ARC_INPUT_LAUNCH];
    assign left = vertical ? pad[`ARC_PAD_LEFT] : (pad[`ARC_PAD_LEFT] | sync2[`ARC_INPUT_LEFT]);
    assign right = vertical ? pad[`ARC_PAD_RIGHT] : (pad[`ARC_PAD_RIGHT] | sync2[`ARC_INPUT_RIGHT]);
    assign up = vertical ? (pad[`ARC_PAD_UP] | sync2[`ARC_INPUT_LEFT]) : pad[`ARC_PAD_UP];
    assign down = vertical ? (pad[`ARC_PAD_DOWN] | sync2[`ARC_INPUT_RIGHT]) : pad[`ARC_PAD_DOWN];
    // Sampled by the game at frame; held launch never auto-launches another life.
    assign launch = fire && !launch_previous;
endmodule
`default_nettype wire
