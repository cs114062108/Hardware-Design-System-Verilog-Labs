// 114062108 杜時羽

module Controller (
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] operand,
    input  wire       operand_en,
    input  wire [2:0] operator,
    input  wire       operator_en,
    output wire       ready,
    output reg  [7:0] answer
);

    // op code
    localparam ADD = 3'b000;
    localparam SUB = 3'b001;
    localparam AND = 3'b010;
    localparam OR = 3'b011;
    localparam EQUAL = 3'b100;

    // Stack.sv: operand stack
    reg opnd_pop, opnd_push;
    reg  [7:0] opnd_push_data;
    wire [7:0] opnd_o_top;
    wire opnd_empty, opnd_full;

    Stack opnd_stack (
        .clk  (clk),
        .rst  (rst),
        .pop  (opnd_pop),
        .push (opnd_push),
        .data (opnd_push_data),
        .top  (opnd_o_top),
        .empty(opnd_empty),
        .full (opnd_full)
    );

    // Stack.sv: operator stack
    reg optr_pop, optr_push;
    reg  [7:0] optr_push_data;
    wire [7:0] optr_o_top;
    wire optr_empty, optr_full;

    Stack optr_stack (
        .clk  (clk),
        .rst  (rst),
        .pop  (optr_pop),
        .push (optr_push),
        .data (optr_push_data),
        .top  (optr_o_top),
        .empty(optr_empty),
        .full (optr_full)
    );

    // usefull stuff
    reg [2:0] pending_op;  // operator token currently being resolved (or EQUAL)
    reg [2:0] applying_op;  // operator latched for the current ALU application
    reg [7:0] latched_operand;

    // ALU.sv
    reg [7:0] alu_a, alu_b;

    wire [7:0] alu_y;

    ALU alu (
        .clk       (clk),
        .rst       (rst),
        .op_code   (applying_op),
        .operand_A (alu_a),
        .operand_B (alu_b),
        .y         (alu_y)
    );

    // prec(AND) = 2'd3 ...
    function automatic [1:0] prec(input [2:0] op);
        case (op)
            AND:      prec = 2'd3;
            OR:       prec = 2'd2;
            ADD, SUB: prec = 2'd1;
            default:  prec = 2'd0;
        endcase
    endfunction

    // state
    localparam WAIT_INPUT = 4'd0;
    localparam PUSH_OPERAND = 4'd1;
    localparam RESOLVE = 4'd2;
    localparam POP_B = 4'd3;
    localparam POP_A = 4'd4;
    localparam ALU_APPLY = 4'd5;
    localparam PUSH_RESULT = 4'd6;
    localparam PUSH_OPERATOR = 4'd7;
    localparam OUTPUT = 4'd8;

    reg [3:0] state;
    assign ready = (state == WAIT_INPUT);

    /* TODO */
    wire pop_apply_needed = 1'b0;

    // FSM
    // TODO: stack operation
    always @(*) begin
        opnd_pop       = 1'b0;
        opnd_push      = 1'b0;
        opnd_push_data = 8'b0;
        optr_pop       = 1'b0;
        optr_push      = 1'b0;
        optr_push_data = 8'b0;

        case (state)
            PUSH_OPERAND: begin
		        // TODO
                opnd_pop       = 1'b0;
                opnd_push      = 1'b0;
                opnd_push_data = 8'b0;
                optr_pop       = 1'b0;
                optr_push      = 1'b0;
                optr_push_data = 8'b0;
            end
            
            RESOLVE: begin
		        // TODO
                opnd_pop       = 1'b0;
                opnd_push      = 1'b0;
                opnd_push_data = 8'b0;
                optr_pop       = 1'b0;
                optr_push      = 1'b0;
                optr_push_data = 8'b0;
            end

            POP_B:  begin
		        // TODO
                opnd_pop       = 1'b0;
                opnd_push      = 1'b0;
                opnd_push_data = 8'b0;
                optr_pop       = 1'b0;
                optr_push      = 1'b0;
                optr_push_data = 8'b0;
	        end
            
            POP_A:  begin
		        // TODO
                opnd_pop       = 1'b0;
                opnd_push      = 1'b0;
                opnd_push_data = 8'b0;
                optr_pop       = 1'b0;
                optr_push      = 1'b0;
                optr_push_data = 8'b0;
	        end

            PUSH_RESULT: begin
		        // TODO
                opnd_pop       = 1'b0;
                opnd_push      = 1'b0;
                opnd_push_data = 8'b0;
                optr_pop       = 1'b0;
                optr_push      = 1'b0;
                optr_push_data = 8'b0;
            end
            
            PUSH_OPERATOR: begin
		        // TODO
                opnd_pop       = 1'b0;
                opnd_push      = 1'b0;
                opnd_push_data = 8'b0;
                optr_pop       = 1'b0;
                optr_push      = 1'b0;
                optr_push_data = 8'b0;
            end
            default:  ;
        endcase
    end

    // TODO: state transition and alu action
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state           <= WAIT_INPUT;
            pending_op      <= 3'b0;
            applying_op     <= 3'b0;
            latched_operand <= 8'b0;
            alu_a           <= 8'b0;
            alu_b           <= 8'b0;
            answer          <= 8'b0;
        end else begin
            case (state)
                WAIT_INPUT: begin
                    if (operand_en) begin
                        latched_operand <= operand;
                        state           <= PUSH_OPERAND;
                    end else if (operator_en) begin
                        pending_op <= operator;
                        state      <= RESOLVE;
                    end
                end

                PUSH_OPERAND: begin
		            state <= WAIT_INPUT;
		        end

                RESOLVE: begin
                    if (pop_apply_needed) begin
                        applying_op <= optr_o_top;
                        state <= POP_B;
                    end else if (pending_op == EQUAL) begin
                        state <= OUTPUT;
                    end else begin
                        state <= PUSH_OPERATOR;
                    end
                end

                POP_B: begin
                    alu_b <= opnd_o_top;
                    state <= POP_A;
                end

                POP_A: begin
                    alu_a <= opnd_o_top;
                    state <= ALU_APPLY;
                end

                ALU_APPLY: begin
                    state <= PUSH_RESULT;
                end

                PUSH_RESULT: begin
                    state <= RESOLVE;
                end

                PUSH_OPERATOR: begin
                    state <= WAIT_INPUT;
                end

                OUTPUT: begin
                    /* TODO */
                    answer     <= 8'd0;
                    state      <= WAIT_INPUT;
                end

                default: state <= WAIT_INPUT;
            endcase
        end
    end

endmodule
