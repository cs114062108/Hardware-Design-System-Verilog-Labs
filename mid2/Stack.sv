// 114062108 杜時羽

module Stack (
	input  wire       clk,
	input  wire       rst,
	input  wire       pop,
	input  wire       push,
	input  wire [7:0] data,
	output reg  [7:0] top,
	output reg        empty,
	output reg        full
);

	reg [7:0] datas [0:31];

	// TODO
	logic [4:0] ptr, next_ptr;

	assign empty = (ptr == 5'd0);
	assign full = (ptr == 5'd31);

	logic valid_push, valid_pop;
	assign valid_push = push && !full;
	assign valid_pop = pop && !empty;

	always_comb begin
		if (valid_pop) begin
			next_ptr = ptr - 1;
		end else if (valid_push) begin
			next_ptr = ptr + 1;
		end else begin
			next_ptr = ptr;
		end
	end

	logic next_empty, next_full;
	assign next_empty = (next_ptr == 5'd0);
	assign next_full = (next_ptr == 5'd31);

	always_ff @(posedge clk or posedge rst) begin
		if (rst) begin
			ptr <= 5'd0;
			top <= 8'd0;
			for (int i = 0; i < 32; i++) begin
				datas[i] <= 8'd0;
			end
		end else begin
			if (valid_pop) begin
				// Current top before pop: datas[ptr-1]
				// Next top after pop if will not be empty: datas[next_ptr-1]
				if (!next_empty) begin
					top <= datas[next_ptr-1];
				end else begin
					top <= 8'd0;
				end
			end else if (valid_push) begin
				// Insert at ptr, then move ptr
				datas[ptr] <= data;
				top <= data;
			end
			ptr <= next_ptr;
		end
	end

endmodule
