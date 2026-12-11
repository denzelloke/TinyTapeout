// SPDX-License-Identifier: Apache-2.0
`default_nettype none
`ifndef ARCADE_CONSTANTS_VH
`include "arcade_constants.vh"
`endif

// Pacman and the ghost share one 6-bit movement ALU.
// A frame request starts a bounded sequence on the 60 Hz gameplay tick. The
// session controller commits lives/state only when done is asserted.
module arcade_engine (
    input wire clk,
    rst_n,
    ena,
    frame,
    input wire left,
    right,
    up,
    down,
    launch,
    input wire [1:0] state,
    output reg [5:0] x,
    y,
    a,
    b,
    output reg [15:0] pellets,
    output reg [2:0] direction,
    output reg lost,
    won,
    output wire done,
    launch_saved,
    output wire motion_phase,
    output wire [3:0] query_x,
    query_y,
    input wire query_wall,
    output wire busy,
    input wire [3:0] difficulty,
    output reg [3:0] score_ones,
    output reg score_tens
);
  reg [2:0] cadence;
  assign motion_phase = cadence[0];
  // Ghost decision uses the old count at IDLE; player uses the incremented count.
  // Thermometer levels 0000,0001,0011,0111,1111 avoid arithmetic/decode.
  wire ghost_move = difficulty[0] &&
      (cadence[0] || difficulty[3]) &&
      (cadence[1] || difficulty[2]) &&
      (cadence[2] || difficulty[1]);
  wire player_move = !difficulty[0] ? cadence[1:0] == 0 : !cadence[0];
  // Binary encoding avoids a flip-flop per microstep.
  (* fsm_encoding = "none" *) reg [3:0] phase;
  // Cadence is shared by player and ghost; difficulty sets their movement rates.
  reg [4:0] buttons;
  // Four legal neighbouring maze cells, in direction order.
  reg [3:0] flags;
  reg [2:0] ghost_dir;
  // Requests come only from this frame; released directions are not queued.
  wire [2:0] wanted = buttons[`ARC_BTN_LEFT] ? `ARC_DIR_LEFT : buttons[`ARC_BTN_RIGHT] ? `ARC_DIR_RIGHT :
                        buttons[`ARC_BTN_UP] ? `ARC_DIR_UP : buttons[`ARC_BTN_DOWN] ? `ARC_DIR_DOWN : `ARC_DIR_STOP;
  assign done = phase == `ARC_STEP_FINISH;
  assign launch_saved = buttons[`ARC_BTN_LAUNCH];
  wire aligned = x[1:0] == 0 && y[1:0] == 0;
  wire ghost_aligned = a[1:0] == 0 && b[1:0] == 0;

  // Exactly one gameplay wall decoder. Four neighbors of each character
  // are queried on consecutive clocks; the visible maze map is unchanged.

  assign busy = phase != `ARC_STEP_IDLE;
  wire scanning = phase[3];
  wire [5:0] probe_x = phase[2] ? x : a;
  wire [5:0] probe_y = phase[2] ? y : b;
  reg [1:0] source_select;
  wire [5:0] alu_a = source_select[1] ? (source_select[0] ? b : a) : (source_select[0] ? y : x);
  reg [5:0] alu_b;
  wire [5:0] alu_value = alu_a + alu_b;
  // Six-bit arithmetic is consumed once per microstep.
  wire [5:0] alu_result = alu_value;
  always @* begin
    source_select = `ARC_ALU_X;
    alu_b = 0;
    case (phase)
      `ARC_STEP_G_STEP: begin
        source_select = {1'b1, (ghost_dir == `ARC_DIR_UP || ghost_dir == `ARC_DIR_DOWN)};
        alu_b = (ghost_dir == `ARC_DIR_RIGHT || ghost_dir == `ARC_DIR_DOWN) ? `ARC_DELTA_PLUS_ONE : `ARC_DELTA_MINUS_ONE;
      end
      `ARC_STEP_P_STEP: begin
        source_select = {1'b0, (direction == `ARC_DIR_UP || direction == `ARC_DIR_DOWN)};
        alu_b = (direction == `ARC_DIR_RIGHT || direction == `ARC_DIR_DOWN) ? `ARC_DELTA_PLUS_ONE : `ARC_DELTA_MINUS_ONE;
      end
      default: begin
        if (scanning) begin
          source_select = {!phase[2], phase[1]};
          alu_b = phase[0] ? `ARC_DELTA_PLUS_CELL : `ARC_DELTA_MINUS_CELL;
        end
      end
    endcase
  end
  assign query_x = phase[1] ? probe_x[5:2] : alu_result[5:2];
  assign query_y = phase[1] ? alu_result[5:2] : probe_y[5:2];
  wire query_open = !query_wall;
  wire wanted_open = wanted == `ARC_DIR_LEFT ? flags[0] : wanted == `ARC_DIR_RIGHT ? flags[1] :
                       wanted == `ARC_DIR_UP ? flags[2] : wanted == `ARC_DIR_DOWN ? flags[3] : 1'b0;
  // Avoid two-cell oscillation beside walls; reverse only at a dead end.
  wire [3:0] ghost_forward = flags &
        {ghost_dir != `ARC_DIR_UP, ghost_dir != `ARC_DIR_DOWN, ghost_dir != `ARC_DIR_LEFT, ghost_dir != `ARC_DIR_RIGHT};
  wire [3:0] ghost_options = (|ghost_forward) ? ghost_forward : flags;
  wire [2:0] ghost_turn = (a[5:2] > x[5:2]) && ghost_options[0] ? `ARC_DIR_LEFT :
        (a[5:2] < x[5:2]) && ghost_options[1] ? `ARC_DIR_RIGHT :
        (b[5:2] > y[5:2]) && ghost_options[2] ? `ARC_DIR_UP :
        (b[5:2] < y[5:2]) && ghost_options[3] ? `ARC_DIR_DOWN :
        ghost_options[0] ? `ARC_DIR_LEFT : ghost_options[1] ? `ARC_DIR_RIGHT : ghost_options[2] ? `ARC_DIR_UP : ghost_options[3] ? `ARC_DIR_DOWN : `ARC_DIR_STOP;

  // Reset restores all 16 pellets; individual pickups clear one bit.
  wire pellet_reset = phase == `ARC_STEP_IDLE && frame && state[1] && launch;
  wire pellet_cell = !y[5] && y[2] && x[3:2] == `ARC_PELLET_COLUMN_PATTERN;
  wire [3:0] pellet_index = {y[4:3], x[5:4]};
  wire pellet_clear = phase == `ARC_STEP_IDLE && frame && state == `ARC_STATE_PLAY && pellet_cell;
  // Large teleport pellets: lower-left (index 12), upper-right (index 3).
  wire power_eaten = pellet_clear &&
        ((pellets[`ARC_TELEPORT_LOWER_LEFT] && pellet_index == `ARC_TELEPORT_LOWER_LEFT) || (pellets[`ARC_TELEPORT_UPPER_RIGHT] && pellet_index == `ARC_TELEPORT_UPPER_RIGHT));
  wire ghost_contact = x[5:2] == a[5:2] && y[5:2] == b[5:2];
  // Decimal 00..16: increment only when a previously present pellet is cleared.
  always @(posedge clk) begin
    if (!rst_n) begin
      score_ones <= 0;
      score_tens <= 0;
    end else if (ena) begin
      if (pellet_reset) begin
        score_ones <= 0;
        score_tens <= 0;
      end else if (pellet_clear && pellets[pellet_index]) begin
        if (score_ones == 9) begin
          score_ones <= 0;
          score_tens <= 1;
        end else score_ones <= score_ones + 1'b1;
      end
    end
  end
  genvar bi;
  generate
    for (bi = 0; bi < `ARC_BITMAP_SIZE; bi = bi + 1) begin : pellet_storage
      always @(posedge clk) begin
        if (!rst_n) pellets[bi] <= 1'b1;
        else
          pellets[bi] <= (ena && pellet_reset) ||
                (pellets[bi] && !(ena && pellet_clear && pellet_index == bi));
      end
    end
  endgenerate

  always @(posedge clk) begin
    if (!rst_n) begin
      phase <= `ARC_STEP_IDLE;
      buttons <= 0;
      flags <= 0;
      ghost_dir <= `ARC_DIR_LEFT;
      cadence <= 0;
      x <= `ARC_PAC_START;
      y <= `ARC_PAC_START;
      a <= `ARC_GHOST_START_X;
      b <= `ARC_GHOST_START_Y;
      direction <= `ARC_DIR_RIGHT;
      lost <= 0;
      won <= 0;
    end else if (ena) begin
      case (phase)
        `ARC_STEP_IDLE:
        if (frame) begin
          buttons <= {launch, down, up, right, left};
          if (state == `ARC_STATE_PLAY) cadence <= cadence + 1'b1;
          else cadence <= 0;
          lost <= ghost_contact && !power_eaten;
          won  <= pellets == 0;
          if ((state == `ARC_STATE_SERVE || state[1]) && launch) begin
            x <= `ARC_PAC_START;
            y <= `ARC_PAC_START;
            a <= `ARC_GHOST_START_X;
            b <= `ARC_GHOST_START_Y;
            direction <= `ARC_DIR_RIGHT;
            ghost_dir <= `ARC_DIR_LEFT;
            phase <= `ARC_STEP_FINISH;
          end else if (state == `ARC_STATE_PLAY) begin
            if (power_eaten) begin
              // Large pellet teleports the ghost; pickup wins over contact.
              a <= `ARC_GHOST_START_X;
              b <= `ARC_GHOST_START_Y;
              ghost_dir <= `ARC_DIR_LEFT;
              phase <= aligned ? `ARC_STEP_P_SCAN : `ARC_STEP_P_STEP;
            end else begin
              // Skip ghost microsteps on frames outside its selected cadence.
              phase <= !ghost_move ? (aligned ? `ARC_STEP_P_SCAN : `ARC_STEP_P_STEP) :
                                    (ghost_aligned ? `ARC_STEP_G_SCAN : `ARC_STEP_G_STEP);
            end
          end else phase <= `ARC_STEP_FINISH;
        end
        `ARC_STEP_G_SCAN+`ARC_SCAN_LEFT,
                `ARC_STEP_G_SCAN+`ARC_SCAN_RIGHT,
                `ARC_STEP_G_SCAN+`ARC_SCAN_UP,
                `ARC_STEP_G_SCAN+`ARC_SCAN_DOWN,
                `ARC_STEP_P_SCAN+`ARC_SCAN_LEFT,
                `ARC_STEP_P_SCAN+`ARC_SCAN_RIGHT,
                `ARC_STEP_P_SCAN+`ARC_SCAN_UP,
                `ARC_STEP_P_SCAN+`ARC_SCAN_DOWN: begin
          flags <= {query_open, flags[3:1]};
          if (phase[1:0] == `ARC_LAST_NEIGHBOR)
            phase <= phase[2] ? `ARC_STEP_P_CHOOSE : `ARC_STEP_G_CHOOSE;
          else phase <= phase + 1'b1;
        end
        `ARC_STEP_G_CHOOSE: begin
          ghost_dir <= ghost_turn;
          phase <= `ARC_STEP_G_STEP;
        end
        `ARC_STEP_G_STEP: begin
          if (ghost_dir == `ARC_DIR_LEFT || ghost_dir == `ARC_DIR_RIGHT) a <= alu_result;
          else if (ghost_dir == `ARC_DIR_UP || ghost_dir == `ARC_DIR_DOWN) b <= alu_result;
          phase <= aligned ? `ARC_STEP_P_SCAN : `ARC_STEP_P_STEP;
        end
        `ARC_STEP_P_CHOOSE: begin
          if (player_move) direction <= wanted_open ? wanted : `ARC_DIR_STOP;
          phase <= `ARC_STEP_P_STEP;
        end
        `ARC_STEP_P_STEP: begin
          // Stop even between cells, retaining heading so a later
          // held request can reach the next safe turning boundary.
          if (player_move && |buttons[3:0]) begin
            if (direction == `ARC_DIR_LEFT || direction == `ARC_DIR_RIGHT) x <= alu_result;
            else if (direction == `ARC_DIR_UP || direction == `ARC_DIR_DOWN) y <= alu_result;
          end
          phase <= `ARC_STEP_FINISH;
        end
        default: phase <= `ARC_STEP_IDLE;
      endcase
    end
  end
endmodule
`default_nettype wire
