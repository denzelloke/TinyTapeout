// SPDX-License-Identifier: Apache-2.0
`default_nettype none
module tt_um_denzel_arcade (
    input wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input wire [7:0] uio_in,
    output wire [7:0] uio_out,
    uio_oe,
    input wire ena,
    clk,
    rst_n
);
  reg [18:0] divider;
  // Maximal-length x^19+x^18+x^17+x^14+1 sequence, seed 1.
  // Terminal is reached after 333332 shifts: one tick per 333333 clocks.
  wire tick = divider == 19'h207d9;
  always @(posedge clk)
    if (!rst_n || tick) divider <= 19'd1;
    else divider <= {divider[17:0], divider[18] ^ divider[17] ^ divider[16] ^ divider[13]};
  wire [5:0] held, press;
  wire menu, game_reset;
  wire [3:0] difficulty;
  wire [3:0] score_ones;
  wire score_tens;
  arcade_ui ui (
      clk,
      rst_n,
      tick,
      ena,
      ui_in[5:0],
      held,
      press,
      menu,
      game_reset,
      difficulty
  );
  reg controls_ready;
  always @(posedge clk) begin
    if (!rst_n || menu || game_reset) controls_ready <= 0;
    else if (tick && held == 0) controls_ready <= 1;
  end
  wire game_rst_n = rst_n && !game_reset;
  wire [5:0] gx, gy, ga, gb;
  wire [15:0] pellets;
  wire [1:0] lives, state;
  wire lost, won, done, launch_saved, motion_phase;
  wire [2:0] direction;
  // Finish any in-flight update even when the menu opens; suppress new requests.
  arcade_session session (
      clk,
      game_rst_n,
      ena,
      done,
      launch_saved,
      lost,
      won,
      lives,
      state,
  );
  wire [3:0] query_x, query_y;
  wire engine_busy, wall_pixel;
  wire [3:0] raster_col = x[7:4] - 4'd2, raster_row = y[7:4] - 4'd1;
  pacman_wall walls (
      (engine_busy && ena) ? query_x : raster_col,
      (engine_busy && ena) ? query_y : raster_row,
      wall_pixel
  );
  arcade_engine engine (
      clk,
      game_rst_n,
      ena,
      tick && !menu,
      held[0] && controls_ready,
      held[1] && controls_ready,
      held[2] && controls_ready,
      held[3] && controls_ready,
      press[4] && controls_ready,
      state,
      gx,
      gy,
      ga,
      gb,
      pellets,
      direction,
      lost,
      won,
      done,
      launch_saved,
      motion_phase,
      query_x,
      query_y,
      wall_pixel,
      engine_busy,
      difficulty,
      score_ones,
      score_tens
  );
  wire [8:0] x;
  wire [7:0] y;
  wire [5:0] rgb_pac, rgb;
  pacman_renderer maze_renderer (
      x,
      y,
      1'b1,
      {gx, 2'b0},
      {gy, 2'b0},
      {ga, 2'b0},
      {gb, 2'b0},
      direction,
      pellets,
      lives,
      state,
      rgb_pac,
      (gx[1] ^ gy[1]),
      (ga[1] ^ gb[1]),
      wall_pixel
  );
  arcade_overlay overlay (
      x,
      y,
      menu,
      state,
      rgb_pac,
      rgb,
      difficulty,
      score_ones,
      score_tens
  );
  wire sclk, mosi, dc, cs_n, lcd_reset;
  ili9341_display display (
      clk,
      tick,
      engine_busy && ena,
      rst_n,
      rgb,
      x,
      y,
      sclk,
      mosi,
      dc,
      cs_n,
      lcd_reset
  );
  assign uio_out = {3'b0, lcd_reset, dc, cs_n, mosi, sclk};
  assign uio_oe  = 8'h1f;
  assign uo_out  = {1'b0, lives[1], 2'b0, (|lives), 2'b0, (&lives)};
  wire unused = &{1'b0, ui_in[7:6], uio_in, motion_phase};
endmodule
`default_nettype wire
