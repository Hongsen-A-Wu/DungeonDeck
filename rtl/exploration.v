// Tile coordinates, NOT VGA pixels. Map is 20 columns by 15 rows.
// move_dir: 00 up, 01 down, 10 left, 11 right.

module exploration (clock,resetn,scene,move_pulse,move_dir,player_x,player_y);

    input wire clock; // CLOCK_50
    input wire resetn;
    input wire [2:0] scene; // output from game_fsm.v
    input wire move_pulse; // Qualified movement request from game_top
    input wire [1:0] move_dir;
    output reg [4:0] player_x;
    output reg [4:0] player_y;

    localparam [2:0] TOWN    = 3'd0;
    localparam [2:0] HOUSE1  = 3'd1;
    localparam [2:0] HOUSE2  = 3'd2;
    localparam [2:0] DUNGEON = 3'd3;
    localparam [2:0] BATTLE  = 3'd4;
    localparam [2:0] START   = 3'd7;


    // Entry positions in tile coordinates.
    localparam [4:0] TOWN_START_X = 5'd11;
    localparam [4:0] TOWN_START_Y = 5'd7;

    localparam [4:0] HOUSE1_START_X = 5'd10;
    localparam [4:0] HOUSE1_START_Y = 5'd14;

    localparam [4:0] HOUSE2_START_X = 5'd10;
    localparam [4:0] HOUSE2_START_Y = 5'd14;

    localparam [4:0] DUNGEON_START_X = 5'd10;
    localparam [4:0] DUNGEON_START_Y = 5'd14;

    localparam [4:0] MAX_X   = 5'd19;
    localparam [4:0] MAX_Y   = 5'd14;

    // Town map, one bit per 8x8 tile. Leftmost digit is x=0.
    // 1 blocks entry. 0 permits walking, including the two doorways.
    function town_blocked;
        input [4:0] x;
        input [4:0] y;
        reg [0:19] row_bits;
        begin
            case (y)
                5'd0: row_bits = 20'b1111_1000_0111_1111_1110;
                5'd1: row_bits = 20'b1111_0101_1111_1111_1000;
                5'd2: row_bits = 20'b1111_1111_1100_1111_0000;
                5'd3: row_bits = 20'b1111_1110_1100_1111_0000;
                5'd4: row_bits = 20'b1111_1111_0000_0000_0000;
                5'd5: row_bits = 20'b1111_0110_0000_0000_0000;
                5'd6: row_bits = 20'b1100_0000_0000_0000_0000;
                5'd7: row_bits = 20'b1000_0000_0000_0000_0000;
                5'd8: row_bits = 20'b1000_0000_0000_0000_0000;
                5'd9: row_bits = 20'b1011_1110_0111_0000_0000;
                5'd10: row_bits = 20'b1011_1111_0111_1111_0000;
                5'd11: row_bits = 20'b0111_1111_0111_1111_0000;
                5'd12: row_bits = 20'b1111_0110_0011_1111_0011;
                5'd13: row_bits = 20'b1100_0000_0000_1110_0111;
                5'd14: row_bits = 20'b1111_0111_1111_1001_1111;
                default: row_bits = {20{1'b1}};
            endcase
            town_blocked = (x > MAX_X) ? 1'b1 : row_bits[x];
        end
    endfunction

    reg [4:0] target_x, target_y;
    always @(*) begin
        target_x = player_x;
        target_y = player_y;
        case (move_dir)
            2'b00: if (player_y > 0)     target_y = player_y - 5'd1;
            2'b01: if (player_y < MAX_Y) target_y = player_y + 5'd1;
            2'b10: if (player_x > 0)     target_x = player_x - 5'd1;
            2'b11: if (player_x < MAX_X) target_x = player_x + 5'd1;
        endcase
    end

    reg [2:0] previous_scene;

    // Position to restore when returning to town.
    reg [4:0] town_return_x;
    reg [4:0] town_return_y;

    // Position to restore when returning from battle.
    reg [4:0] dungeon_return_x;
    reg [4:0] dungeon_return_y;

    always @(posedge clock or negedge resetn) begin
        if (!resetn) begin
            player_x <= TOWN_START_X;

            player_y <= TOWN_START_Y;
            previous_scene <= START;

            town_return_x <= TOWN_START_X;
            town_return_y <= TOWN_START_Y;

            dungeon_return_x <= DUNGEON_START_X;
            dungeon_return_y <= DUNGEON_START_Y;

        end else begin
            previous_scene <= scene; // Read current scene
            // scene changes before move.
            if (scene != previous_scene) begin

                // Save the location in the scene being left.
                if (previous_scene == TOWN) begin
                    town_return_x <= player_x;
                    town_return_y <= player_y;
                end

                if (previous_scene == DUNGEON) begin
                    dungeon_return_x <= player_x;
                    dungeon_return_y <= player_y;
                end
                case (scene)
                    TOWN: begin
                        player_x <= town_return_x;
                        player_y <= town_return_y;
                    end

                    HOUSE1: begin
                        player_x <= HOUSE1_START_X;
                        player_y <= HOUSE1_START_Y;
                    end

                    HOUSE2: begin
                        player_x <= HOUSE2_START_X;
                        player_y <= HOUSE2_START_Y;
                    end
                    DUNGEON: begin
                        if (previous_scene == BATTLE) begin
                            player_x <= dungeon_return_x;
                            player_y <= dungeon_return_y;
                        end else begin
                            player_x <= DUNGEON_START_X;
                            player_y <= DUNGEON_START_Y;
                        end
                    end
                endcase
            end else if (move_pulse) begin
                // Movement is enabled only in exploration scenes.
                case (scene)
                    TOWN, HOUSE1, HOUSE2, DUNGEON: begin
                        if (scene != TOWN || !town_blocked(target_x, target_y)) begin
                            player_x <= target_x;
                            player_y <= target_y;
                        end
                    end
                    default: begin
                    end
                endcase
            end
        end
    end

endmodule
