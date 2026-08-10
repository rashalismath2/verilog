`timescale 1ns/1ps

module divideby3FSM_tb;

reg a;
reg b;
wire y;

divideby3FSM uut (
    .a(a),
    .b(b),
    .y(y)
);

initial begin
    $dumpfile("wave.vcd");
    $dumpvars(0, divideby3FSM_tb);

    a = 0;
    b = 0;
    #10;

    a = 0;
    b = 1;
    #10;

    a = 1;
    b = 0;
    #10;

    a = 1;
    b = 1;
    #10;

    $finish;
end

endmodule
