// SPDX-License-Identifier: Apache-2.0
`default_nettype none
`ifndef ARCADE_CONSTANTS_VH
`include "arcade_constants.vh"
`endif

// One position bank and one 6-bit movement ALU serve all three games.
// A frame request starts a bounded sequence during vertical blanking. The
// session controller commits lives/state only when done is asserted.
module arcade_engine (
    input wire clk, rst_n, ena, frame,
    input wire left, right, up, down, launch, pong_mode, pacman_mode,
    input wire [1:0] state,
    output reg [5:0] x, y, a, b,
    output reg [15:0] bricks,
    output reg [2:0] direction,
    output reg lost, won,
    output wire done, launch_saved,
    output reg motion_phase
);
    // Binary encoding avoids a flip-flop per microstep.
    (* fsm_encoding = "none" *) reg [4:0] phase;
    reg alu_ready;
    // IDLE toggles this on PLAY frames. Pacman uses the old value there;
    // CPU_STEP uses the new value later in the same update.
    // motion_phase also strobes ball visibility; no extra frame counter.
    reg [4:0] buttons;
    // Maze: {down,up,right,left}; paddles: {CPU direction,CPU hit,
    // player direction,player hit}. These uses never overlap.
    reg [3:0] flags;
    reg [5:0] brick_probe;
    // Same physical bits: brick collision probe or ghost direction in [5:3].
    // Requests come only from this frame; released directions are not queued.
    wire [2:0] wanted = buttons[`ARC_BTN_LEFT] ? `ARC_DIR_LEFT : buttons[`ARC_BTN_RIGHT] ? `ARC_DIR_RIGHT :
                        buttons[`ARC_BTN_UP] ? `ARC_DIR_UP : buttons[`ARC_BTN_DOWN] ? `ARC_DIR_DOWN : `ARC_DIR_STOP;
    wire [2:0] ghost_dir = brick_probe[5:3];
    assign done = phase == `ARC_STEP_FINISH && alu_ready;
    assign launch_saved = buttons[`ARC_BTN_LAUNCH];
    wire [5:0] serve_y = `ARC_SERVE_Y;
    wire aligned = x[1:0] == 0 && y[1:0] == 0;
    wire ghost_aligned = a[1:0] == 0 && b[1:0] == 0;
    wire side = direction[0] ? x >= `ARC_BALL_MAX_X : x == 0;

    // Exactly one gameplay wall decoder. Four neighbors of each character
    // are queried on consecutive clocks; the visible maze map is unchanged.
    function maze_wall;
        input [3:0] cx, cy;
        begin
            maze_wall = cx == `ARC_MAZE_COL_0 || cx == `ARC_MAZE_COL_15 || cy == `ARC_MAZE_ROW_0 || cy >= `ARC_MAZE_ROW_11 ||
                ((cy == `ARC_MAZE_ROW_2 || cy == `ARC_MAZE_ROW_10) && cx >= `ARC_MAZE_COL_4 && cx <= `ARC_MAZE_COL_11) ||
                ((cy == `ARC_MAZE_ROW_3 || cy == `ARC_MAZE_ROW_4 || cy == `ARC_MAZE_ROW_8 || cy == `ARC_MAZE_ROW_9) && cx == `ARC_MAZE_COL_8) ||
                ((cy == `ARC_MAZE_ROW_4 || cy == `ARC_TOP_BOUNCE_Y || cy == `ARC_MAZE_ROW_8) && cx >= `ARC_MAZE_COL_4 && cx <= `ARC_MAZE_COL_6) ||
                (cy == `ARC_TOP_BOUNCE_Y && cx >= `ARC_MAZE_COL_9 && cx <= `ARC_MAZE_COL_11);
        end
    endfunction
    wire scanning = phase[4:3] == `ARC_SCAN_GROUP;
    wire [5:0] probe_x = phase[2] ? x : a;
    wire [5:0] probe_y = phase[2] ? y : b;
    reg [1:0] source_select;
    wire [5:0] alu_a = source_select[1] ? (source_select[0] ? b : a) :
                                           (source_select[0] ? y : x);
    reg [5:0] alu_b;
    reg subtract;
    wire [5:0] alu_value = alu_a + (alu_b ^ {6{subtract}}) + {5'b0, subtract};
    // Each microstep computes, then consumes the result on the next clock.
    // This separates operand selection/addition from collision/map decoding.
    reg [5:0] alu_result;
    always @(posedge clk) alu_result <= alu_value;
    always @* begin
        source_select = `ARC_ALU_X; alu_b = 0; subtract = 0;
        case (phase)
            `ARC_STEP_PLAYER_CHECK: begin source_select=`ARC_ALU_X; alu_b=a; subtract=1; end
            `ARC_STEP_PLAYER_STEP: begin source_select=`ARC_ALU_A; alu_b=buttons[`ARC_BTN_LEFT] ? `ARC_DELTA_MINUS_ONE : `ARC_DELTA_PLUS_ONE; end
            `ARC_STEP_SERVE_BALL: begin source_select=`ARC_ALU_A; alu_b=`ARC_SERVE_X_OFFSET; end
            `ARC_STEP_BALL_X: begin source_select=`ARC_ALU_X; alu_b=direction[0] ? `ARC_DELTA_PLUS_ONE : `ARC_DELTA_MINUS_ONE; end
            `ARC_STEP_BRICK_CHECK: begin source_select=`ARC_ALU_Y; alu_b=direction[1] ? `ARC_DELTA_PLUS_ONE : `ARC_DELTA_MINUS_ONE; end
            `ARC_STEP_BALL_Y: begin source_select=`ARC_ALU_Y; alu_b=direction[1] ? `ARC_DELTA_PLUS_ONE : `ARC_DELTA_MINUS_ONE; end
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
    wire [3:0] query_x = phase[1] ? probe_x[5:2] : alu_result[5:2];
    wire [3:0] query_y = phase[1] ? alu_result[5:2] : probe_y[5:2];
    wire query_open = !maze_wall(query_x, query_y);
    wire [3:0] brick_index = {alu_result[2], x[5:3]};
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

    // Explicit per-brick next-state logic avoids a variable-index write mux.
    // Reset/restart restores the bank; only an unmasked brick collision clears
    // its selected bit. Paddle and top-wall collisions retain their priority.
    wire brick_reset = phase == `ARC_STEP_IDLE && frame && state[1] && launch;
    // Base 16: columns 1,5,9,13 at rows 1,3,5,7.
    // The same bank stores bricks or pellets, never both simultaneously.
    wire pellet_cell = !y[5] && y[2] &&
        x[3:2] == `ARC_PELLET_COLUMN_PATTERN;
    wire [3:0] pellet_index = {y[4:3],x[5:4]};
    wire pellet_clear = pacman_mode && phase == `ARC_STEP_IDLE && frame && state == `ARC_STATE_PLAY && pellet_cell;
    // Large teleport pellets: lower-left (index 12), upper-right (index 3).
    wire power_eaten = pellet_clear &&
        ((bricks[`ARC_TELEPORT_LOWER_LEFT] && pellet_index == `ARC_TELEPORT_LOWER_LEFT) || (bricks[`ARC_TELEPORT_UPPER_RIGHT] && pellet_index == `ARC_TELEPORT_UPPER_RIGHT));
    wire ghost_contact = x[5:2] == a[5:2] && y[5:2] == b[5:2];
    wire [3:0] clear_index = pacman_mode ? pellet_index : brick_probe[3:0];
    wire brick_clear = phase == `ARC_STEP_BALL_Y && alu_ready && !pong_mode && brick_probe[`ARC_BRICK_HIT] &&
                       !(!direction[1] && y <= `ARC_TOP_BOUNCE_Y) && !flags[`ARC_PLAYER_HIT];
    genvar bi;
    generate for (bi=0; bi<`ARC_BITMAP_SIZE; bi=bi+1) begin: brick_storage
        always @(posedge clk) begin
            if (!rst_n) bricks[bi] <= 1'b1;
            else bricks[bi] <= (ena && brick_reset) ||
                (bricks[bi] && !(ena && (brick_clear || pellet_clear) && clear_index == bi));
        end
    end endgenerate

    always @(posedge clk) begin
        if (!rst_n) begin
            phase <= `ARC_STEP_IDLE; buttons <= 0; flags <= 0; brick_probe <= {`ARC_DIR_LEFT, `ARC_DIR_STOP};
            alu_ready <= 0; motion_phase <= 0;
            x <= pacman_mode ? `ARC_PAC_START : `ARC_BALL_START_X;
            y <= pacman_mode ? `ARC_PAC_START : serve_y;
            a <= pacman_mode ? `ARC_GHOST_START_X : `ARC_PADDLE_START_X;
            b <= pacman_mode ? `ARC_GHOST_START_Y : (pong_mode ? `ARC_CPU_START_X : `ARC_PADDLE_START_X);
            direction <= pacman_mode ? `ARC_DIR_RIGHT : {1'b0, pong_mode, 1'b1};
            lost <= 0; won <= 0;
        end else if (ena) begin
            alu_ready <= phase == `ARC_STEP_IDLE ? 1'b0 : !alu_ready;
            if (phase == `ARC_STEP_IDLE || alu_ready) case (phase)
                `ARC_STEP_IDLE: if (frame) begin
                    buttons <= {launch, down, up, right, left};
                    if (state == `ARC_STATE_PLAY) motion_phase <= !motion_phase;
                    else motion_phase <= 0;
                    lost <= pacman_mode ? (ghost_contact && !power_eaten) :
                        (pong_mode ? (y >= `ARC_BOTTOM_LOSS_Y || y <= `ARC_TOP_LOSS_Y) : y >= `ARC_BOTTOM_LOSS_Y);
                    won <= !pong_mode && bricks == 0;
                    if (pacman_mode) begin
                        if ((state == `ARC_STATE_SERVE || state[1]) && launch) begin
                            x<=`ARC_PAC_START; y<=`ARC_PAC_START; a<=`ARC_GHOST_START_X; b<=`ARC_GHOST_START_Y;
                            direction<=`ARC_DIR_RIGHT; brick_probe[5:3] <=`ARC_DIR_LEFT;
                            phase<=`ARC_STEP_FINISH;
                        end else if (state == `ARC_STATE_PLAY) begin
                            if (power_eaten) begin
                                // Large pellet teleports the ghost; pickup wins over contact.
                                a<=`ARC_GHOST_START_X; b<=`ARC_GHOST_START_Y; brick_probe[5:3]<=`ARC_DIR_LEFT;
                                phase<=aligned ? `ARC_STEP_P_SCAN : `ARC_STEP_P_STEP;
                            end else begin
                                // Player steps every frame; ghost every other frame.
                                phase <= motion_phase ? (aligned ? `ARC_STEP_P_SCAN : `ARC_STEP_P_STEP) :
                                    (ghost_aligned ? `ARC_STEP_G_SCAN : `ARC_STEP_G_STEP);
                            end
                        end else phase <= `ARC_STEP_FINISH;
                    end else if (state[1] && launch) begin
                        x<=`ARC_BALL_START_X; y<=serve_y; a<=`ARC_PADDLE_START_X; b<=pong_mode ? `ARC_CPU_START_X : `ARC_PADDLE_START_X;
                        phase<=`ARC_STEP_FINISH;
                    end else phase<=`ARC_STEP_PLAYER_CHECK;
                end
                `ARC_STEP_PLAYER_CHECK: begin
                    flags[`ARC_PLAYER_HIT] <= direction[1] && y == serve_y && alu_result[5:3] == 0;
                    flags[`ARC_PLAYER_REBOUND] <= alu_result[2]; phase<=`ARC_STEP_CPU_CHECK;
                end
                `ARC_STEP_CPU_CHECK: begin
                    // The rendered CPU paddle occupies one whole 32-pixel bin.
                    flags[`ARC_CPU_HIT] <= !direction[1] && y == `ARC_TOP_BOUNCE_Y && x[5:3] == b[5:3];
                    // Alternate the rebound rule across CPU columns to break
                    // the default stationary-paddle rally; no extra state.
                    flags[`ARC_CPU_REBOUND] <= x[2] ^ x[3]; phase<=`ARC_STEP_PLAYER_STEP;
                end
                `ARC_STEP_PLAYER_STEP: begin
                    if (buttons[`ARC_BTN_LEFT] != buttons[`ARC_BTN_RIGHT])
                        a <= buttons[`ARC_BTN_LEFT] && a == 0 ? 6'd0 :
                             buttons[`ARC_BTN_RIGHT] && a >= `ARC_PADDLE_MAX_X ? `ARC_PADDLE_MAX_X : alu_result;
                    phase<=`ARC_STEP_CPU_STEP;
                end
                `ARC_STEP_CPU_STEP: begin
                    // Coarse tracking: snap to the ball's current 32-pixel
                    // column. Low bits stay zero, matching the drawn paddle.
                    if (pong_mode) b <= {x[5:3],3'b0};
                    if (state == `ARC_STATE_SERVE) phase<=`ARC_STEP_SERVE_BALL;
                    else if (state == `ARC_STATE_PLAY && !lost && !won && motion_phase) phase<=`ARC_STEP_BALL_X;
                    else phase<=`ARC_STEP_FINISH;
                end
                `ARC_STEP_SERVE_BALL: begin
                    x<=alu_result; y<=serve_y; direction<={1'b0,pong_mode,1'b1};
                    phase<=`ARC_STEP_FINISH;
                end
                `ARC_STEP_BALL_X: begin
                    if (side) direction[0]<=!direction[0]; else x<=alu_result;
                    phase<=`ARC_STEP_BRICK_CHECK;
                end
                `ARC_STEP_BRICK_CHECK: begin
                    brick_probe <= {alu_result >= `ARC_BRICK_FIRST_Y && alu_result < `ARC_BRICK_END_Y && bricks[brick_index], 1'b0, brick_index};
                    phase<=`ARC_STEP_BALL_Y;
                end
                `ARC_STEP_BALL_Y: begin
                    if (!pong_mode && !direction[1] && y <= `ARC_TOP_BOUNCE_Y) direction[1]<=1;
                    else if (flags[`ARC_PLAYER_HIT]) begin
                        y<=serve_y; direction[1:0]<={1'b0,flags[`ARC_PLAYER_REBOUND]};
                    end else if (pong_mode && flags[`ARC_CPU_HIT]) begin
                        y<=`ARC_TOP_BOUNCE_Y; direction[1:0]<={1'b1,flags[`ARC_CPU_REBOUND]};
                    end else if (!pong_mode && brick_probe[`ARC_BRICK_HIT]) begin
                        direction[1]<=!direction[1];
                    end else y<=alu_result;
                    phase<=`ARC_STEP_FINISH;
                end
                `ARC_STEP_G_SCAN+`ARC_SCAN_LEFT,
                `ARC_STEP_G_SCAN+`ARC_SCAN_RIGHT,
                `ARC_STEP_G_SCAN+`ARC_SCAN_UP,
                `ARC_STEP_G_SCAN+`ARC_SCAN_DOWN,
                `ARC_STEP_P_SCAN+`ARC_SCAN_LEFT,
                `ARC_STEP_P_SCAN+`ARC_SCAN_RIGHT,
                `ARC_STEP_P_SCAN+`ARC_SCAN_UP,
                `ARC_STEP_P_SCAN+`ARC_SCAN_DOWN: begin
                    flags <= {query_open,flags[3:1]};
                    if (phase[1:0] == `ARC_LAST_NEIGHBOR) phase <= phase[2] ? `ARC_STEP_P_CHOOSE : `ARC_STEP_G_CHOOSE;
                    else phase <= phase + 1'b1;
                end
                `ARC_STEP_G_CHOOSE: begin brick_probe[5:3] <=ghost_turn; phase<=`ARC_STEP_G_STEP; end
                `ARC_STEP_G_STEP: begin
                    if (ghost_dir==`ARC_DIR_LEFT || ghost_dir==`ARC_DIR_RIGHT) a<=alu_result;
                    else if (ghost_dir==`ARC_DIR_UP || ghost_dir==`ARC_DIR_DOWN) b<=alu_result;
                    phase<=aligned ? `ARC_STEP_P_SCAN : `ARC_STEP_P_STEP;
                end
                `ARC_STEP_P_CHOOSE: begin
                    direction <= wanted_open ? wanted : `ARC_DIR_STOP;
                    phase<=`ARC_STEP_P_STEP;
                end
                `ARC_STEP_P_STEP: begin
                    // Stop even between cells, retaining heading so a later
                    // held request can reach the next safe turning boundary.
                    if (|buttons[3:0]) begin
                        if (direction==`ARC_DIR_LEFT || direction==`ARC_DIR_RIGHT) x<=alu_result;
                        else if (direction==`ARC_DIR_UP || direction==`ARC_DIR_DOWN) y<=alu_result;
                    end
                    phase<=`ARC_STEP_FINISH;
                end
                default: phase<=`ARC_STEP_IDLE;
            endcase
        end
    end
endmodule
`default_nettype wire
