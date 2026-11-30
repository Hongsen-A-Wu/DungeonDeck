module dialogue_controller (
    clock, resetn, start_allowed, start_dialogue_id,
    confirm_pulse, back_pulse, dialogue_active,
    dialogue_id, dialogue_page, dialogue_finished_pulse
);

    input wire clock, resetn;
    input wire start_allowed;
    input wire [1:0] start_dialogue_id;
    input wire confirm_pulse, back_pulse;

    output reg dialogue_active;
    output reg [1:0] dialogue_id, dialogue_page;
    output reg dialogue_finished_pulse;

    localparam [1:0] LAST_PAGE = 2'd1;

    always @(posedge clock or negedge resetn) begin
        if (!resetn) begin
            dialogue_active <= 1'b0;
            dialogue_id <= 2'd0;
            dialogue_page <= 2'd0;
            dialogue_finished_pulse <= 1'b0;
        end
        else begin
            dialogue_finished_pulse <= 1'b0;

            // During dialogue
            if (dialogue_active) begin
                if (back_pulse) begin
                    dialogue_active <= 1'b0;
                end
                else if (confirm_pulse) begin
                    if (dialogue_page == LAST_PAGE) begin
                        dialogue_active <= 1'b0;
                        dialogue_finished_pulse <= 1'b1;
                    end
                    else begin
                        dialogue_page <= dialogue_page + 2'd1;
                    end
                end
            end

            // Start dialogue
            else if (start_allowed && confirm_pulse &&
                     start_dialogue_id != 2'd0) begin
                dialogue_active <= 1'b1;
                dialogue_id <= start_dialogue_id;
                dialogue_page <= 2'd0;
            end
        end
    end
endmodule