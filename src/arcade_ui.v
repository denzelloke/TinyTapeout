// SPDX-License-Identifier: Apache-2.0
`default_nettype none
module arcade_ui (
    input wire clk,
    rst_n,
    tick,
    ena,
    input wire [5:0] buttons,
    output wire [5:0] held,
    output wire [5:0] press,
    output reg menu,
    output wire game_reset,
    output reg [3:0] difficulty
);
  reg [5:0] sync1, sync2, previous;
  reg [1:0] sample, stable;
  // Directions are synchronized levels; only Start/Menu require debounce.
  assign held  = {stable, sync2[3:0]};
  assign press = held & ~previous;
  wire increase = press[2] && !difficulty[3];
  wire decrease = !press[2] && press[3] && difficulty[0];
  assign game_reset = ena && tick && menu && (increase || decrease) && !press[5];
  always @(posedge clk) begin
    if (!rst_n) begin
      sync1 <= 0;
      sync2 <= 0;
      sample <= 0;
      stable <= 0;
      previous <= 0;
      menu <= 1;
      difficulty <= 0;
    end else begin
      sync1 <= buttons;
      sync2 <= sync1;
      if (tick) begin
        sample   <= sync2[5:4];
        stable   <= (stable & (sample ^ sync2[5:4])) | (sync2[5:4] & ~(sample ^ sync2[5:4]));
        previous <= held;
        if (ena) begin
          if (press[5]) menu <= ~menu;
          else if (menu) begin
            if (increase) difficulty <= {difficulty[2:0], 1'b1};
            else if (decrease) difficulty <= {1'b0, difficulty[3:1]};
            if (press[4]) menu <= 0;
          end
        end
      end
    end
  end
endmodule
`default_nettype wire
