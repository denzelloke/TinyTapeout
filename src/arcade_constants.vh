// SPDX-License-Identifier: Apache-2.0
`ifndef ARCADE_CONSTANTS_VH
`define ARCADE_CONSTANTS_VH

// Session states, lives and engine microsteps
`define ARC_STATE_SERVE              2'd0
`define ARC_STATE_PLAY               2'd1
`define ARC_STATE_OVER               2'd2
`define ARC_STATE_WON                2'd3
`define ARC_DIR_STOP                 3'd0
`define ARC_DIR_LEFT                 3'd1
`define ARC_DIR_RIGHT                3'd2
`define ARC_DIR_UP                   3'd3
`define ARC_DIR_DOWN                 3'd4
`define ARC_STEP_IDLE                5'd0
`define ARC_STEP_PLAYER_CHECK        5'd1
`define ARC_STEP_CPU_CHECK           5'd2
`define ARC_STEP_PLAYER_STEP         5'd3
`define ARC_STEP_CPU_STEP            5'd4
`define ARC_STEP_SERVE_BALL          5'd5
`define ARC_STEP_BALL_X              5'd6
`define ARC_STEP_BRICK_CHECK         5'd7
`define ARC_STEP_BALL_Y              5'd8
`define ARC_STEP_G_SCAN              5'd16
`define ARC_STEP_P_SCAN              5'd20
`define ARC_STEP_G_CHOOSE            5'd24
`define ARC_STEP_P_CHOOSE            5'd25
`define ARC_STEP_G_STEP              5'd26
`define ARC_STEP_P_STEP              5'd27
`define ARC_STEP_FINISH              5'd31
`define ARC_START_LIVES              3

// VGA raster timing (physical pixels and lines)
`define ARC_VGA_H_LAST               799
`define ARC_VGA_V_LAST               524
`define ARC_VGA_H_ACTIVE             640
`define ARC_VGA_V_ACTIVE             480
`define ARC_VGA_H_SYNC_START         656
`define ARC_VGA_H_SYNC_END           752
`define ARC_VGA_V_SYNC_START         490
`define ARC_VGA_V_SYNC_END           492
`define ARC_VGA_IDLE                 8'h88
`define ARC_VGA_OUTPUT_ENABLE        8'hff

// Board inputs and gamepad report
`define ARC_PIN_MODE_HIGH            7
`define ARC_PIN_MODE_LOW             3
`define ARC_SNES_UP                  7
`define ARC_SNES_DOWN                6
`define ARC_SNES_START               8
`define ARC_SNES_A                   3
`define ARC_SNES_RIGHT               4
`define ARC_SNES_LEFT                5
`define ARC_INPUT_LEFT               0
`define ARC_INPUT_RIGHT              1
`define ARC_INPUT_LAUNCH             2
`define ARC_INPUT_LATCH              3
`define ARC_INPUT_CLOCK              4
`define ARC_INPUT_DATA               5
`define ARC_PAD_LEFT                 0
`define ARC_PAD_RIGHT                1
`define ARC_PAD_FIRE                 2
`define ARC_PAD_DOWN                 3
`define ARC_PAD_UP                   4
`define ARC_PAD_DISCONNECTED         12'hfff
`define ARC_PAD_TIMEOUT_COUNT        62

// ALU source codes select one of the four shared position registers.
`define ARC_ALU_X                    2'd0
`define ARC_ALU_Y                    2'd1
`define ARC_ALU_A                    2'd2
`define ARC_SCAN_GROUP               2'b10
`define ARC_LAST_NEIGHBOR            2'd3
`define ARC_PELLET_COLUMN_PATTERN    2'b01

// Paddle and maze movement (engine grid units)
`define ARC_SERVE_Y                  6'd54
`define ARC_BALL_START_X             6'd32
`define ARC_PADDLE_START_X           6'd28
`define ARC_CPU_START_X              6'd24
`define ARC_GHOST_START_Y            6'd40
`define ARC_GHOST_START_X            6'd56
`define ARC_PAC_START                6'd4
`define ARC_PADDLE_MAX_X             6'd56
`define ARC_BALL_MAX_X               63
`define ARC_TOP_BOUNCE_Y             6
`define ARC_BOTTOM_LOSS_Y            59
`define ARC_TOP_LOSS_Y               1
`define ARC_BRICK_FIRST_Y            8
`define ARC_BRICK_END_Y              16
`define ARC_DELTA_MINUS_ONE          6'h3f
`define ARC_DELTA_MINUS_CELL         6'h3c
`define ARC_DELTA_PLUS_ONE           6'd1
`define ARC_DELTA_PLUS_CELL          6'd4
`define ARC_SERVE_X_OFFSET           6'd4
`define ARC_BITMAP_SIZE              16
`define ARC_TELEPORT_LOWER_LEFT      4'd12
`define ARC_TELEPORT_UPPER_RIGHT     4'd3

// Maze wall rows (bit 0 is the left column)
`define ARC_MAZE_SOLID               16'hffff
`define ARC_MAZE_SIDES               16'h8001
`define ARC_MAZE_LONG_BAR            16'h8ff1
`define ARC_MAZE_CENTER              16'h8101
`define ARC_MAZE_LEFT_CENTER         16'h8171
`define ARC_MAZE_TWO_BARS            16'h8e71

// Renderer geometry (logical pixels unless a bin is named)
`define ARC_FIELD_LEFT               8'd32
`define ARC_FIELD_END                288
`define ARC_LIVES_Y_BIN              3
`define ARC_LIVES_X_BIN              1
`define ARC_BANNER_X_BIN             3'd2
`define ARC_BANNER_Y_BIN             5'd15
`define ARC_MAZE_TOP                 16
`define ARC_MAZE_END_Y               208
`define ARC_DOT_FIRST                7
`define ARC_DOT_LAST                 8
`define ARC_POWER_FIRST              5
`define ARC_POWER_LAST               10
`define ARC_CHAR_FIRST               4
`define ARC_CHAR_LAST                11
`define ARC_FIELD_X_CELL_OFFSET      2
`define ARC_MAZE_Y_CELL_OFFSET       1
`define ARC_BRICKS_TOP               32
`define ARC_BRICKS_END               64
`define ARC_BORDER_LEFT              30
`define ARC_BORDER_RIGHT             289
`define ARC_BORDER_TOP               24
`define ARC_PLAYER_Y_BIN             55
`define ARC_CPU_Y_BIN                5

// RGB222 palette
`define ARC_RGB_BLUE                 6'b00_00_11
`define ARC_RGB_CYAN                 6'b00_11_11
`define ARC_RGB_YELLOW               6'b11_11_00
`define ARC_RGB_RED                  6'b11_00_00
`define ARC_RGB_WHITE                6'b11_11_11
`define ARC_RGB_GREEN                6'b00_11_00
`define ARC_RGB_BLACK                6'b00_00_00
`define ARC_RGB_GRAY                 6'b01_01_01
`define ARC_RGB_MAGENTA              6'b11_00_11
`define ARC_RGB_BRICK_BLUE           6'b00_10_11
`define ARC_RGB_BRICK_PINK           6'b11_00_01

// Maze layout (cell coordinates)
`define ARC_MAZE_COL_0               0
`define ARC_MAZE_COL_15              15
`define ARC_MAZE_COL_4               4
`define ARC_MAZE_COL_11              11
`define ARC_MAZE_COL_8               8
`define ARC_MAZE_COL_6               6
`define ARC_MAZE_COL_9               9
`define ARC_MAZE_ROW_0               0
`define ARC_MAZE_ROW_11              11
`define ARC_MAZE_ROW_2               2
`define ARC_MAZE_ROW_10              10
`define ARC_MAZE_ROW_3               3
`define ARC_MAZE_ROW_4               4
`define ARC_MAZE_ROW_8               8
`define ARC_MAZE_ROW_9               9
`define ARC_MAZE_ROW_1               1
`define ARC_MAZE_ROW_5               5
`define ARC_MAZE_ROW_6               6
`define ARC_MAZE_ROW_7               7

// Frame controls and collision flags packed into shared registers
`define ARC_BTN_LEFT                 0
`define ARC_BTN_RIGHT                1
`define ARC_BTN_UP                   2
`define ARC_BTN_DOWN                 3
`define ARC_BTN_LAUNCH               4
`define ARC_PLAYER_HIT               0
`define ARC_PLAYER_REBOUND           1
`define ARC_CPU_HIT                  2
`define ARC_CPU_REBOUND              3
`define ARC_BRICK_HIT                5
`define ARC_LAST_LIFE                1

// ALU scan phases visit the four neighbors in order
`define ARC_SCAN_LEFT                0
`define ARC_SCAN_RIGHT               1
`define ARC_SCAN_UP                  2
`define ARC_SCAN_DOWN                3

`endif
