module flopr (input clk,input reset,input [3:0] d,output reg [3:0] q);
// asynchronous reset. whenever rest is high, q get set
    always @ (posedge clk, posedge reset)
        if (reset) q <= 4'b0;
        else q <= d;
endmodule

// module flopr (input clk,input reset,input [3:0] d,output reg [3:0] q);
//     // synchronous reset. only when clock is high, reset is checked. if reset is high, q get set. thats why synchronous
//     always @ (posedge clk)
//         if (reset) q <= 4'b0;
//         else q <= d;
// endmodule