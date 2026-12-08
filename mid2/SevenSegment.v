module SevenSegment(
  output reg [6:0] display,
  output reg [3:0] digit,
  input wire [15:0] nums,
  input wire rst,
  input wire clk
);

reg [15:0] refresh_count;
reg [1:0] scan_index;
reg [3:0] pending_digit;
reg       blank_pending;
reg [15:0] frame_nums;

function automatic [6:0] encode(input [3:0] value);
  begin
    case (value)
      4'd0  : encode = 7'b1000000;
      4'd1  : encode = 7'b1111001;
      4'd2  : encode = 7'b0100100;
      4'd3  : encode = 7'b0110000;
      4'd4  : encode = 7'b0011001;
      4'd5  : encode = 7'b0010010;
      4'd6  : encode = 7'b0000010;
      4'd7  : encode = 7'b1111000;
      4'd8  : encode = 7'b0000000;
      4'd9  : encode = 7'b0010000;
      4'd10 : encode = 7'b0001000; // A (AND)
      4'd11 : encode = 7'b1000110; // (
      4'd12 : encode = 7'b0001100; // P (plus)
      4'd13 : encode = 7'b1110001; // )
      4'd15 : encode = 7'b0111111; // minus
      default: encode = 7'b1111111; // blank
    endcase
  end
endfunction

// All state remains in the 100 MHz clock domain.  At each refresh boundary,
// first disable every anode and load the next segment pattern.  One system
// clock later the selected anode is enabled, preventing cross-digit ghosting.
always @(posedge clk or posedge rst) begin
  if (rst) begin
    refresh_count <= 16'b0;
    scan_index    <= 2'b0;
    pending_digit <= 4'b1110;
    blank_pending <= 1'b0;
    frame_nums    <= 16'b0;
    display       <= 7'b1111111;
    digit         <= 4'b1111;
  end else if (blank_pending) begin
    digit         <= pending_digit;
    blank_pending <= 1'b0;
  end else if (refresh_count == 16'hFFFF) begin
    refresh_count <= 16'b0;
    digit         <= 4'b1111;
    blank_pending <= 1'b1;
    case (scan_index)
      2'd0: begin
        frame_nums <= nums;
        display <= encode(nums[3:0]);
        pending_digit <= 4'b1110;
      end
      2'd1: begin display <= encode(frame_nums[7:4]);   pending_digit <= 4'b1101; end
      2'd2: begin display <= encode(frame_nums[11:8]);  pending_digit <= 4'b1011; end
      default: begin display <= encode(frame_nums[15:12]); pending_digit <= 4'b0111; end
    endcase
    scan_index <= scan_index + 1'b1;
  end else begin
    refresh_count <= refresh_count + 1'b1;
  end
end

endmodule
