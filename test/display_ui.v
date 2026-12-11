// SPDX-License-Identifier: Apache-2.0
`timescale 1ns / 1ps
module display_ui;
  reg clk = 0;
  always #20 clk = ~clk;
  reg rst = 0;
  wire [8:0] x;
  wire [7:0] y;
  wire sck, mosi, dc, cs, reset;
  wire [ 5:0] colour = {x[1:0], y[1:0], x[3:2]};
  reg  [ 5:0] expected_colour;
  reg  [15:0] expected_pixel;
  ili9341_display #(
      .WAIT_TICKS(2)
  ) lcd (
      clk,
      delay_tick,
      delay_div < 2,
      rst,
      colour,
      x,
      y,
      sck,
      mosi,
      dc,
      cs,
      reset
  );
  reg [3:0] delay_div = 0;
  always @(posedge clk) delay_div <= delay_div + 1'b1;
  wire delay_tick = &delay_div;
  reg tick = 0;
  reg [5:0] buttons = 0;
  reg ena = 1;
  wire [5:0] held, press;
  wire menu, game_reset;
  wire [3:0] difficulty;
  arcade_ui ui (
      clk,
      rst,
      tick,
      ena,
      buttons,
      held,
      press,
      menu,
      game_reset,difficulty
  );
  integer n = 0, bitnum = 0, pixel_bytes = 0, frames = 0, resets = 0;
  reg [7:0] byte_value = 0;
  reg [8:0] expected[0:34];
  reg pixel_stream = 0;
  integer px, py;
  always @(posedge clk) if (game_reset) resets = resets + 1;
  always @(posedge sck) begin
    if (cs || !reset) $fatal(1, "SPI while reset/deselected");
    byte_value = {byte_value[6:0], mosi};
    bitnum = bitnum + 1;
    if (bitnum == 8) begin
      bitnum = 0;
      if (n < 35) begin
        if ({dc, byte_value} !== expected[n])
          $fatal(1, "Init byte %0d got %h expected %h", n, {dc, byte_value}, expected[n]);
        n = n + 1;
      end else if (!dc) begin
        if (byte_value != 8'h2c || pixel_bytes != 153600) $fatal(1, "Frame length / RAMWR");
        frames = frames + 1;
        pixel_bytes = 0;
      end else begin
        px = (pixel_bytes / 2) % 320;
        py = (pixel_bytes / 2) / 320;
        expected_colour = {px[1:0], py[1:0], px[3:2]};
        expected_pixel = {
          expected_colour[5:4],
          expected_colour[5:4],
          expected_colour[5],
          expected_colour[3:2],
          expected_colour[3:2],
          expected_colour[3:2],
          expected_colour[1:0],
          expected_colour[1:0],
          expected_colour[1]
        };
        if (byte_value !== ((pixel_bytes % 2 == 0) ? expected_pixel[15:8] : expected_pixel[7:0]))
          $fatal(1, "Pixel order byte %0d: %h", pixel_bytes, byte_value);
        pixel_bytes = pixel_bytes + 1;
      end
    end
  end
  task sample;
    begin
      repeat (4) @(negedge clk);
      tick = 1;
      @(negedge clk);
      tick = 0;
    end
  endtask
  task key(input [5:0] value);
    begin
      buttons = value;
      repeat (6) sample;
      buttons = 0;
      repeat (6) sample;
    end
  endtask
  initial begin
    expected[0]  = 9'h001;
    expected[1]  = 9'h028;
    expected[2]  = 9'h0c0;
    expected[3]  = 9'h123;
    expected[4]  = 9'h0c1;
    expected[5]  = 9'h110;
    expected[6]  = 9'h0c5;
    expected[7]  = 9'h13e;
    expected[8]  = 9'h128;
    expected[9]  = 9'h0c7;
    expected[10] = 9'h186;
    expected[11] = 9'h036;
    expected[12] = 9'h128;
    expected[13] = 9'h03a;
    expected[14] = 9'h155;
    expected[15] = 9'h0b1;
    expected[16] = 9'h100;
    expected[17] = 9'h118;
    expected[18] = 9'h0b6;
    expected[19] = 9'h108;
    expected[20] = 9'h182;
    expected[21] = 9'h127;
    expected[22] = 9'h011;
    expected[23] = 9'h029;
    expected[24] = 9'h02a;
    expected[25] = 9'h100;
    expected[26] = 9'h100;
    expected[27] = 9'h101;
    expected[28] = 9'h13f;
    expected[29] = 9'h02b;
    expected[30] = 9'h100;
    expected[31] = 9'h100;
    expected[32] = 9'h100;
    expected[33] = 9'h1ef;
    expected[34] = 9'h02c;
    repeat (4) @(negedge clk);
    rst = 1;
    if (!menu) $fatal(1, "Boot menu");
    if(difficulty!==0) $fatal(1,"Default difficulty");
    key(8); if(resets!=0) $fatal(1,"Lower clamp reset");
    buttons=4; repeat(30) sample;
    if(difficulty!==1 || resets!=1 || !menu) $fatal(1,"Held difficulty repeats");
    buttons=0; repeat(6) sample;
    repeat(3) key(4);
    if(difficulty!==15 || resets!=4) $fatal(1,"Upper level");
    key(4); if(difficulty!==15 || resets!=4) $fatal(1,"Upper clamp");
    repeat(4) key(8);
    if(difficulty!==0 || resets!=8) $fatal(1,"Decrease difficulty");
    key(1); key(2);
    if(!menu || resets!=8) $fatal(1,"Unused menu arrows");
    key(16);
    if(menu || resets!=8) $fatal(1,"Start closes menu");
    key(4);key(8);
    if(difficulty!==0 || resets!=8) $fatal(1,"Play arrows change level");
    key(32);key(32);
    if(menu || resets!=8) $fatal(1,"Menu resume resets game");
    ena = 0;
    key(32);
    if (menu) $fatal(1, "Disabled UI");
    ena = 1;
    wait (frames == 1 && pixel_bytes == 16);
    @(negedge clk);
    rst = 0;
    repeat (3) @(negedge clk);
    if (!cs || reset || sck) $fatal(1, "Reset does not abort display");
    $display(
        "PASS: UI navigation/debounce/hold/disable and full SPI frame, restart, RGB byte order");
    $finish;
  end
  initial begin
    #300000000;
    $fatal(1, "timeout");
  end
endmodule
