module sync (input clk,input d,output reg q);
reg n1; 
// n1 should be a reg because it is assigned in always block. if it is wire, it will give error.
// we have to use begin and end because we are assigning two variables in always block. if we assign only one variable, we can skip begin and end.
// also if we have if else statement, we have to use begin and end. if we have only one statement in if or else, we can skip begin and end.
always @ (posedge clk)
    begin
        n1 <= d;
        q <= n1;
    end
endmodule