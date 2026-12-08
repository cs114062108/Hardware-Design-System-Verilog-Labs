// 114062108 杜時羽

module ALU (
    input  wire       clk,
    input  wire       rst,
    input  wire [2:0] op_code,
    input  wire [7:0] operand_A,
    input  wire [7:0] operand_B,
    output reg  [7:0] y
);
    localparam ADD = 3'b000;
    localparam SUB = 3'b001;
    localparam AND = 3'b010;
    localparam OR  = 3'b011;

	// TODO
	logic signed [7:0] sA;
	logic signed [7:0] sB;
	assign sA = operand_A;
	assign sB = operand_B;

	logic signed [8:0] raw_sA_add_sB;
	logic signed [8:0] raw_sA_sub_sB;
	assign raw_sA_add_sB = sA + sB;
	assign raw_sA_sub_sB = sA - sB;

	logic signed [7:0] sA_add_sB;
	logic signed [7:0] sA_sub_sB;
	always_comb begin
		if (raw_sA_add_sB > 127) begin
			sA_add_sB = -128 + (raw_sA_add_sB - 127 - 1);
		end else if (raw_sA_add_sB < -128) begin
			sA_add_sB = 127 - ((-128) - raw_sA_add_sB - 1);
		end else begin
			sA_add_sB = sA + sB;
		end
		
		if (raw_sA_sub_sB > 127) begin
			sA_sub_sB = -128 + (raw_sA_sub_sB - 127 - 1);
		end else if (raw_sA_sub_sB < -128) begin
			sA_sub_sB = 127 - ((-128) - raw_sA_sub_sB - 1);
		end else begin
			sA_sub_sB = sA - sB;
		end
	end

	logic [7:0] A_and_B;
	logic [7:0] A_or_B;
	assign A_and_B = operand_A & operand_B;
	assign A_or_B = operand_A | operand_B;

	logic [7:0] next_y;

	always_comb begin
		case (op_code)
			ADD: next_y = sA_add_sB;
			SUB: next_y = sA_sub_sB;
			AND: next_y = A_and_B;
			OR:  next_y = A_or_B;
			default: next_y = 8'd0;
		endcase
	end

	always_ff @(posedge clk or posedge rst) begin
		if (rst) begin
			y <= 8'd0;
		end else begin
			y <= next_y;
		end
	end

endmodule
