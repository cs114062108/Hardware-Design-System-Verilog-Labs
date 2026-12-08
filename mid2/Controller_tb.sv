// Part C: Controller testbench. Reads part_C_testcase.dat (made by gen_testcase.py).
// 10 testcases, 20 points:
//   reset         : 2
//   ADD/SUB/EQUAL : 8
//   AND/OR        : 10
// Only failing testcases are printed, then the final score.
// Set the simulation run time to 10000 ns. Override the pattern file with +DAT=<path>.

module Controller_tb;

    localparam int TIMEOUT_CYCLES = 100;

    reg        clk;
    reg        rst;
    reg  [7:0] operand;
    reg        operand_en;
    reg  [2:0] operator;
    reg        operator_en;
    wire       ready;
    wire [7:0] answer;

    Controller dut (
        .clk        (clk),
        .rst        (rst),
        .operand    (operand),
        .operand_en (operand_en),
        .operator   (operator),
        .operator_en(operator_en),
        .ready      (ready),
        .answer     (answer)
    );

    always #5 clk = ~clk;

    string cat_name[0:2] = '{"reset", "ADD/SUB/EQUAL", "AND/OR"};
    int cat_got[0:2] = '{0, 0, 0};
    int cat_max[0:2] = '{0, 0, 0};
    int score = 0, total = 0;

    // current testcase
    int    cid, cat, pts;
    string desc;
    bit    pass;
    bit    timed_out;
    string tokens;  // tokens sent since the last check
    string log;     // failure details (first failure only)

    function automatic string op_sym(input [2:0] op);
        case (op)
            3'b000:  op_sym = "+";
            3'b001:  op_sym = "-";
            3'b010:  op_sym = "AND";
            3'b011:  op_sym = "OR";
            3'b100:  op_sym = "=";
            default: op_sym = "?";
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

    task automatic add_tok(input string s);
        tokens = (tokens == "") ? s : {tokens, " ", s};
    endtask

    task automatic fail(input string got, input string expected);
        if (pass) begin
            pass = 1'b0;
            log  = {"!!   tokens   : ", tokens, "\n",
                    "!!   got      : ", got, "\n",
                    "!!   expected : ", expected, "\n"};
            if (timed_out)
                log = {log, $sformatf("!!   note: ready stayed Low for %0d cycles\n", TIMEOUT_CYCLES)};
        end
    endtask

    task automatic wait_ready();
        int cycles = 0;
        while (ready !== 1'b1 && cycles < TIMEOUT_CYCLES) begin
            @(posedge clk);
            #1;
            cycles++;
        end
        if (ready !== 1'b1) timed_out = 1'b1;
    endtask

    // Wait for ready, then present one token for one clock cycle.
    task automatic send(input bit is_operand, input [7:0] value);
        wait_ready();
        @(negedge clk);
        if (is_operand) begin
            operand    = value;
            operand_en = 1'b1;
        end else begin
            operator    = value[2:0];
            operator_en = 1'b1;
        end
        @(posedge clk);
        #1;
        operand_en  = 1'b0;
        operator_en = 1'b0;
    endtask

    int fd, n;
    string kw, line;
    reg [7:0] v;
    int op;

    initial begin
        string fname = "part_C_testcase.dat";
        $timeformat(-9, 0, " ns", 0);
        void'($value$plusargs("DAT=%s", fname));

        clk         = 1'b0;
        rst         = 1'b1;
        operand     = 8'h00;
        operand_en  = 1'b0;
        operator    = 3'b000;
        operator_en = 1'b0;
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
                desc      = trim(line);
                pass      = 1'b1;
                timed_out = 1'b0;
                tokens    = "";
                log       = "";
            end else if (kw == "rst") begin
                @(negedge clk);
                rst = 1'b1;
                @(negedge clk);
                rst = 1'b0;
            end else if (kw == "num") begin
                n = $fscanf(fd, "%h", v);
                send(1'b1, v);
                add_tok($sformatf("%0d", v));
            end else if (kw == "op") begin
                n = $fscanf(fd, "%d", op);
                send(1'b0, {5'b0, op[2:0]});
                add_tok(op_sym(op[2:0]));
            end else if (kw == "eq") begin
                n = $fscanf(fd, "%h", v);
                send(1'b0, {5'b0, 3'b100});
                add_tok("=");
                wait_ready();
                if (timed_out || answer !== v)
                    fail({"answer=", v8(answer)}, {"answer=", v8(v)});
                tokens = "";
            end else if (kw == "arst") begin
                // the last token was just accepted, so the Controller is busy
                add_tok("(rst while busy)");
                rst = 1'b1;
                #1;
                if (ready !== 1'b1 || answer !== 8'h00)
                    fail($sformatf("ready=%b answer=%s", ready, v8(answer)),
                         $sformatf("ready=1 answer=%s", v8(8'h00)));
                @(negedge clk);
                rst = 1'b0;
                tokens = "";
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
        $display("##  Part C: Controller");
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
