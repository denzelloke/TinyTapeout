// SPDX-License-Identifier: Apache-2.0
`default_nettype none
`ifndef ARCADE_CONSTANTS_VH
`include "arcade_constants.vh"
`endif

module pacman_renderer (
    input wire [8:0] x,
    input wire [7:0] y,
    input wire active,
    input wire [7:0] pac_x, pac_y, ghost_x, ghost_y,
    input wire [2:0] pac_dir,
    input wire [15:0] pellets,
    input wire [1:0] lives, state,
    output reg [5:0] rgb
);
    function [15:0] maze_mask;
        input [3:0] row;
        begin
            case (row)
                `ARC_MAZE_ROW_0: maze_mask=`ARC_MAZE_SOLID;
                `ARC_MAZE_ROW_1: maze_mask=`ARC_MAZE_SIDES;
                `ARC_MAZE_ROW_2: maze_mask=`ARC_MAZE_LONG_BAR;
                `ARC_MAZE_ROW_3: maze_mask=`ARC_MAZE_CENTER;
                `ARC_MAZE_ROW_4: maze_mask=`ARC_MAZE_LEFT_CENTER;
                `ARC_MAZE_ROW_5: maze_mask=`ARC_MAZE_SIDES;
                `ARC_MAZE_ROW_6: maze_mask=`ARC_MAZE_TWO_BARS;
                `ARC_MAZE_ROW_7: maze_mask=`ARC_MAZE_SIDES;
                `ARC_MAZE_ROW_8: maze_mask=`ARC_MAZE_LEFT_CENTER;
                `ARC_MAZE_ROW_9: maze_mask=`ARC_MAZE_CENTER;
                `ARC_MAZE_ROW_10: maze_mask=`ARC_MAZE_LONG_BAR;
                default: maze_mask=`ARC_MAZE_SOLID;
            endcase
        end
    endfunction
    wire in_maze = x >= `ARC_FIELD_LEFT && x < `ARC_FIELD_END && y >= `ARC_MAZE_TOP && y < `ARC_MAZE_END_Y;
    wire [4:0] col_wide = x[8:4] - `ARC_FIELD_X_CELL_OFFSET;
    wire [3:0] col = col_wide[3:0];
    wire [3:0] row = y[7:4] - `ARC_MAZE_Y_CELL_OFFSET;
    wire [15:0] map_bits = maze_mask(row);
    wire wall = in_maze && map_bits[col];
    wire pellet_cell = !row[3] && row[0] &&
        col[1:0] == `ARC_PELLET_COLUMN_PATTERN;
    wire [3:0] pellet_index = {row[2:1],col[3:2]};
    wire power_pellet = pellet_index == `ARC_TELEPORT_LOWER_LEFT || pellet_index == `ARC_TELEPORT_UPPER_RIGHT;
    wire small_dot = x[3:0] >= `ARC_DOT_FIRST && x[3:0] <= `ARC_DOT_LAST && y[3:0] >= `ARC_DOT_FIRST && y[3:0] <= `ARC_DOT_LAST;
    wire large_dot = x[3:0] >= `ARC_POWER_FIRST && x[3:0] <= `ARC_POWER_LAST && y[3:0] >= `ARC_POWER_FIRST && y[3:0] <= `ARC_POWER_LAST;
    wire pellet = in_maze && pellet_cell && pellets[pellet_index] &&
        (power_pellet ? large_dot : small_dot);
    // Characters use the 16-pixel maze cell plus local bits, avoiding wide
    // coordinate subtraction in the pixel critical path.
    wire pac_shape = col_wide == {1'b0, pac_x[7:4]} && row == pac_y[7:4] &&
                     x[3:0] >= `ARC_CHAR_FIRST && x[3:0] <= `ARC_CHAR_LAST &&
                     y[3:0] >= `ARC_CHAR_FIRST && y[3:0] <= `ARC_CHAR_LAST;
    wire ghost_shape = col_wide == {1'b0, ghost_x[7:4]} && row == ghost_y[7:4] &&
                       x[3:0] >= `ARC_CHAR_FIRST && x[3:0] <= `ARC_CHAR_LAST &&
                       y[3:0] >= `ARC_CHAR_FIRST && y[3:0] <= `ARC_CHAR_LAST;
    // Three 4x4 life squares, spaced eight pixels apart at (32,12).
    wire life_icon = y[7:2] == `ARC_LIVES_Y_BIN && x[8:5] == `ARC_LIVES_X_BIN && !x[2] && x[4:3] < lives;
    always @* begin
        rgb = `ARC_RGB_BLACK;
        if (active) begin
            if (in_maze) begin
                if (wall)
                    rgb = `ARC_RGB_BLUE;
                else if (pellet) rgb = power_pellet ? `ARC_RGB_CYAN : `ARC_RGB_YELLOW;
            end
            if (ghost_shape) rgb = `ARC_RGB_RED;
            if (pac_shape) rgb = `ARC_RGB_YELLOW;
            if (life_icon) rgb = `ARC_RGB_WHITE;
            if (state[1] && x[8:6] == `ARC_BANNER_X_BIN && y[7:3] == `ARC_BANNER_Y_BIN)
                rgb = state[0] ? `ARC_RGB_GREEN : `ARC_RGB_RED;
        end
    end
endmodule
`default_nettype wire
