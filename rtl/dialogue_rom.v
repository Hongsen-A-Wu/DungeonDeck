module dialogue_rom(dialogue_id, page, char_index, ascii_code);

    input wire [1:0] dialogue_id; // Choose which NPC
    input wire [1:0] page; // Choose which dialogue
    input wire [5:0] char_index; // 35 char in one diagloge
    output reg [7:0] ascii_code; // Return which letter to use

    reg [143:0] line1, line2;

    always @(*) begin

        // Set the dialogue
        case ({dialogue_id, page})

            // Old man
            4'b0100: begin
                line1 = "OLD MAN: WELCOME! ";
                line2 = "PLEASE REST HERE. ";
            end

            4'b0101: begin
                line1 = "DUNGEON IS EAST.  ";
                line2 = "BEWARE THE GOBLIN!";
            end

            // Scholar
            4'b1000: begin
                line1 = "SCHOLAR: HELLO!   ";
                line2 = "I STUDY OLD MAPS. ";
            end

            4'b1001: begin
                line1 = "SEEK THE DUNGEON. ";
                line2 = "WATCH FOR GOBLINS.";
            end

            // Goblin
            4'b1100: begin
                line1 = "GOBLIN: WHO GOES? ";
                line2 = "WHO DARES ENTER?  ";
            end

            4'b1101: begin
                line1 = "THIS CAVE IS MINE!";
                line2 = "PREPARE TO FIGHT! ";
            end

            default: begin
                line1 = "                  ";
                line2 = "                  ";
            end

        endcase

        // Select the character
        ascii_code = " ";

        if (char_index < 6'd18) begin
            ascii_code = line1[143 - char_index*8 -: 8];
        end

        // Sub line 1's index
        else if (char_index < 6'd36) begin
            ascii_code = line2[143 - (char_index - 6'd18)*8 -: 8];
        end
    end
endmodule
