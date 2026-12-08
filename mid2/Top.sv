// 114062108 杜時羽

module Top (
    input  wire        clk,
    input  wire        rst,
    inout  wire        PS2_CLK,
    inout  wire        PS2_DATA,
    output wire [ 6:0] display,
    output wire [ 3:0] digit,
    output wire [15:0] led
);

    // keyboard
    wire [511:0] key_down;
    wire [  8:0] last_change;
    wire         been_ready;

    KeyboardDecoder key_de (
        .key_down   (key_down),
        .last_change(last_change),
        .key_valid  (been_ready),
        .PS2_DATA   (PS2_DATA),
        .PS2_CLK    (PS2_CLK),
        .rst        (rst),
        .clk        (clk)
    );

    localparam [8:0] KEY_PLUS = 9'b0_0111_1001;
    localparam [8:0] KEY_MINUS = 9'b0_0111_1011;
    localparam [8:0] KEY_AND = 9'b0_0001_1100;  // 'A'
    localparam [8:0] KEY_OR = 9'b0_0100_0100;  // 'O'
    localparam [8:0] KEY_ENTER = 9'b1_0101_1010;

    // some usefull stuff
    localparam OP_ADD = 3'b000, OP_SUB = 3'b001, OP_AND = 3'b010,
               OP_OR = 3'b011, OP_EQUAL = 3'b100;

    localparam ACT_NONE = 2'd0, ACT_DIGIT = 2'd1, ACT_OP = 2'd2,
               ACT_EQUAL = 2'd3;

    reg [1:0] action_type;
    reg [3:0] action_digit;
    reg [2:0] action_op;

    always @(*) begin
        action_type  = ACT_NONE;
        action_digit = 4'd0;
        action_op    = 3'd0;
        case (last_change)
            9'b0_0111_0000: begin
                action_type  = ACT_DIGIT;
                action_digit = 4'd0;
            end  // numpad 0
            9'b0_0110_1001: begin
                action_type  = ACT_DIGIT;
                action_digit = 4'd1;
            end  // numpad 1
            9'b0_0111_0010: begin
                action_type  = ACT_DIGIT;
                action_digit = 4'd2;
            end  // numpad 2
            9'b0_0111_1010: begin
                action_type  = ACT_DIGIT;
                action_digit = 4'd3;
            end  // numpad 3
            9'b0_0110_1011: begin
                action_type  = ACT_DIGIT;
                action_digit = 4'd4;
            end  // numpad 4
            9'b0_0111_0011: begin
                action_type  = ACT_DIGIT;
                action_digit = 4'd5;
            end  // numpad 5
            9'b0_0111_0100: begin
                action_type  = ACT_DIGIT;
                action_digit = 4'd6;
            end  // numpad 6
            9'b0_0110_1100: begin
                action_type  = ACT_DIGIT;
                action_digit = 4'd7;
            end  // numpad 7
            9'b0_0111_0101: begin
                action_type  = ACT_DIGIT;
                action_digit = 4'd8;
            end  // numpad 8
            9'b0_0111_1101: begin
                action_type  = ACT_DIGIT;
                action_digit = 4'd9;
            end  // numpad 9
            KEY_PLUS: begin
                action_type = ACT_OP;
                action_op   = OP_ADD;
            end
            KEY_MINUS: begin
                action_type = ACT_OP;
                action_op   = OP_SUB;
            end
            KEY_AND: begin
                action_type = ACT_OP;
                action_op   = OP_AND;
            end
            KEY_OR: begin
                action_type = ACT_OP;
                action_op   = OP_OR;
            end
            KEY_ENTER: action_type = ACT_EQUAL;
            default: ;
        endcase
    end

    // input bcd to bin
    reg [11:0] input_bcd;
    wire [11:0] next_bcd = {input_bcd[7:0], action_digit};
    wire [7:0] input_bin;

    BCDToBin u_bcd2bin_live (
        .bcd(input_bcd),
        .bin(input_bin)
    );

    // output bin to bcd
    reg [7:0] output_bin;

    wire [7:0] output_bits = output_bin;
    wire       output_is_neg = output_bits[7];
    wire [7:0] output_magnitude = output_is_neg ? (~output_bits + 8'd1) : output_bits;
    wire [11:0] output_bcd;

    BinToBCD output_bin2bcd (
        .bin(output_magnitude),
        .bcd(output_bcd)
    );

    // Controller.sv
    wire ctrl_ready;
	reg  ctrl_rst;
    wire [7:0] ctrl_answer;

    wire ctrl_operand_en;
    wire ctrl_operator_en;
    wire [2:0] ctrl_operator;

    Controller ctrl (
        .clk        (clk),
        .rst        (ctrl_rst),
        .operand    (input_bin),
        .operand_en (ctrl_operand_en),
        .operator   (ctrl_operator),
        .operator_en(ctrl_operator_en),
        .ready      (ctrl_ready),
        .answer     (ctrl_answer)
    );

    // FSM
    localparam IDLE = 3'd0, SEND_OPERAND = 3'd1, SEND_OPERATOR = 3'd2,
               SEND_EQUAL = 3'd3, WAIT_ANSWER = 3'd4,
               ENTER_OPERAND = 3'd5, ENTER_OPERATOR = 3'd6, FINISH = 3'd7;
    reg [2:0] state;
    reg operator_selected;
    reg [2:0] pending_op;
    assign led[2:0] = state;

    reg [11:0] display_bcd;

    always @(*) begin
		display_bcd = 12'd0;
        case (state)

			// TODO
			
            default: ;
        endcase
    end

    always @(posedge clk or posedge rst) begin

		ctrl_rst <= (state == IDLE) ? 1'b1 : rst;

        if (rst) begin
            state             <= IDLE;
            operator_selected <= 1'b0;
            pending_op        <= 3'b0;
            input_bcd         <= 12'b0;
            output_bin        <= 8'd0;
			ctrl_rst          <= 1'b1;
        end else begin
            case (state)
                IDLE: begin
                  if (been_ready && key_down[last_change]) begin
                      if (action_type == ACT_DIGIT) begin
                          input_bcd <= next_bcd;
                          state <= ENTER_OPERAND;
                      end
                  end
				end

				// TODO

                default: ;
            endcase
        end
    end

    // SevenSegment.v
    localparam [3:0] DISP_OR = 4'd0, DISP_AND = 4'd10, DISP_PLUS = 4'd12,
		     DISP_BLANK = 4'd14, DISP_MINUS = 4'd15;

    /* TODO */
    wire [15:0] nums = 16'd0;

    SevenSegment seven_seg (
        .display(display),
        .digit  (digit),
        .nums   (nums),
        .rst    (rst),
        .clk    (clk)
    );

endmodule

module BinToBCD (
    input  wire [7:0] bin,
    output reg  [11:0] bcd
);
    always @(*) begin
        bcd[11:8] = bin / 100;
        bcd[7:4]  = (bin % 100) / 10;
        bcd[3:0]  = (bin % 10);
    end
endmodule

module BCDToBin (
    input  wire [11:0] bcd,
    output reg  [7:0] bin
);
    always @(*) begin
	    bin = bcd[11:8] * 100 + bcd[7:4] * 10 + bcd[3:0];
    end
endmodule
