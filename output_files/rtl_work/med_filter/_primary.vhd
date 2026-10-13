library verilog;
use verilog.vl_types.all;
entity med_filter is
    port(
        clk             : in     vl_logic;
        d1              : in     vl_logic_vector(7 downto 0);
        d2              : in     vl_logic_vector(7 downto 0);
        d3              : in     vl_logic_vector(7 downto 0);
        d4              : in     vl_logic_vector(7 downto 0);
        d5              : in     vl_logic_vector(7 downto 0);
        d6              : in     vl_logic_vector(7 downto 0);
        d7              : in     vl_logic_vector(7 downto 0);
        d8              : in     vl_logic_vector(7 downto 0);
        d9              : in     vl_logic_vector(7 downto 0);
        o               : out    vl_logic_vector(7 downto 0)
    );
end med_filter;
