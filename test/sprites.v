// SPDX-License-Identifier: Apache-2.0
`timescale 1ns / 1ps
module sprites;
  reg [8:0] x;
  reg [7:0] y;
  reg [2:0] dir = 2;
  reg anim = 0;
  wire [5:0] rgb;
  wire raster_wall;
  pacman_wall raster (
      x[7:4] - 4'd2,
      y[7:4] - 4'd1,
      raster_wall
  );
  pacman_renderer dut (
      x,
      y,
      1'b1,
      8'd16,
      8'd16,
      8'd160,
      8'd80,
      dir,
      16'b0,
      2'd3,
      2'd1,
      rgb,
      anim,
      anim,
      raster_wall
  );
  task pixel(input integer px, py);
    begin
      x = px;
      y = py;
      #1;
    end
  endtask
  integer i;
  reg [5:0] highlight;
  initial begin
    for (i = 1; i <= 4; i = i + 1) begin
      dir  = i;
      anim = 0;
      case (i)
        1: pixel(52, 39);
        2: pixel(59, 39);
        3: pixel(55, 36);
        4: pixel(55, 43);
      endcase
      if (rgb == 0) $fatal(1, "Closed mouth missing body");
      anim = 1;
      #1;
      if (rgb != 0) $fatal(1, "Directional mouth did not open");
    end
    anim = 0;
    pixel(54, 36);
    highlight = rgb;
    pixel(54, 43);
    if (rgb == highlight || rgb == 0) $fatal(1, "Pacman shading");
    pixel(197, 102);
    if (rgb != 6'b111111) $fatal(1, "Ghost white eyes");
    pixel(198, 104);
    if (rgb != 6'b000001) $fatal(1, "Ghost pupil");
    pixel(198, 109);
    highlight = rgb;
    anim = 1;
    #1;
    if (rgb == highlight) $fatal(1, "Ghost feet animation");
    $display("PASS: four mouth directions, Pacman shading, ghost eyes/pupils/feet");
    $finish;
  end
endmodule
