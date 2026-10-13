module s3_pipe(
    input clk,
    input [7:0] i1, i2, i3,
    output reg [7:0] mi, md, ma
);
    reg [7:0] r1_min, r1_max, r1_i3;
    always @(posedge clk) begin
        r1_min <= (i1 > i2) ? i2 : i1;
        r1_max <= (i1 > i2) ? i1 : i2;
        r1_i3  <= i3;
    end
    
    reg [7:0] r2_mi, r2_max1, r2_max2;
    always @(posedge clk) begin
        r2_mi   <= (r1_min > r1_i3) ? r1_i3 : r1_min; 
        r2_max1 <= (r1_min > r1_i3) ? r1_min : r1_i3; 
        r2_max2 <= r1_max;
    end
    
    always @(posedge clk) begin
        mi <= r2_mi;
        md <= (r2_max1 > r2_max2) ? r2_max2 : r2_max1;
        ma <= (r2_max1 > r2_max2) ? r2_max1 : r2_max2;
    end
endmodule

module med_filter(
    input clk,
    input [7:0] d1, d2, d3, d4, d5, d6, d7, d8, d9,
    output reg [7:0] o
);
    wire [7:0] c1_mi, c1_md, c1_ma;
    wire [7:0] c2_mi, c2_md, c2_ma;
    wire [7:0] c3_mi, c3_md, c3_ma;

    s3_pipe s1(clk, d1, d2, d3, c1_mi, c1_md, c1_ma);
    s3_pipe s2(clk, d4, d5, d6, c2_mi, c2_md, c2_ma);
    s3_pipe s3_inst(clk, d7, d8, d9, c3_mi, c3_md, c3_ma);

    wire [7:0] f1_mi, f1_md, f1_ma;
    wire [7:0] f2_mi, f2_md, f2_ma;
    wire [7:0] f3_mi, f3_md, f3_ma;

    s3_pipe s4(clk, c1_mi, c2_mi, c3_mi, f1_mi, f1_md, f1_ma);
    s3_pipe s5(clk, c1_md, c2_md, c3_md, f2_mi, f2_md, f2_ma);
    s3_pipe s6(clk, c1_ma, c2_ma, c3_ma, f3_mi, f3_md, f3_ma);

    wire [7:0] out_mi, out_md, out_ma;
    s3_pipe s7(clk, f1_ma, f2_md, f3_mi, out_mi, out_md, out_ma);

    always @(posedge clk) begin
        o <= out_md;
    end
endmodule