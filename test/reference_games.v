// SPDX-License-Identifier: Apache-2.0
// Independent parallel behavioral models, used only for simulation.
// Positions here use rendering pixels; the DUT uses four-pixel grid units.
// Shared life counter and serve/play/game-over/win state machine.
module reference_session (
    input wire clk, rst_n, ena, frame, launch, lost, won,
    output reg [1:0] lives, state,
    output wire restart
);
    localparam SERVE=2'd0, PLAY=2'd1, OVER=2'd2, WON=2'd3;
    assign restart = state[1] && launch;
    always @(posedge clk) begin
        if (!rst_n) begin lives <= 3; state <= SERVE; end
        else if (ena && frame) begin
            case (state)
                SERVE: if (launch) state <= PLAY;
                PLAY: begin
                    if (won) state <= WON;
                    else if (lost) begin
                        lives <= lives - 1'b1;
                        state <= lives == 1 ? OVER : SERVE;
                    end
                end
                default: if (launch) begin lives <= 3; state <= SERVE; end
            endcase
        end
    end
endmodule

module reference_pacman_game (
    input wire clk, rst_n, ena, frame, left, right, up, down, launch,
    input wire [1:0] state,
    input wire restart,
    output reg [7:0] pac_x, pac_y, ghost_x, ghost_y,
    output reg [2:0] pac_dir,
    output reg [7:0] score,
    output wire lost,
    output reg [15:0] pellets,
    output wire won,
    input wire [2:0] difficulty
);
    localparam SERVE=2'd0, PLAY=2'd1;
    localparam STOP=3'd0, LEFT=3'd1, RIGHT=3'd2, UP=3'd3, DOWN=3'd4;
    wire [2:0] wanted = left ? LEFT : right ? RIGHT : up ? UP : down ? DOWN : STOP;
    wire power_eaten = state == PLAY &&
        ((cell_x == 1 && cell_y == 7 && pellets[12]) ||
         (cell_x == 13 && cell_y == 1 && pellets[3]));
    integer frames;
    wire player_step = difficulty==0 ? frames%4==3 : frames%2==1;
    wire ghost_step = difficulty==1 ? frames%8==7 :
                      difficulty==2 ? frames%4==3 :
                      difficulty==3 ? frames%2==1 : difficulty==4;
    always @(posedge clk) begin
        if(!rst_n) frames<=0;
        else if(ena && frame) frames<=state==PLAY ? frames+1 : 0;
    end
    reg [2:0] ghost_dir;

    function maze_wall;
        input [3:0] cx, cy;
        begin
            // Decode wall runs directly rather than indexing a row bitmap.
            // This shortens the cell -> legal direction -> position path.
            maze_wall = cx == 0 || cx == 15 || cy == 0 || cy >= 11 ||
                ((cy == 2 || cy == 10) && cx >= 4 && cx <= 11) ||
                ((cy == 3 || cy == 4 || cy == 8 || cy == 9) && cx == 8) ||
                ((cy == 4 || cy == 6 || cy == 8) && cx >= 4 && cx <= 6) ||
                (cy == 6 && cx >= 9 && cx <= 11);
        end
    endfunction

    wire [3:0] cell_x = pac_x[7:4];
    wire [3:0] cell_y = pac_y[7:4];
    wire aligned = pac_x[3:0] == 0 && pac_y[3:0] == 0;
    wire open_left = !maze_wall(cell_x - 1'b1, cell_y);
    wire open_right = !maze_wall(cell_x + 1'b1, cell_y);
    wire open_up = !maze_wall(cell_x, cell_y - 1'b1);
    wire open_down = !maze_wall(cell_x, cell_y + 1'b1);
    wire wanted_open = wanted == LEFT ? open_left :
                       wanted == RIGHT ? open_right :
                       wanted == UP ? open_up :
                       wanted == DOWN ? open_down : 1'b0;
    wire [2:0] move_dir = aligned ? (wanted_open ? wanted : STOP) : pac_dir;
    wire [7:0] next_x = move_dir == LEFT ? pac_x - 4 :
                        move_dir == RIGHT ? pac_x + 4 : pac_x;
    wire [7:0] next_y = move_dir == UP ? pac_y - 4 :
                        move_dir == DOWN ? pac_y + 4 : pac_y;
    wire [3:0] ghost_cell_x = ghost_x[7:4];
    wire [3:0] ghost_cell_y = ghost_y[7:4];
    wire ghost_aligned = ghost_x[3:0] == 0 && ghost_y[3:0] == 0;
    wire ghost_open_left = !maze_wall(ghost_cell_x - 1'b1, ghost_cell_y);
    wire ghost_open_right = !maze_wall(ghost_cell_x + 1'b1, ghost_cell_y);
    wire ghost_open_up = !maze_wall(ghost_cell_x, ghost_cell_y - 1'b1);
    wire ghost_open_down = !maze_wall(ghost_cell_x, ghost_cell_y + 1'b1);
    wire forward_left = ghost_open_left && ghost_dir != RIGHT;
    wire forward_right = ghost_open_right && ghost_dir != LEFT;
    wire forward_up = ghost_open_up && ghost_dir != DOWN;
    wire forward_down = ghost_open_down && ghost_dir != UP;
    wire can_advance = (forward_left || forward_right || forward_up || forward_down);
    wire choose_left = can_advance ? forward_left : ghost_open_left;
    wire choose_right = can_advance ? forward_right : ghost_open_right;
    wire choose_up = can_advance ? forward_up : ghost_open_up;
    wire choose_down = can_advance ? forward_down : ghost_open_down;
    wire [2:0] ghost_turn =
        (ghost_cell_x > cell_x) && choose_left ? LEFT :
        (ghost_cell_x < cell_x) && choose_right ? RIGHT :
        (ghost_cell_y > cell_y) && choose_up ? UP :
        (ghost_cell_y < cell_y) && choose_down ? DOWN :
        choose_left ? LEFT : choose_right ? RIGHT :
        choose_up ? UP : choose_down ? DOWN : STOP;
    wire [2:0] ghost_move_dir = ghost_aligned ? ghost_turn : ghost_dir;
    wire [7:0] ghost_next_x = ghost_move_dir == LEFT ? ghost_x - 4 :
                              ghost_move_dir == RIGHT ? ghost_x + 4 : ghost_x;
    wire [7:0] ghost_next_y = ghost_move_dir == UP ? ghost_y - 4 :
                              ghost_move_dir == DOWN ? ghost_y + 4 : ghost_y;
    wire contact = pac_x[7:4] == ghost_x[7:4] && pac_y[7:4] == ghost_y[7:4];
    assign lost = contact && !power_eaten;

    assign won = pellets == 0;
    // Independent score specification: count missing food bits, no BCD counter.
    integer food;
    always @* begin
        score=0;
        for(food=0;food<16;food=food+1) if(!pellets[food]) score=score+1;
    end
    integer pellet_number;
    always @(posedge clk) begin
        if (!rst_n) pellets <= 16'hffff;
        else if (ena && frame) begin
            if (restart) pellets <= 16'hffff;
            else if (state == PLAY) begin
                for (pellet_number=0;pellet_number<16;pellet_number=pellet_number+1)
                    if (cell_x == 1 + 4*(pellet_number%4) &&
                        cell_y == (1 + 2*(pellet_number/4))) pellets[pellet_number] <= 0;
            end
        end
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            pac_x <= 16; pac_y <= 16; ghost_x <= 224; ghost_y <= 160;
            pac_dir <= RIGHT;
            ghost_dir <= LEFT;

        end else if (ena && frame) begin
            case (state)
                SERVE: begin
                    // Respawn on the launch edge, outside the collision path.
                    if (launch) begin
                        pac_x <= 16; pac_y <= 16; ghost_x <= 224; ghost_y <= 160;
                        pac_dir <= RIGHT;
                        ghost_dir <= LEFT;
                    end
                end
                PLAY: begin
                    if(player_step) pac_dir <= move_dir;
                    if (player_step && (left || right || up || down)) begin
                        pac_x <= next_x; pac_y <= next_y;
                    end
                    if (power_eaten) begin
                        ghost_x <= 224; ghost_y <= 160; ghost_dir <= LEFT;
                    end else if (ghost_step) begin
                    ghost_x <= ghost_next_x; ghost_y <= ghost_next_y;
                    if (ghost_aligned) ghost_dir <= ghost_turn;

                    end
                end
                default: begin
                    if (restart) begin
                        pac_x <= 16; pac_y <= 16; ghost_x <= 224; ghost_y <= 160;
                        pac_dir <= RIGHT;
                        ghost_dir <= LEFT;

                    end
                end
            endcase
        end
    end
endmodule
