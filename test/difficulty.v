// Count actual coordinate updates, independent of implementation cadence encoding.
`timescale 1ns/1ps
module difficulty;
 reg clk=0;always #5 clk=~clk;
 reg rst=0,frame=0;reg [3:0] level=0;
 wire [5:0] x,y,a,b;wire [3:0] qx,qy;wire wall,done;
 pacman_wall walls(qx,qy,wall);
 arcade_engine dut(.clk(clk),.rst_n(rst),.ena(1'b1),.frame(frame),
   .left(1'b0),.right(1'b1),.up(1'b0),.down(1'b0),.launch(1'b0),
   .state(2'd1),.x(x),.y(y),.a(a),.b(b),.query_x(qx),.query_y(qy),
   .query_wall(wall),.difficulty(level),.done(done));
 integer lev,n,p_steps,g_steps,expected_g;
 initial begin
  for(lev=0;lev<5;lev=lev+1) begin
   rst=0;repeat(3) @(negedge clk);rst=1;level=(1<<lev)-1;
   p_steps=0;g_steps=0;
   for(n=0;n<8;n=n+1) begin
    // Straight legal corridors, so walls cannot mask a scheduled movement.
    dut.x=4;dut.y=4;dut.a=56;dut.b=40;
    frame=1;@(negedge clk);frame=0;repeat(30) @(negedge clk);
    if(x==5) p_steps=p_steps+1;
    else if(x!=4 || y!=4) $fatal(1,"Unexpected player move");
    if(a!=56 || b!=40) g_steps=g_steps+1;
   end
   expected_g=lev==0 ? 0 : (1<<(lev-1));
   if(p_steps!=(lev==0 ? 2 : 4) || g_steps!=expected_g)
    $fatal(1,"Level %d movement count P=%d G=%d",lev+1,p_steps,g_steps);
  end
  $display("PASS: five difficulty settings have the specified player/ghost speed ratios");$finish;
 end
endmodule
