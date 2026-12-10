// SPDX-License-Identifier: Apache-2.0
`default_nettype none
`ifndef ARCADE_CONSTANTS_VH
`include "arcade_constants.vh"
`endif

// Shared 640x480 timing at 25.2 MHz (60 Hz), with 320x240 rendering coordinates.
// Six-bit game positions count four rendering pixels; movement grid is 64x60.
module tt_um_denzel_arcade (
    input wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input wire ena, clk, rst_n
);
    wire [9:0] h, v;
    wire active, hs, vs, frame;
    breakout_video timing(clk, rst_n, h, v, active, hs, vs, frame);

    wire left, right, launch, up, down;
    breakout_controls controls(clk, rst_n, frame, ui_in, left, right, launch, up, down, pacman_mode);

    // ui_in[3] and ui_in[7] select the game. The gamepad occupies ui_in[4:6],
    // so the selector is sampled while reset is asserted and held during play.
    // 00 = Breakout, 01 = Pong, 11 = Pacman, 10 = reserved/Breakout.
    reg pong_mode, pacman_mode;
    always @(posedge clk) begin
        if (!rst_n) begin
            pong_mode <= !ui_in[`ARC_PIN_MODE_HIGH] && ui_in[`ARC_PIN_MODE_LOW];
            pacman_mode <= ui_in[`ARC_PIN_MODE_HIGH] && ui_in[`ARC_PIN_MODE_LOW];
        end
    end

    // Scale grid coordinates with wiring only; the engine arithmetic stays six bits.
    wire [5:0] grid_x, grid_y, grid_a, grid_b;
    wire [7:0] pos_x={grid_x,2'b0}, pos_y={grid_y,2'b0};
    wire [7:0] aux_x={grid_a,2'b0}, aux_y={grid_b,2'b0};
    wire [15:0] bricks;
    wire [1:0] lives, state;
    wire lost, won, done, launch_saved, ball_phase;
    wire [2:0] pac_dir;
    arcade_session session(clk, rst_n, ena, done, launch_saved,
                            lost, won, lives, state, /* restart unused */);
    arcade_engine engine(clk, rst_n, ena, frame, left, right, up, down,
        launch, pong_mode, pacman_mode, state,
        grid_x, grid_y, grid_a, grid_b, bricks, pac_dir,
        lost, won, done, launch_saved, ball_phase);
    // One physical bank: ball/Pacman (x,y), paddle/ghost-x (a), CPU/ghost-y (b).
    wire [7:0] paddle=aux_x, cpu_paddle=aux_y, ball_x=pos_x, ball_y=pos_y;
    wire [7:0] pac_x=pos_x, pac_y=pos_y, ghost_x=aux_x, ghost_y=aux_y;

    wire [15:0] selected_bricks = pong_mode ? 16'b0 : bricks[15:0];

    wire [5:0] rgb_game, rgb_pacman;
    breakout_renderer renderer(h[9:1], v[8:1], active, pong_mode,
                               paddle, cpu_paddle, ball_x, ball_y,
                               selected_bricks, lives, state, rgb_game, ball_phase);
    pacman_renderer pac_renderer(h[9:1], v[8:1], active,
                                  pac_x, pac_y, ghost_x, ghost_y,
                                  pac_dir,
                                  bricks, lives, state, rgb_pacman);
    wire [5:0] rgb = pacman_mode ? rgb_pacman : rgb_game;
    // Tiny VGA PMOD: {HS, B0, G0, R0, VS, B1, G1, R1}.
    // Register RGB and sync together to remove combinational output glitches.
    reg [7:0] video;
    always @(posedge clk) begin
        if (!rst_n) video <= `ARC_VGA_IDLE;
        else video <= {hs, rgb[0], rgb[2], rgb[4], vs, rgb[1], rgb[3], rgb[5]};
    end
    // VGA uses BIDIR so OUTPUT can drive the onboard seven-segment display.
    assign uio_out = video;
    assign uio_oe = `ARC_VGA_OUTPUT_ENABLE;
    // Active-high horizontal bars: a (top), g (middle), d (bottom).
    // 0 lives: blank; 1: bottom; 2: bottom+middle; 3: all three.
    assign uo_out = {1'b0, lives[1], 2'b0, (|lives), 2'b0, (&lives)};
    wire unused = &{1'b0, uio_in, h[0], v[9], v[0]};
endmodule
`default_nettype wire
