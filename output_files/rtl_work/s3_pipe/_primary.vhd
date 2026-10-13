library verilog;
use verilog.vl_types.all;
entity s3_pipe is
    port(
        clk             : in     vl_logic;
        i1              : in     vl_logic_vector(7 downto 0);
        i2              : in     vl_logic_vector(7 downto 0);
        i3              : in     vl_logic_vector(7 downto 0);
        mi              : out    vl_logic_vector(7 downto 0);
        md              : out    vl_logic_vector(7 downto 0);
        ma              : out    vl_logic_vector(7 downto 0)
    );
end s3_pipe;
