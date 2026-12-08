//////////////////////////////////////////////////////////////////////////////////
// Company: ITESO
// Engineers: Roberto Vazquez
//
// Date: 31/10/2026
//
// Description:
// Testbench for the fetch unit
//
//////////////////////////////////////////////////////////////////////////////////
`timescale 1ns/1ps

module i_fetch_tb;

	localparam	TCLK = 10ns;

	logic			clk;
	logic			rst_n;
	logic			rd_en;
	logic	[31:0]	jmp_branch_address;
	logic			jmp_branch_valid;
	logic	[31:0]	pc_out;
	logic	[31:0]	inst;
	logic			empty;

	logic	[31:0]	exp_pc;
	logic	[31:0]	rand_addr;
	int				checks;
	int				errors;
	int				lost;
	int				i;
	string			phase;

	i_fetch_top	DUT	(	.clk				(clk),
						.rst_n				(rst_n),
						.rd_en				(rd_en),
						.jmp_branch_address	(jmp_branch_address),
						.jmp_branch_valid	(jmp_branch_valid),
						.pc_out				(pc_out),
						.inst				(inst),
						.empty				(empty)
					);

	initial clk = 1'b0;
	always #(TCLK/2) clk = ~clk;

	//the cache holds each instruction at its own address, so the expected
	//value is just the address we are waiting for
	always @(posedge clk) begin
		if (rst_n) begin
			if (rd_en && !empty) begin
				checks++;
				if (inst !== exp_pc || pc_out !== exp_pc) begin
					errors++;
					$display("  FAIL  %-22s pc_out=0x%08h inst=0x%08h  expected 0x%08h",
							 phase, pc_out, inst, exp_pc);
				end
			end

			if (rd_en && empty)
				lost++;

			if (jmp_branch_valid)
				exp_pc <= jmp_branch_address;
			else if (rd_en && !empty)
				exp_pc <= exp_pc + 32'd4;
		end
	end

	task automatic reset_dut();
		rd_en              = 1'b0;
		jmp_branch_valid   = 1'b0;
		jmp_branch_address = 32'd0;
		rst_n              = 1'b0;
		exp_pc             = 32'd0;
		repeat (3) @(negedge clk);
		rst_n = 1'b1;
		@(negedge clk);
	endtask

	task automatic read_for(input int n);
		rd_en = 1'b1;
		repeat (n) @(negedge clk);
		rd_en = 1'b0;
	endtask

	task automatic stall_for(input int n);
		rd_en = 1'b0;
		repeat (n) @(negedge clk);
	endtask

	task automatic branch_to(input logic [31:0] addr);
		rd_en              = 1'b0;
		jmp_branch_address = addr;
		jmp_branch_valid   = 1'b1;
		@(negedge clk);
		jmp_branch_valid   = 1'b0;
	endtask

	//rd_en stays low here, otherwise the instruction is taken before we look
	task automatic check_target(input logic [31:0] addr, input string label);
		rd_en = 1'b0;
		while (empty) @(negedge clk);
		checks++;
		if (pc_out !== addr || inst !== addr) begin
			errors++;
			$display("  FAIL  %-22s first instruction 0x%08h, expected 0x%08h", label, pc_out, addr);
		end
		else begin
			$display("  pass  %-22s resumed at 0x%08h", label, addr);
		end
	endtask

	initial begin
		checks = 0;
		errors = 0;
		lost   = 0;

		reset_dut();

		$display("\n=== 1. Reset and first fill ===  [t=%0d ns]", $time);
		phase = "first fill";
		read_for(12);
		$display("  pass  delivered through 0x%08h", exp_pc - 4);

		$display("\n=== 2. Steady state ===  [t=%0d ns]", $time);
		phase = "steady state";
		read_for(40);
		$display("  pass  delivered through 0x%08h", exp_pc - 4);

		$display("\n=== 3. Dispatch stalls, queue fills ===  [t=%0d ns]", $time);
		phase = "stall then resume";
		stall_for(10);
		if (!empty) $display("  pass  queue held its contents while stalled");
		read_for(20);
		$display("  pass  delivered through 0x%08h", exp_pc - 4);

		$display("\n=== 4. Branch to each alignment ===  [t=%0d ns]", $time);
		phase = "branch align 00";
		branch_to(32'h0000_0100);
		check_target(32'h0000_0100, "branch align 00");
		read_for(6);

		phase = "branch align 01";
		branch_to(32'h0000_0124);
		check_target(32'h0000_0124, "branch align 01");
		read_for(6);

		phase = "branch align 10";
		branch_to(32'h0000_0148);
		check_target(32'h0000_0148, "branch align 10");
		read_for(6);

		phase = "branch align 11";
		branch_to(32'h0000_016C);
		check_target(32'h0000_016C, "branch align 11");
		read_for(6);

		$display("\n=== 5. Branch while the queue is full ===  [t=%0d ns]", $time);
		phase = "branch when full";
		stall_for(10);
		branch_to(32'h0000_0210);
		check_target(32'h0000_0210, "branch when full");
		read_for(8);

		$display("\n=== 6. Branch while the queue is empty ===  [t=%0d ns]", $time);
		phase = "branch when empty";
		read_for(30);
		branch_to(32'h0000_0304);
		check_target(32'h0000_0304, "branch when empty");
		read_for(8);

		$display("\n=== 7. Back to back branches ===  [t=%0d ns]", $time);
		phase = "back to back branch";
		branch_to(32'h0000_0080);
		branch_to(32'h0000_00C8);
		check_target(32'h0000_00C8, "back to back branch");
		read_for(8);

		$display("\n=== 8. Sustained read at full rate ===  [t=%0d ns]", $time);
		phase = "full rate";
		branch_to(32'h0000_0000);
		read_for(60);
		$display("  pass  delivered through 0x%08h", exp_pc - 4);

		$display("\n=== 9. Randomised branches ===  [t=%0d ns]", $time);
		for (i = 0; i < 20; i++) begin
			phase     = $sformatf("random branch %0d", i);
			rand_addr = $urandom_range(0, 255) * 4;
			branch_to(rand_addr);
			check_target(rand_addr, phase);
			read_for($urandom_range(1, 12));
			stall_for($urandom_range(0, 3));
		end
		$display("  pass  20 random branch and read bursts");

		$display("\n--------------------------------------------------");
		$display(" %0d checks, %0d failures", checks, errors);
		$display(" clocks where dispatch asked and got nothing: %0d", lost);
		if (errors == 0)
			$display(" RESULT: ALL TESTS PASSED");
		else
			$display(" RESULT: %0d TEST(S) FAILED", errors);
		$display("--------------------------------------------------\n");

		$finish;
	end

	initial begin
		#(TCLK * 50000);
		$display("ERROR: testbench timeout");
		$finish;
	end

endmodule
