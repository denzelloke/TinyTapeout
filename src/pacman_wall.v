// SPDX-License-Identifier: Apache-2.0
`default_nettype none
`include "arcade_constants.vh"
module pacman_wall (
    input wire [3:0] col,
    row,
    output wire wall
);
  function maze_wall;
    input [3:0] cx, cy;
    begin
      maze_wall = cx == `ARC_MAZE_COL_0 || cx == `ARC_MAZE_COL_15 || cy == `ARC_MAZE_ROW_0 || cy >= `ARC_MAZE_ROW_11 ||
                ((cy == `ARC_MAZE_ROW_2 || cy == `ARC_MAZE_ROW_10) && cx >= `ARC_MAZE_COL_4 && cx <= `ARC_MAZE_COL_11) ||
                ((cy == `ARC_MAZE_ROW_3 || cy == `ARC_MAZE_ROW_4 || cy == `ARC_MAZE_ROW_8 || cy == `ARC_MAZE_ROW_9) && cx == `ARC_MAZE_COL_8) ||
                ((cy == `ARC_MAZE_ROW_4 || cy == `ARC_MAZE_ROW_6 || cy == `ARC_MAZE_ROW_8) && cx >= `ARC_MAZE_COL_4 && cx <= `ARC_MAZE_COL_6) ||
                (cy == `ARC_MAZE_ROW_6 && cx >= `ARC_MAZE_COL_9 && cx <= `ARC_MAZE_COL_11);
    end
  endfunction
  assign wall = maze_wall(col, row);
endmodule
`default_nettype wire
