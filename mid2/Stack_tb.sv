// Part B: Stack testbench. Reads part_B_testcase.dat (made by gen_testcase.py).
// 10 testcases, 20 points:
//   Push, pop, and top behavior                        : 8
//   Full, empty, and 31-entry boundary behavior        : 7
//   Reset, invalid requests, and simultaneous push/pop : 5
// Only failing testcases are printed, then the final score.
// Override the pattern file with +DAT=<path>.

module Stack_tb;

    reg        clk;
    reg        rst;
    reg        pop;
    reg        push;
    reg  [7:0] data;
    wire [7:0] top;
    wire       empty;
    wire       full;

    Stack dut (
        .clk  (clk),
        .rst  (rst),
        .pop  (pop),
        .push (push),
        .data (data),
        .top  (top),
        .empty(empty),
        .full (full)
    );

    always #5 clk = ~clk;

    string cat_name[0:2] = '{"Push, pop, and top",
                             "Full, empty, 31-entry boundary",
                             "Reset, invalid, simultaneous"};
    int cat_got[0:2] = '{0, 0, 0};
    int cat_max[0:2] = '{0, 0, 0};
    int score = 0, total = 0;

    // current testcase
    int    cid, cat, pts;
    string desc;
    bit    pass;
    int    n_checks;
    string ops;     // operations since the previous check
    string log;     // failure details (first failing check only)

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

    task automatic add_op(input string s);
        ops = (ops == "") ? s : {ops, ", ", s};
    endtask

    // One clock cycle with the given controls.
    task automatic cycle(input bit do_push, input bit do_pop, input [7:0] d);
        @(negedge clk);
        data = d;
        push = do_push;
        pop  = do_pop;
        @(posedge clk);
        #1;
        push = 1'b0;
        pop  = 1'b0;
    endtask

    int fd, n;
    string kw, line;
    reg [7:0] d, e_top;
    int e_empty, e_full;

    initial begin
        string fname = "part_B_testcase.dat";
        $timeformat(-9, 0, " ns", 0);
        void'($value$plusargs("DAT=%s", fname));

        clk  = 1'b0;
        rst  = 1'b1;
        pop  = 1'b0;
        push = 1'b0;
        data = 8'h00;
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
                desc     = trim(line);
                pass     = 1'b1;
                n_checks = 0;
                ops      = "";
                log      = "";
            end else if (kw == "rst") begin
                @(negedge clk);
                rst = 1'b1;
                @(negedge clk);
                rst = 1'b0;
                add_op("reset");
            end else if (kw == "push") begin
                n = $fscanf(fd, "%h", d);
                cycle(1'b1, 1'b0, d);
                add_op($sformatf("push %02h", d));
            end else if (kw == "pop") begin
                cycle(1'b0, 1'b1, data);
                add_op("pop");
            end else if (kw == "pushpop") begin
                n = $fscanf(fd, "%h", d);
                cycle(1'b1, 1'b1, d);
                add_op($sformatf("push+pop %02h", d));
            end else if (kw == "idle") begin
                n = $fscanf(fd, "%h", d);
                cycle(1'b0, 1'b0, d);
                add_op($sformatf("idle (data=%02h)", d));
            end else if (kw == "arst") begin
                // raise rst mid-cycle; the check that follows runs before any clock edge
                #2;
                rst = 1'b1;
                #1;
                add_op("async rst (no clock edge)");
            end else if (kw == "check") begin
                n = $fscanf(fd, "%h %d %d", e_top, e_empty, e_full);
                n_checks++;
                if (pass && (top !== e_top || empty !== e_empty[0] || full !== e_full[0])) begin
                    pass = 1'b0;
                    log = $sformatf({"!!   check #%0d, after: %s\n",
                                     "!!   got      : top=8'h%02h empty=%b full=%b\n",
                                     "!!   expected : top=8'h%02h empty=%b full=%b\n"},
                                    n_checks, ops, top, empty, full,
                                    e_top, e_empty[0], e_full[0]);
                end
                ops = "";
                if (rst) begin      // release an asynchronous reset after its check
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
        $display("##  Part B: Stack");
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
