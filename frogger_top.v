module frogger_top (
    input  wire        CLOCK_50,
    input  wire [3:0]  KEY,
    input  wire [17:0] SW,
    output wire        VGA_HS,
    output wire        VGA_VS,
    output wire        VGA_CLK,
    output wire        VGA_BLANK_N,
    output wire [7:0]  VGA_R,
    output wire [7:0]  VGA_G,
    output wire [7:0]  VGA_B,
    output wire [6:0]  HEX0,
    output wire [6:0]  HEX1
);
    wire [2:0]  state;
    wire [2:0]  lives;
    wire [15:0] score;

    // DE2-115 KEY buttons are active-low; SW[0] acts as reset
    frogger_core u_core (
        .clk_50(CLOCK_50),
        .rst(SW[0]),
        .btn_up(~KEY[3]),
        .btn_down(~KEY[2]),
        .btn_left(~KEY[1]),
        .btn_right(~KEY[0]),
        .VGA_HS(VGA_HS),
        .VGA_VS(VGA_VS),
        .VGA_CLK(VGA_CLK),
        .VGA_BLANK_N(VGA_BLANK_N),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .state(state),
        .lives(lives),
        .score(score)
    );

    assign HEX0 = ~7'b0000110; // placeholder display
    assign HEX1 = ~7'b1000000;
endmodule
