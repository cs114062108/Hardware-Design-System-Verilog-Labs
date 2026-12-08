// Part A: ALU testbench. Reads part_A_testcase.dat (made by gen_testcase.py).
// 10 testcases, 30 points:
//   ADD / SUB and 8-bit two's-complement wraparound : 12
//   AND / OR                                       : 12
//   Registered output and reset behavior           : 6
// Only failing testcases are printed, then the final score.
// Override the pattern file with +DAT=<path>.

module ALU_tb;

    reg        clk;
    reg        rst;
    reg  [2:0] op_code;
    reg  [7:0] operand_A;
    reg  [7:0] operand_B;
    wire [7:0] y;

    ALU dut (
        .clk      (clk),
        .rst      (rst),
        .op_code  (op_code),
        .operand_A(operand_A),
        .operand_B(operand_B),
        .y        (y)
    );

    always #5 clk = ~clk;

    string cat_name[0:2] = '{"ADD / SUB and wraparound",
                             "AND / OR",
                             "Registered output and reset"};
    int cat_got[0:2] = '{0, 0, 0};
    int cat_max[0:2] = '{0, 0, 0};
    int score = 0, total = 0;

    // current testcase
    int    cid, cat, pts;
    string desc;
    bit    pass;
    string log;     // failure details for the current testcase

    function automatic string op_name(input [2:0] op);
        case (op)
            3'b000:  op_name = "ADD";
            3'b001:  op_name = "SUB";
            3'b010:  op_name = "AND";
            3'b011:  op_name = "OR";
            default: op_name = "UNDEFINED";
        endcase
    endfunction

    function automatic string v8(input [7:0] v);
        v8 = $sformatf("8'h%02h (%0d)", v, $signed(v));
    endfunction

    function automatic string pad(input string s, input int w);
        pad = s;
        while (pad.len() < w) pad = {pad, " "};
    endfunction

    function automatic string trim(input string s);
        int b = 0, e = s.len() - 1;
        while (b <= e && (s[b] == " " || s[b] == "\t")) b++;
        while (e >= b && (s[e] == " " || s[e] == "\n" || s[e] == "\r" || s[e] == "\t")) e--;
        trim = (b > e) ? "" : s.substr(b, e);
    endfunction

    task automatic fail(input string msg);
        pass = 1'b0;
        log  = {log, "!!   ", msg, "\n"};
    endtask

    task automatic apply(input [2:0] op, input [7:0] a, input [7:0] b);
        @(negedge clk);
        op_code   = op;
        operand_A = a;
        operand_B = b;
        log = {log, $sformatf("!!   inputs   : op_code=3'b%03b (%s) operand_A=%s operand_B=%s\n",
                              op, op_name(op), v8(a), v8(b))};
    endtask

    task automatic check_y(input [7:0] exp, input string when);
        if (y !== exp)
            fail($sformatf("%s: y=%s, expected %s", when, v8(y), v8(exp)));
    endtask

    int fd, n;
    string kw, line;
    int op;
    reg [7:0] a, b, exp, y_old;

    initial begin
        string fname = "part_A_testcase.dat";
        $timeformat(-9, 0, " ns", 0);
        void'($value$plusargs("DAT=%s", fname));

        clk = 1'b0;
        rst = 1'b1;
        op_code = 3'b000;
        operand_A = 8'h00;
        operand_B = 8'h00;
        @(negedge clk);
        rst = 1'b0;

        fd = $fopen(fname, "r");
        if (fd == 0) begin
            $display("");
            $display("!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!");
            $display("!! [ERROR] cannot open %s", fname);
            $display("!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!");
            $finish;
        end

        while ($fscanf(fd, "%s", kw) == 1) begin
            if (kw == "case") begin
                n = $fscanf(fd, "%d %d %d", cid, cat, pts);
                n = $fgets(line, fd);
                desc = trim(line);
                pass = 1'b1;
                log  = "";
            end else if (kw == "calc" || kw == "hold" || kw == "arst") begin
                n = $fscanf(fd, "%d %h %h %h", op, a, b, exp);
                if (kw == "hold") begin
                    // inputs change on negedge; y must not follow until posedge
                    y_old = y;
                    apply(op[2:0], a, b);
                    #2;
                    check_y(y_old, "before posedge (y must hold)");
                end else begin
                    apply(op[2:0], a, b);
                end
                @(posedge clk);
                #1;
                check_y(exp, "after posedge");
                if (kw == "arst") begin
                    #2;
                    rst = 1'b1;
                    #1;
                    check_y(8'h00, "rst raised mid-cycle, no clock edge");
                    @(negedge clk);
                    rst = 1'b0;
                end
            end else if (kw == "end") begin
                total        += pts;
                cat_max[cat] += pts;
                if (pass) begin
                    score        += pts;
                    cat_got[cat] += pts;
                end else begin
                    $display("");
                    $display("!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!");
                    $display("!! [ERROR] testcase %0d (%0d pts, %s)", cid, pts, cat_name[cat]);
                    $display("!!   %s", desc);
                    $write("%s", log);
                    $display("!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!");
                end
            end
        end
        $fclose(fd);

        $display("");
        $display("############################################################");
        $display("##  Part A: ALU");
        for (int i = 0; i < 3; i++)
            $display("##    %s : %0d/%0d", pad(cat_name[i], 30), cat_got[i], cat_max[i]);
        $display("##");
        $display("##  final score: %0d/%0d", score, total);
        $display("##  simulation time: %0t", $time);
        $display("############################################################");
        $display("");
        $finish;
    end

endmodule
