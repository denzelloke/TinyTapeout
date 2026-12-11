// SPDX-License-Identifier: Apache-2.0
`default_nettype none
// Mode 0, clk/4 = 6.3 MHz at 25.2 MHz. RGB565, landscape, no framebuffer.
module ili9341_display #(
    parameter WAIT_TICKS = 8
) (
    input wire clk,
    delay_tick,
    hold_pixel,
    rst_n,
    input wire [5:0] pixel,
    output reg [8:0] x,
    output reg [7:0] y,
    output wire sclk,
    mosi,
    output reg dc,
    output wire cs_n,
    output wire reset_n
);
  reg  [3:0] timer;
  reg  [1:0] startup;
  wire [5:0] index = x[5:0];
  reg  [5:0] colour;
  reg  [4:0] bit_phase;
  reg busy, pixels, low_byte;
  reg [8:0] command;
  assign reset_n = rst_n && startup != 0;
  assign cs_n = !rst_n || startup < 2;
  assign sclk = busy && bit_phase[1];
  wire [15:0] colour_word = {
    colour[5:4],
    colour[5:4],
    colour[5],
    colour[3:2],
    colour[3:2],
    colour[3:2],
    colour[1:0],
    colour[1:0],
    colour[1]
  };
  assign mosi = pixels ? colour_word[{~low_byte, ~bit_phase[4:2]}] : command[3'd7-bit_phase[4:2]];
  always @* begin
    command = 9'h000;
    case (index)
      0: command = 9'h001;  // software reset
      1: command = 9'h028;
      2: command = 9'h0c0;
      3: command = 9'h123;
      4: command = 9'h0c1;
      5: command = 9'h110;
      6: command = 9'h0c5;
      7: command = 9'h13e;
      8: command = 9'h128;
      9: command = 9'h0c7;
      10: command = 9'h186;
      11: command = 9'h036;
      12: command = 9'h128;  // MV + BGR, landscape
      13: command = 9'h03a;
      14: command = 9'h155;
      15: command = 9'h0b1;
      16: command = 9'h100;
      17: command = 9'h118;
      18: command = 9'h0b6;
      19: command = 9'h108;
      20: command = 9'h182;
      21: command = 9'h127;
      22: command = 9'h011;  // sleep out, wait 127ms
      23: command = 9'h029;
      24: command = 9'h02a;
      25: command = 9'h100;
      26: command = 9'h100;
      27: command = 9'h101;
      28: command = 9'h13f;
      29: command = 9'h02b;
      30: command = 9'h100;
      31: command = 9'h100;
      32: command = 9'h100;
      33: command = 9'h1ef;
      34: command = 9'h02c;
      default: command = 9'bxxxxxxxxx;  // Unreachable: sequencer uses indices 0..34 only.
    endcase
  end
  always @(posedge clk) begin
    if (!rst_n) begin
      timer <= WAIT_TICKS;
      startup <= 0;
      colour <= 0;
      bit_phase <= 0;
      busy <= 0;
      pixels <= 0;
      low_byte <= 0;
      dc <= 0;
      x <= 0;
      y <= 0;
    end else if (startup < 2) begin
      if (delay_tick) begin
        if (timer == 1) begin
          timer   <= startup == 0 ? WAIT_TICKS : 0;
          startup <= startup + 1'b1;
        end else timer <= timer - 1'b1;
      end
    end else if (timer != 0) begin
      if (delay_tick) timer <= timer - 1'b1;
    end else if (busy) begin
      bit_phase <= bit_phase + 1'b1;
      if (bit_phase == 31) begin
        busy <= 0;
        if (!pixels) begin
          if (index == 0 || index == 22) timer <= WAIT_TICKS + 1;
          if (index == 34) begin
            x <= 0;
            pixels <= 1;
            low_byte <= 0;
          end else x <= x + 1'b1;
        end else begin
          low_byte <= ~low_byte;
          if (low_byte) begin
            if (x == 319) begin
              x <= 0;
              if (y == 239) begin
                y <= 0;
                pixels <= 0;
                x <= 34;
              end else y <= y + 1'b1;
            end else x <= x + 1'b1;
          end
        end
      end
    end else if (!(pixels && !low_byte && hold_pixel)) begin
      busy <= 1;
      bit_phase <= 0;
      if (pixels) begin
        dc <= 1;
        if (!low_byte) colour <= pixel;
      end else begin
        dc <= command[8];
      end
    end
  end
endmodule
`default_nettype wire
