`timescale 1ns/1ps

module delays_tb;

    reg a, b, c;
    wire y;

    // Instantiate the DUT
    delays dut (
        .a(a),
        .b(b),
        .c(c),
        .y(y)
    );

    initial begin
        $monitor(
            "time=%0t | a=%b b=%b c=%b | y=%b",
            $time, a, b, c, y
        );

        // Test all input combinations
        a = 0; b = 0; c = 0;
        #10;

        a = 0; b = 0; c = 1;
        #10;

        a = 0; b = 1; c = 0;
        #10;

        a = 0; b = 1; c = 1;
        #10;

        a = 1; b = 0; c = 0;
        #10;

        a = 1; b = 0; c = 1;
        #10;

        a = 1; b = 1; c = 0;
        #10;

        a = 1; b = 1; c = 1;
        #10;

        $finish;
    end

endmodule