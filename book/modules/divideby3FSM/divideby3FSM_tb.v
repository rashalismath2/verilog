`timescale 1ns/1ps

module divideby3FSM_tb;

reg clk;
reg reset;
wire y;

// Device Under Test
divideby3FSM uut (
    .clk(clk),
    .reset(reset),
    .y(y)
);

// 10 ns clock period
always #5 clk = ~clk;

initial begin
    // Waveform output
    $dumpfile("wave.vcd");
    $dumpvars(0, divideby3FSM_tb);

    // Initial values
    clk = 0;
    reset = 1;

    // Keep reset active across at least one rising clock edge
    #12;
    reset = 0;

    // Let FSM cycle through:
    // S0 -> S1 -> S2 -> S0 -> ...
    #60;

    $finish;
end

endmodule