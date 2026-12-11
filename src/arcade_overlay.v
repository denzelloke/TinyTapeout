// SPDX-License-Identifier: Apache-2.0
`default_nettype none
// Compact pixel-art action cards. Menu: left arrow resumes, right arrow starts
// a new game. In-game: triangle=start, cross_icon=game over, trophy=win.
module arcade_overlay (
    input wire [8:0] x,
    input wire [7:0] y,
    input wire menu,
    input wire [1:0] state,
    input wire [5:0] game_rgb,
    output reg [5:0] rgb
);
  wire [3:0] lx = x[5:2], ly = y[5:2];
  wire icon_box = (lx >= 4 && lx <= 11 && ly >= 4 && ly <= 11);
  wire [5:0] icon_index = {y[4:2] ^ 3'd4, x[4:2] ^ 3'd4};
  wire [63:0] left_arrow_bits=64'b0000100000001100011111100111111101111111011111100000110000001000;
  wire left_arrow = icon_box && left_arrow_bits[icon_index];
  wire [63:0] right_arrow_bits=64'b0001000000110000011111101111111011111110011111100011000000010000;
  wire right_arrow = icon_box && right_arrow_bits[icon_index];
  wire [63:0] triangle_bits = 64'b0000010000001100000111000011110000111100000111000000110000000100;
  wire triangle = icon_box && triangle_bits[icon_index];
  wire [63:0] cross_icon_bits=64'b1000000101000010001001000001100000011000001001000100001010000001;
  wire cross_icon = icon_box && cross_icon_bits[icon_index];
  wire [63:0] trophy_bits = 64'b0111111000111100000110000001100000111100011111101111111111111111;
  wire trophy = icon_box && trophy_bits[icon_index];
  always @* begin
    rgb = game_rgb;
    if (menu) begin
      rgb = 6'b00_00_01;
      if (y[7:6] == 1 && (x[8:6] == 1 || x[8:6] == 3)) begin
        rgb = (lx == 0 || ly == 0) ? 6'b00_11_11 : 6'b00_01_10;
        if ((x[8:6] == 1 && left_arrow) || (x[8:6] == 3 && right_arrow)) rgb = 6'b11_11_11;
      end
      if(x[8:6]==2 && y[7:6]==1 && (lx==5 || lx==6 || lx==9 || lx==10) && ly>=4 && ly<=11)
        rgb = 6'b11_11_00;
    end else if (state != 1 && x[8:6] == 2 && y[7:6] == 3) begin
      rgb = 6'b00_00_01;
      if (state == 0 && triangle) rgb = 6'b00_11_11;
      if (state == 2 && cross_icon) rgb = 6'b11_00_00;
      if (state == 3 && trophy) rgb = 6'b11_11_00;
    end
  end
endmodule
`default_nettype wire
