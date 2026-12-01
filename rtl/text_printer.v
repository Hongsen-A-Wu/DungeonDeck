module text_printer (
    dialogue_active, dialogue_id, dialogue_page,
    pixel_x, pixel_y, overlay_valid, overlay_color
);

    input wire dialogue_active; // Input signal
    input wire [1:0] dialogue_id, dialogue_page; // from dialogue_rom
    input wire [7:0] pixel_x; // from top.v
    input wire [6:0] pixel_y;

    output wire overlay_valid; // Chech if in the box
    output reg [8:0] overlay_color; // Box background color

    localparam [8:0] BLUE     = 9'b000_000_010;
    localparam [8:0] YELLOW   = 9'b111_111_000;
    localparam [8:0] WHITE = 9'b111_111_111;

    wire inside_box;
    wire on_line1, on_line2;
    wire [4:0] column;
    wire [5:0] char_index;
    wire [2:0] glyph_col, glyph_row; // 8*8
    wire [7:0] ascii_code;
    wire glyph_pixel;

    // Dialogue box(Coordinate checked by in lab test)
    assign inside_box = (pixel_x >= 8'd3 && pixel_x <= 8'd156) &&
                        (pixel_y >= 7'd76 && pixel_y <= 7'd116);

    assign overlay_valid = dialogue_active && inside_box;

    // Two lines of text(Coordinate checked by in lab test)
    assign on_line1 = (pixel_x >= 8'd8 && pixel_x < 8'd152) &&
                      (pixel_y >= 7'd84 && pixel_y < 7'd91);

    assign on_line2 = (pixel_x >= 8'd8 && pixel_x < 8'd152) &&
                      (pixel_y >= 7'd100 && pixel_y < 7'd107);

    // Character position, from 8 to 0
    assign column = (pixel_x - 8'd8) / 8'd8;

    assign char_index = on_line2 ? (6'd18 + {1'b0, column}) :
                                    {1'b0, column};

    assign glyph_col = pixel_x[2:0];

    assign glyph_row = on_line2 ? (pixel_y - 7'd100) :
                                  (pixel_y - 7'd84);

    // Choose character(ASCII)
    dialogue_rom u_rom (
        .dialogue_id(dialogue_id),
        .page(dialogue_page),
        .char_index(char_index),
        .ascii_code(ascii_code)
    );

    // Get Charater(CHAR)
    font u_font (
        .ascii_code(ascii_code),
        .pixel_col(glyph_col),
        .pixel_row(glyph_row),
        .pixel_on(glyph_pixel)
    );

    // Choose pixel color
    always @(*) begin
        overlay_color = BLUE;

        if (pixel_x == 8'd3 || pixel_x == 8'd156 ||
            pixel_y == 7'd76 || pixel_y == 7'd116)
            overlay_color = YELLOW;
        else if ((on_line1 || on_line2) && glyph_pixel)
            overlay_color = WHITE;
    end
endmodule
