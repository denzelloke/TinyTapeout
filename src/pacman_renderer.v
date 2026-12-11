// SPDX-License-Identifier: Apache-2.0
`default_nettype none
`ifndef ARCADE_CONSTANTS_VH
`include "arcade_constants.vh"
`endif

module pacman_renderer (
    input wire [8:0] x,
    input wire [7:0] y,
    input wire active,
    input wire [7:0] pac_x,
    pac_y,
    ghost_x,
    ghost_y,
    input wire [2:0] pac_dir,
    input wire [15:0] pellets,
    input wire [1:0] lives,
    state,
    output reg [5:0] rgb,
    input wire anim,
    ghost_anim,
    input wire wall_pixel
);

  wire in_maze = x >= `ARC_FIELD_LEFT && x < `ARC_FIELD_END && y >= `ARC_MAZE_TOP && y < `ARC_MAZE_END_Y;
  wire [4:0] col_wide = x[8:4] - `ARC_FIELD_X_CELL_OFFSET;
  wire [3:0] col = col_wide[3:0];
  wire [3:0] row = y[7:4] - `ARC_MAZE_Y_CELL_OFFSET;
  wire wall = in_maze && wall_pixel;
  wire pellet_cell = !row[3] && row[0] && col[1:0] == `ARC_PELLET_COLUMN_PATTERN;
  wire [3:0] pellet_index = {row[2:1], col[3:2]};
  wire power_pellet = pellet_index == `ARC_TELEPORT_LOWER_LEFT || pellet_index == `ARC_TELEPORT_UPPER_RIGHT;
  wire small_dot = x[3:0] >= `ARC_DOT_FIRST && x[3:0] <= `ARC_DOT_LAST && y[3:0] >= `ARC_DOT_FIRST && y[3:0] <= `ARC_DOT_LAST;
  wire large_dot = x[3:0] >= `ARC_POWER_FIRST && x[3:0] <= `ARC_POWER_LAST && y[3:0] >= `ARC_POWER_FIRST && y[3:0] <= `ARC_POWER_LAST;
  wire pellet = in_maze && pellet_cell && pellets[pellet_index] &&
        (power_pellet ? large_dot : small_dot);
  // Characters use the 16-pixel maze cell plus local bits, avoiding wide
  // coordinate subtraction in the pixel critical path.
  // Local sprite coordinates follow every movement step, rather than snapping cells.
  wire [8:0] sx = x - 9'd32 - {1'b0, pac_x};
  wire [7:0] sy = y - 8'd16 - pac_y;
  wire [8:0] gx = x - 9'd32 - {1'b0, ghost_x};
  wire [7:0] gy = y - 8'd16 - ghost_y;
  wire pac_window = sx[8:4] == 0 && sy[7:4] == 0;
  wire ghost_window = gx[8:4] == 0 && gy[7:4] == 0;
  wire [3:0] px = sx[3:0], py = sy[3:0], hx = gx[3:0], hy = gy[3:0];
  wire pac_shape=pac_window && px>=3 && px<=12 && py>=3 && py<=12 &&
        !((px<5 || px>10) && (py<5 || py>10));
  wire [2:0] dx = px[2:0] ^ {3{!px[3]}};
  wire [2:0] dy = py[2:0] ^ {3{!py[3]}};
  wire mouth=anim && ((pac_dir==1 && !px[3] && dy<=dx) ||
        (pac_dir==2 && px[3] && dy<=dx) ||
        (pac_dir==3 && !py[3] && dx<=dy) || (pac_dir==4 && py[3] && dx<=dy));
  wire ghost_shape=ghost_window && hx>=3 && hx<=12 && hy>=3 && hy<=13 &&
        !(hy<5 && (hx<5 || hx>10)) && !(hy==13 && (hx[1]^ghost_anim));
  wire eye = (hx == 5 || hx == 6 || hx == 9 || hx == 10) && (hy == 6 || hy == 7 || hy == 8);
  // Three 4x4 life squares, spaced eight pixels apart at (32,12).
  wire life_icon = y[7:2] == `ARC_LIVES_Y_BIN && x[8:5] == `ARC_LIVES_X_BIN && !x[2] && x[4:3] < lives;
  always @* begin
    rgb = `ARC_RGB_BLACK;
    if (active) begin
      if (in_maze) begin
        if (wall) rgb = (x[3:0] == 0 || y[3:0] == 0) ? 6'b01_10_11 : 6'b00_00_10;
        else if (pellet) rgb = power_pellet ? `ARC_RGB_CYAN : `ARC_RGB_YELLOW;
      end
      if (ghost_shape) begin
        rgb = hx < 6 ? 6'b11_01_10 : (hx > 10 ? 6'b10_00_01 : 6'b11_00_01);
        if (eye) rgb = (hy == 8 && (hx == 6 || hx == 10)) ? 6'b00_00_01 : 6'b11_11_11;
      end
      if (pac_shape && !mouth) begin
        rgb = py < 6 ? 6'b11_11_10 : (py > 10 ? 6'b10_10_00 : 6'b11_11_00);
        if (py == 5 && px == 8) rgb = 0;
      end
      if (life_icon) rgb = `ARC_RGB_WHITE;
      if (state[1] && x[8:6] == `ARC_BANNER_X_BIN && y[7:3] == `ARC_BANNER_Y_BIN)
        rgb = state[0] ? `ARC_RGB_GREEN : `ARC_RGB_RED;
    end
  end
endmodule
`default_nettype wire
