module comparison_top #(
    parameter integer IMEM_DEPTH = 1024,
    parameter integer DMEM_DEPTH = 256,
    parameter PREDECODE = 1'b0,
    parameter OR_SELECT = 1'b0,
    parameter IMEM_FILE = "sim/test_programs/basys3_rv32i_edgecase.hex"
) (
    input wire clk,
    input wire reset,
    output wire [7:0] observe
);
    reg [31:0] imem [0:IMEM_DEPTH-1];
    reg [31:0] dmem [0:DMEM_DEPTH-1];
    integer i;

    wire [31:0] pc;
    wire [31:0] mem_addr;
    wire [31:0] mem_write_data;
    wire [3:0] mem_write_strobe;
    wire mem_valid, mem_read, mem_write;
    wire retire_valid;
    wire [31:0] retire_pc, retire_instruction;
    wire imem_in_range = (pc[31:2] < IMEM_DEPTH);
    wire dmem_in_range = (mem_addr[31:2] < DMEM_DEPTH);
    wire [31:0] instruction =
        (pc[1:0] == 2'b00 && imem_in_range) ? imem[pc[31:2]] : 32'b0;
    wire [31:0] mem_read_data =
        (mem_read && dmem_in_range) ? dmem[mem_addr[31:2]] : 32'b0;

    initial begin
        for (i = 0; i < IMEM_DEPTH; i = i + 1)
            imem[i] = 32'b0;
        for (i = 0; i < DMEM_DEPTH; i = i + 1)
            dmem[i] = 32'b0;
        if (IMEM_FILE != "")
            $readmemh(IMEM_FILE, imem);
    end

    rv32i_multicycle #(.PREDECODE(PREDECODE), .OR_SELECT(OR_SELECT)) u_cpu (
        .clk(clk), .reset(reset), .enable(1'b1),
        .instruction(instruction), .mem_read_data(mem_read_data),
        .mem_ready(1'b1), .pc(pc), .mem_addr(mem_addr),
        .mem_write_data(mem_write_data), .mem_write_strobe(mem_write_strobe),
        .mem_valid(mem_valid), .mem_read(mem_read), .mem_write(mem_write),
        .retire_valid(retire_valid), .retire_pc(retire_pc),
        .retire_instruction(retire_instruction)
    );

    always @(posedge clk) begin
        if (!reset && mem_valid && mem_write && dmem_in_range) begin
            if (mem_write_strobe[0])
                dmem[mem_addr[31:2]][7:0] <= mem_write_data[7:0];
            if (mem_write_strobe[1])
                dmem[mem_addr[31:2]][15:8] <= mem_write_data[15:8];
            if (mem_write_strobe[2])
                dmem[mem_addr[31:2]][23:16] <= mem_write_data[23:16];
            if (mem_write_strobe[3])
                dmem[mem_addr[31:2]][31:24] <= mem_write_data[31:24];
        end
    end

    wire [31:0] observed_data = pc ^ mem_addr ^ mem_write_data ^
                                 retire_pc ^ retire_instruction;
    assign observe = observed_data[31:24] ^ observed_data[23:16] ^
                     observed_data[15:8] ^ observed_data[7:0] ^
                     {mem_write_strobe, mem_valid, mem_read, mem_write, retire_valid};
endmodule
