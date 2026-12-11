// SPDX-License-Identifier: Apache-2.0
`default_nettype none
// Shared 3x5 numeric font: score 00..16 and yellow difficulty 1..5.
module arcade_overlay (
    input wire [8:0] x,
    input wire [7:0] y,
    input wire menu,
    input wire [1:0] state,
    input wire [5:0] game_rgb,
    output reg [5:0] rgb,
    input wire [3:0] difficulty,
    input wire [3:0] score_ones,
    input wire score_tens
);
  // Bottom margin is outside the maze. Two 12x20 digits with 4-pixel strokes.
  wire hud = x[8:5] == 4 && y[6] && (y[5] ^ y[4]) && (y[7] != menu);
  wire [3:0] level_number = {
    1'b0,
    difficulty[2],
    difficulty[0] && !difficulty[2],
    !difficulty[0] || (difficulty[1] && !difficulty[2]) || difficulty[3]
  };
  wire [3:0] number = menu ? level_number : x[4] ? score_ones : {3'b0, score_tens};
  wire [2:0] row = {~y[4], y[3:2]};
  wire [1:0] col = x[3:2];
  wire [6:0] segments;
  assign segments[0] = (~number[0] & ~number[2]) | (number[1]) | (number[0] & number[2]) | (number[3]);
  assign segments[1] = (~number[2]) | (~number[0] & ~number[1]) | (number[0] & number[1]);
  assign segments[2] = (~number[1]) | (number[0]) | (number[2]);
  assign segments[3] = (~number[0] & ~number[2]) | (number[1] & ~number[2]) | (number[0] & ~number[1] & number[2]) | (~number[0] & number[1]) | (number[3]);
  assign segments[4] = (~number[0] & ~number[2]) | (~number[0] & number[1]);
  assign segments[5] = (~number[0] & ~number[1]) | (~number[1] & number[2]) | (~number[0] & number[2]) | (number[3]);
  assign segments[6] = (number[1] & ~number[2]) | (~number[1] & number[2]) | (number[3]) | (~number[0] & number[1]);
  wire ink = ((row==0) && segments[0]) ||
            ((row==2) && (segments[6] || (col==0 && segments[5] && segments[4]) ||
                         (col==2 && segments[1] && segments[2]))) ||
            ((row==4) && segments[3]) ||
            ((col==0) && ((row==1 && segments[5]) || (row==3 && segments[4]))) ||
            ((col==2) && ((row==1 && segments[1]) || (row==3 && segments[2])));
  always @* begin
    rgb = menu ? 6'b00_00_01 : game_rgb;
    if (!menu && state == 0 && y[7:2] == 55 && x[8:4] == 5) rgb = 6'b00_11_11;
    if (hud) begin
      rgb = 6'b00_00_01;
      if (col < 3 && ink && (!menu || x[4])) rgb = menu ? 6'b11_11_00 : 6'b11_11_11;
    end
  end
endmodule
`default_nettype wire
