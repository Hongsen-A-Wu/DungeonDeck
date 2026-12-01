// VGA print: 160x120, 20x15 tiles, 8x8 pixels per tile.
// 9-bit RGB: 3 bits per colour channel.

module printer(
    input wire clk,
    input wire resetn,
    input wire [2:0] scene,
    input wire scene_ready,
    input wire [4:0] player_x,
    input wire [4:0] player_y,
    input wire [1:0] move_dir,

    // Dialogue input
    input wire dialogue_active,
    input wire [1:0] dialogue_id,
    input wire [1:0] dialogue_page,

    output reg [7:0] draw_x,
    output reg [6:0] draw_y,
    output reg [8:0] draw_color,
    output wire draw_write
);

    localparam [2:0] TOWN    = 3'd0;
    localparam [2:0] HOUSE1  = 3'd1;
    localparam [2:0] HOUSE2  = 3'd2;
    localparam [2:0] DUNGEON = 3'd3;
    localparam [2:0] BATTLE  = 3'd4;
    localparam [2:0] VICTORY = 3'd5;
    localparam [2:0] DEFEAT  = 3'd6;
    localparam [2:0] START   = 3'd7;

    // Color format: {RRR, GGG, BBB}.
    localparam [8:0] BLACK   = 9'b000_000_000;
    localparam [8:0] BLUE    = 9'b000_000_111;
    localparam [8:0] GREEN   = 9'b000_111_000;
    localparam [8:0] CYAN    = 9'b000_111_111;
    localparam [8:0] RED     = 9'b111_000_000;
    localparam [8:0] MAGENTA = 9'b111_000_111;
    localparam [8:0] YELLOW  = 9'b111_111_000;
    localparam [8:0] WHITE   = 9'b111_111_111;

    // Hold game data constant during one complete redraw.
    reg [2:0] draw_scene;
    reg [4:0] draw_player_x;
    reg [4:0] draw_player_y;

    // Memory of background.
    (* ram_init_file = "../data/start.mif" *)
    reg [8:0] start_rom [0:19199];

    (* ram_init_file = "../data/town.mif" *)
    reg [8:0] town_rom [0:19199];

    (* ram_init_file = "../data/house1.mif" *)
    reg [8:0] house1_rom [0:19199];

    (* ram_init_file = "../data/house2.mif" *)
    reg [8:0] house2_rom [0:19199];

    (* ram_init_file = "../data/dungeon.mif" *)
    reg [8:0] dungeon_rom [0:19199];

    // Next pixel coordinates.
    reg [7:0] next_x;
    reg [6:0] next_y;

    reg [8:0] start_pixel, town_pixel;
    reg [8:0] house1_pixel, house2_pixel, dungeon_pixel;

    always @(*) begin
        if (draw_x == 8'd159)
            next_x = 8'd0;
        else
            next_x = draw_x + 8'd1;
    end

    always @(*) begin
        if (draw_x == 8'd159) begin
            if (draw_y == 7'd119)
                next_y = 7'd0;
            else
                next_y = draw_y + 7'd1;
        end
        else begin
            next_y = draw_y;
        end
    end

    // Background pixel address.
    wire [14:0] pixel_addr;

    assign pixel_addr = !resetn ? 15'd0 :
                        next_y * 15'd160 + next_x;

    // Player sprite memory.
    (* ram_init_file = "../data/player.mif" *)
    reg [9:0] player_rom [0:255];

    reg [9:0] player_pixel;
    reg player_in_bounds;

    // Prefetch the first pixel using the next frame's
    // scene and position.
    wire capture_frame;
    wire [2:0] sprite_scene;
    wire [4:0] sprite_tile_x;
    wire [4:0] sprite_tile_y;
    wire small_sprite;

    assign capture_frame = (draw_x == 8'd159) &&
                           (draw_y == 7'd119) &&
                           scene_ready;

    assign sprite_scene = capture_frame ? scene : draw_scene;

    assign sprite_tile_x = capture_frame ? player_x :
                                           draw_player_x;

    assign sprite_tile_y = capture_frame ? player_y :
                                           draw_player_y;

    assign small_sprite = (sprite_scene == TOWN);

    // Town: draw one 8x8 tile.
    wire town_hit;

    assign town_hit = (next_x[7:3] == sprite_tile_x) &&
                      ({1'b0, next_y[6:3]} == sprite_tile_y);

    // House and Dungeon: draw 16x16 sprite,
    // centered and aligned to the tile bottom.
    wire [8:0] dx16;
    wire [8:0] dy16;
    wire large_hit;

    assign dx16 = {1'b0, next_x} + 9'd4 -
                  {1'b0, sprite_tile_x, 3'b000};

    assign dy16 = {2'b00, next_y} + 9'd8 -
                  {1'b0, sprite_tile_y, 3'b000};

    assign large_hit = (dx16 < 9'd16) &&
                       (dy16 < 9'd16);

    // Divide the 16x16 offsets by two to read
    // the original 8x8 sprite.
    wire [2:0] rom_x;
    wire [2:0] rom_y;
    wire [7:0] player_addr;

    assign rom_x = small_sprite ? next_x[2:0] :
                                  dx16[3:1];

    assign rom_y = small_sprite ? next_y[2:0] :
                                  dy16[3:1];

    assign player_addr = {move_dir, rom_y, rom_x};

    // Read player sprite.
    always @(posedge clk) begin
        player_pixel <= player_rom[player_addr];
    end

    always @(posedge clk or negedge resetn) begin
        if (!resetn)
            player_in_bounds <= 1'b0;
        else
            player_in_bounds <= small_sprite ? town_hit :
                                               large_hit;
    end

    // Read background pixel.
    always @(posedge clk) begin
        start_pixel   <= start_rom[pixel_addr];
        town_pixel    <= town_rom[pixel_addr];
        house1_pixel  <= house1_rom[pixel_addr];
        house2_pixel  <= house2_rom[pixel_addr];
        dungeon_pixel <= dungeon_rom[pixel_addr];
    end

    // Current tile position.
    wire [4:0] tile_x;
    wire [4:0] tile_y;
    wire exploration_scene;

    assign tile_x = draw_x[7:3];
    assign tile_y = {1'b0, draw_y[6:3]};

    assign exploration_scene = (draw_scene == TOWN) ||
                               (draw_scene == HOUSE1) ||
                               (draw_scene == HOUSE2) ||
                               (draw_scene == DUNGEON);

    // Dialogue overlay.
    wire overlay_valid;
    wire [8:0] overlay_color;

    text_printer u_text_printer (
        .dialogue_active(dialogue_active),
        .dialogue_id(dialogue_id),
        .dialogue_page(dialogue_page),
        .pixel_x(draw_x),
        .pixel_y(draw_y),
        .overlay_valid(overlay_valid),
        .overlay_color(overlay_color)
    );

    // VGA write enable.
    assign draw_write = resetn;

    // Update the current pixel coordinates.
    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            draw_scene <= START;
            draw_player_x <= 5'd0;
            draw_player_y <= 5'd0;

            draw_x <= 8'd0;
            draw_y <= 7'd0;
        end

        else if (draw_x == 8'd159) begin
            draw_x <= 8'd0;

            if (draw_y == 7'd119) begin
                draw_y <= 7'd0;

                if (scene_ready) begin
                    draw_scene <= scene;
                    draw_player_x <= player_x;
                    draw_player_y <= player_y;
                end
            end
            else begin
                draw_y <= draw_y + 7'd1;
            end
        end

        else begin
            draw_x <= draw_x + 8'd1;
        end
    end

    // Choose final pixel color.
    always @(*) begin

        // Layer 1: Background.
        case (draw_scene)
            START:   draw_color = start_pixel;
            TOWN:    draw_color = town_pixel;
            HOUSE1:  draw_color = house1_pixel;
            HOUSE2:  draw_color = house2_pixel;
            DUNGEON: draw_color = dungeon_pixel;

            // Battle placeholder.
            BATTLE: begin
                draw_color = BLACK;

                if (draw_y >= 7'd48 && draw_y < 7'd72) begin
                    if (draw_x >= 8'd24 && draw_x < 8'd48)
                        draw_color = WHITE;

                    else if (draw_x >= 8'd112 &&
                             draw_x < 8'd136)
                        draw_color = RED;
                end
            end

            VICTORY: draw_color = GREEN;
            DEFEAT:  draw_color = RED;
            default: draw_color = MAGENTA;
        endcase

        // Layer 2: Player sprite.
        if (exploration_scene &&
            player_in_bounds &&
            player_pixel[9]) begin

            draw_color = player_pixel[8:0];
        end

        // Layer 3: Dialogue box and text.
        if (exploration_scene && overlay_valid) begin
            draw_color = overlay_color;
        end
    end

endmodule
