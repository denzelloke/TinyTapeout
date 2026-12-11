// SPDX-License-Identifier: Apache-2.0
`timescale 1ns / 1ps
module preview;
  reg [8:0] x = 0;
  reg [7:0] y = 0;
  reg menu = 1, anim = 0;
  wire [5:0] maze, rgb;
  wire raster_wall;
  pacman_wall raster (
      x[7:4] - 4'd2,
      y[7:4] - 4'd1,
      raster_wall
  );
  pacman_renderer pr (
      x,
      y,
      1'b1,
      8'd16,
      8'd16,
      8'd160,
      8'd80,
      3'd2,
      16'hffff,
      2'd3,
      2'd1,
      maze,
      anim,
      anim,
      raster_wall
  );
  arcade_overlay ov (
      x,
      y,
      menu,
      2'd1,
      maze,
      rgb,4'd3,4'd7,1'b0
  );
  integer f, i, j, k;
  initial begin
    for (k = 0; k < 3; k = k + 1) begin
      menu = k == 0;
      anim = k == 2;
      case (k)
        0: f = $fopen("/tmp/menu.ppm", "w");
        1: f = $fopen("/tmp/pacman_closed.ppm", "w");
        2: f = $fopen("/tmp/pacman_open.ppm", "w");
      endcase
      $fwrite(f, "P3\n320 240\n255\n");
      for (j = 0; j < 240; j = j + 1)
      for (i = 0; i < 320; i = i + 1) begin
        x = i;
        y = j;
        #1;
        $fwrite(f, "%0d %0d %0d\n", rgb[5:4] * 85, rgb[3:2] * 85, rgb[1:0] * 85);
      end
      $fclose(f);
    end
    $finish;
  end
endmodule
