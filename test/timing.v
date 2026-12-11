// The physical clock may change without changing the game's ~60 Hz cadence.
`timescale 1ns/1ps
module timing;
 reg clk=0;always #25 clk=~clk;
 reg rst=0;integer clocks=0,ticks=0;
 tt_um_denzel_arcade dut(.clk(clk),.rst_n(rst),.ena(1'b1),.ui_in(8'b0),.uio_in(8'b0));
 initial begin repeat(4) @(negedge clk);rst=1;end
 always @(posedge clk) if(rst) begin
  clocks=clocks+1;
  if(dut.tick) begin
   if(clocks!=333333) $fatal(1,"Wrong gameplay tick period: %d",clocks);
   clocks=0;ticks=ticks+1;
   if(ticks==2) begin
    $display("PASS: exactly 333333 input clocks per gameplay tick at 20 MHz");$finish;
   end
  end
 end
 initial begin #40000000;$fatal(1,"Tick timeout");end
endmodule
