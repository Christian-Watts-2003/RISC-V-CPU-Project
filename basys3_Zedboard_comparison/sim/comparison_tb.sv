`timescale 1ns/1ps

module comparison_tb;
    parameter IMEM_FILE = "sim/test_programs/basys3_rv32i_edgecase.hex";
    reg clk = 0;
    reg reset = 1;
    wire [7:0] observe [0:3];
    reg [3:0] passed = 0;

    always #5 clk = ~clk;

    genvar variant;
    generate
        for (variant = 0; variant < 4; variant = variant + 1) begin : variants
            comparison_top #(
                .PREDECODE((variant >> 1) & 1),
                .OR_SELECT(variant & 1),
                .IMEM_FILE(IMEM_FILE)
            ) dut (.clk(clk), .reset(reset), .observe(observe[variant]));

            always @(posedge clk) begin
                if (!reset && dut.mem_valid && dut.mem_write &&
                    dut.mem_addr == 0 && dut.mem_write_strobe == 4'b1111) begin
                    if (dut.mem_write_data == 32'hDEADFA11)
                        $fatal(1, "FAIL variant %0d: program reported failure", variant);
                    if (dut.mem_write_data == 32'h600D600D && !passed[variant]) begin
                        passed[variant] <= 1'b1;
                        $display("PASS variant PREDECODE=%0d OR_SELECT=%0d",
                                 (variant >> 1) & 1, variant & 1);
                    end
                end
            end
        end
    endgenerate

    integer j;
    always @(negedge clk) begin
        if (!reset) begin
            for (j = 1; j < 4; j = j + 1)
                if (observe[j] !== observe[0])
                    $fatal(1, "FAIL variant %0d observation differs", j);
            if (&passed) begin
                $display("PASS comparison wrapper: all four program results");
                $finish;
            end
        end
    end

    initial begin
        repeat (3) @(negedge clk);
        reset = 0;
        repeat (10000) @(negedge clk);
        $fatal(1, "FAIL comparison wrapper: timeout");
    end
endmodule
