// SPDX-License-Identifier: Apache-2.0
`default_nettype none
`ifndef ARCADE_CONSTANTS_VH
`include "arcade_constants.vh"
`endif

module breakout_renderer (
    input wire [8:0] x,
    input wire [7:0] y,
    input wire active,
    input wire pong_mode,
    input wire [7:0] paddle, cpu_paddle, ball_x, ball_y,
    input wire [15:0] bricks,
    input wire [1:0] lives, state,
    output reg [5:0] rgb,
    input wire ball_phase
);
    // Playfield: x=32..287, with power-of-two brick indexing (32x16 cells).
    wire in_field = x >= `ARC_FIELD_LEFT && x < `ARC_FIELD_END;
    wire [7:0] px = x[7:0] - `ARC_FIELD_LEFT;
    // Ball matching uses aligned cell/local bits instead of two full-width
    // subtractions, keeping the shared VGA path short with Pacman present.
    wire [4:0] ball_cell_x = ball_x[7:4] + `ARC_FIELD_X_CELL_OFFSET;
    wire [3:0] ball_cell_y = ball_y[7:4];
    wire ball = x[8:4] == ball_cell_x && y[7:4] == ball_cell_y &&
                x[3:2] == ball_x[3:2] && y[3:2] == ball_y[3:2];
    wire [3:0] brick_index = {y[4], px[7:5]};
    // Fill each collision cell. Alternate colors across columns and rows.
    wire brick = y >= `ARC_BRICKS_TOP && y < `ARC_BRICKS_END && bricks[brick_index];
    wire brick_blue = brick_index[0] ^ brick_index[3];
    wire [7:0] paddle_delta = px - paddle;
    // Three 4x4 life squares, spaced eight pixels apart at (32,12).
    wire life_icon = y[7:2] == `ARC_LIVES_Y_BIN && x[8:5] == `ARC_LIVES_X_BIN && !x[2] && x[4:3] < lives;
    always @* begin
        rgb = `ARC_RGB_BLACK;
        if (active) begin
            if (((x == `ARC_BORDER_LEFT || x == `ARC_BORDER_RIGHT) && y >= `ARC_BORDER_TOP) ||
                (y == `ARC_BORDER_TOP && x >= `ARC_BORDER_LEFT && x <= `ARC_BORDER_RIGHT)) rgb = `ARC_RGB_GRAY;
            if (in_field) begin
                if (brick) begin
                    rgb = brick_blue ? `ARC_RGB_BRICK_BLUE : `ARC_RGB_BRICK_PINK;
                end
                if (pong_mode) begin
                    if (px[7:5] == cpu_paddle[7:5] && y[7:2] == `ARC_CPU_Y_BIN)
                        rgb = `ARC_RGB_MAGENTA;
                    if (paddle_delta[7:5] == 0 && y[7:2] == `ARC_PLAYER_Y_BIN)
                        rgb = `ARC_RGB_CYAN;
                    if (ball && (ball_phase ? state < `ARC_STATE_OVER : state == `ARC_STATE_SERVE)) rgb = `ARC_RGB_WHITE;
                end else begin
                    if (paddle_delta[7:5] == 0 && y[7:2] == `ARC_PLAYER_Y_BIN) rgb = `ARC_RGB_CYAN;
                    if (ball && (ball_phase ? state < `ARC_STATE_OVER : state == `ARC_STATE_SERVE)) rgb = `ARC_RGB_WHITE;
                end
                // Central status bar: red = game over; green = all bricks cleared.
                if (state[1] && x[8:6] == `ARC_BANNER_X_BIN && y[7:3] == `ARC_BANNER_Y_BIN)
                    rgb = state[0] ? `ARC_RGB_GREEN : `ARC_RGB_RED;
            end
            if (life_icon) rgb = `ARC_RGB_WHITE;
        end
    end
endmodule
`default_nettype wire
