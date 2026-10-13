`timescale 1ns/1ps

module tb_med_filter();

    parameter WIDTH = 256;
    parameter HEIGHT = 256;

    reg clk;
    reg [7:0] d1, d2, d3, d4, d5, d6, d7, d8, d9;
    wire [7:0] o;

    reg [7:0] img [0:HEIGHT-1][0:WIDTH-1];
    integer file_out;
    integer r, c;

    reg valid_in;
    reg [9:0] valid_pipe;
    wire valid_out = valid_pipe[9]; 

    med_filter uut(
        .clk(clk),
        .d1(d1), .d2(d2), .d3(d3),
        .d4(d4), .d5(d5), .d6(d6),
        .d7(d7), .d8(d8), .d9(d9),
        .o(o)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
	     file_out = $fopen("D:/python/saltpepper/denoised_image.txt");
        $readmemh("D:/python/saltpepper/img.txt", img);

        valid_in = 0;
        valid_pipe = 0;
        d1=0; d2=0; d3=0; d4=0; d5=0; d6=0; d7=0; d8=0; d9=0;


        for (r = 1; r < HEIGHT-1; r = r + 1) begin
            for (c = 1; c < WIDTH-1; c = c + 1) begin
                
                @(posedge clk); 
                valid_in <= 1'b1; 
                
                d1 <= img[r-1][c-1]; d2 <= img[r-1][c]; d3 <= img[r-1][c+1];
                d4 <= img[r][c-1];   d5 <= img[r][c];   d6 <= img[r][c+1];
                d7 <= img[r+1][c-1]; d8 <= img[r+1][c]; d9 <= img[r+1][c+1];
                
            end
        end

        @(posedge clk);
        valid_in <= 1'b0;

        repeat(10) @(posedge clk);

        $fclose(file_out);
        $display(">>> MO PHONG HOAN TAT! <<<");
        $stop;
    end

    always @(posedge clk) begin
        valid_pipe <= {valid_pipe[8:0], valid_in}; 
    end

    always @(posedge clk) begin
        if (valid_out == 1'b1) begin
            $fdisplay(file_out, "%h", o);
        end
    end

endmodule