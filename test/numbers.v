// Independent pixel patterns verify decimal score and all five level digits.
`timescale 1ns/1ps
module numbers;
 reg [8:0] x; reg [7:0] y;
 reg menu=0; reg [3:0] difficulty=0,ones=0;reg tens=0;
 wire [5:0] rgb;
 arcade_overlay dut(x,y,menu,2'd1,6'b001000,rgb,difficulty,ones,tens);
 function [14:0] shape(input integer digit);
  case(digit)
   0:shape=15'b111101101101111;
   1:shape=15'b000001001001000;
   2:shape=15'b111001111100111;
   3:shape=15'b111001111001111;
   4:shape=15'b000101111001000;
   5:shape=15'b111100111001111;
   6:shape=15'b111100111101111;
   7:shape=15'b111001001001000;
   8:shape=15'b111101111101111;
   9:shape=15'b111101111001111;
  endcase
 endfunction
 integer score,digit,c,r,xx,yy,lev;reg [14:0] expected;reg [5:0] colour;
 initial begin
  for(score=0;score<=16;score=score+1) begin
   tens=score/10;ones=score%10;
   for(digit=0;digit<2;digit=digit+1) begin
    expected=shape(digit ? score%10 : score/10);
    for(r=0;r<8;r=r+1) for(c=0;c<4;c=c+1)
    for(yy=0;yy<4;yy=yy+1) for(xx=0;xx<4;xx=xx+1) begin
     x=128+16*digit+4*c+xx;y=208+4*r+yy;#1;
     colour=(r<5 && c<3 && expected[14-3*r-c]) ? 6'b111111 : 6'b000001;
     if(rgb!==colour) $fatal(1,"Score %d pixel %d,%d actual %h expected %h",score,x,y,rgb,colour);
    end
   end
  end
  menu=1;
  for(lev=1;lev<=5;lev=lev+1) begin
   difficulty=(1<<(lev-1))-1;expected=shape(lev);
   for(r=0;r<8;r=r+1) for(c=0;c<8;c=c+1) begin
    x=128+c*4;y=80+r*4;#1;
    colour=(c>=4 && c<7 && r<5 && expected[14-3*r-(c-4)]) ? 6'b111100 : 6'b000001;
    if(rgb!==colour) $fatal(1,"Level %d pixel %d,%d",lev,x,y);
   end
  end
  menu=0;x=160;y=120;#1;
  if(rgb!==6'b001000) $fatal(1,"HUD overwrites playfield");
  $display("PASS: every score 00..16 and level 1..5 rendered as decimal digits");$finish;
 end
endmodule
