module tristate(
    input [3:0] in,
    input enable,
    output [3:0] out
);

assign out = enable ? in : 4'bzzzz;

endmodule