// SPDX-License-Identifier: Apache-2.0
`timescale 1ns / 1ps
module integration;
  reg clk = 0;
  always #20 clk = ~clk;
  reg rst = 0, ena = 1, tick = 0;
  reg [7:0] buttons = 0;
  wire [7:0] uo, uio, oe;
  tt_um_denzel_arcade dut (
      buttons,
      uo,
      8'b0,
      uio,
      oe,
      ena,
      clk,
      rst
  );
  defparam dut.display.WAIT_TICKS = 1;
  task frame;
    begin
      @(negedge clk);
      tick = 1;
      @(negedge clk);
      tick = 0;
      repeat (100) @(negedge clk);
    end
  endtask
  task key(input [7:0] value);
    begin
      buttons = value;
      repeat (6) frame;
      buttons = 0;
      repeat (6) frame;
    end
  endtask
  integer i;
  reg [23:0] positions;
  initial begin
    force dut.tick = tick;
    repeat (4) @(negedge clk);
    rst = 1;
    repeat (6) frame;
    if (oe !== 8'h1f || uo !== 8'h49 || !dut.menu) $fatal(1, "Initial IO/menu/lives");
    for (i = 0; i < 5; i = i + 1) begin
      if (i > 0) begin
        key(32);
        key(4);
      end
      if(dut.difficulty!==((1<<i)-1) || dut.score_ones!==0 || dut.score_tens!==0)
        $fatal(1,"Difficulty/reset score");
      key(16);
      if (dut.menu || dut.state !== 0 || dut.lives !== 3) $fatal(1, "New game iteration %d", i);
      if (dut.gx !== 4 || dut.gy !== 4) $fatal(1, "Pacman reset positions");
      key(16);
      if (dut.state !== 1) $fatal(1, "Start game");
      key(4); if(dut.gy!==4) $fatal(1,"Up input fails to block at top wall");
      key(8); if(dut.gy<=4) $fatal(1,"Down input fails to move Pacman");
      key(32);
      positions = {dut.gx, dut.gy, dut.ga, dut.gb};
      repeat (20) frame;
      if ({dut.gx, dut.gy, dut.ga, dut.gb} !== positions) $fatal(1, "Menu fails to pause");
      key(32);
      if (dut.menu) $fatal(1, "Back");
      ena = 0;
      positions = {dut.gx, dut.gy, dut.ga, dut.gb};
      repeat (10) frame;
      if ({dut.gx, dut.gy, dut.ga, dut.gb} !== positions) $fatal(1, "Enable pause");
      ena = 1;
      // Pausing mid-update must freeze the engine without blocking LCD loads.
      @(negedge clk); tick=1;
      @(negedge clk); tick=0; ena=0;
      positions={dut.gx,dut.gy,dut.ga,dut.gb};
      repeat(40) @(negedge clk);
      if({dut.gx,dut.gy,dut.ga,dut.gb}!==positions || dut.display.hold_pixel)
        $fatal(1,"Mid-update enable pause / LCD arbitration");
      ena=1;repeat(40) @(negedge clk);
      // Directed end state: check restart needs a fresh second Start press.
      @(negedge clk);
      dut.session.state = 2;
      dut.session.lives = 0;
      key(16);
      if (dut.state !== 0 || dut.lives !== 3) $fatal(1, "Restart");
      key(16);
      if (dut.state !== 1) $fatal(1, "Launch after restart");
    end
    $display("PASS: top-level selection/reset/start/menu pause/enable/restart in Pacman");
    $finish;
  end
  initial begin
    #10000000;
    $fatal(1, "timeout");
  end
endmodule
