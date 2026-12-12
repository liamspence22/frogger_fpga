module frogger_core (
    input  wire        clk_50,
    input  wire        rst,
    input  wire        btn_up,
    input  wire        btn_down,
    input  wire        btn_left,
    input  wire        btn_right,
    output wire        VGA_HS,
    output wire        VGA_VS,
    output wire        VGA_CLK,
    output wire        VGA_BLANK_N,
    output wire [7:0]  VGA_R,
    output wire [7:0]  VGA_G,
    output wire [7:0]  VGA_B,
    output reg  [2:0]  state,
    output reg  [2:0]  lives,
    output reg  [15:0] score
);
    localparam S_TITLE     = 3'd0,
               S_PLAYING   = 3'd1,
               S_LIFE_LOST = 3'd2,
               S_GAME_OVER = 3'd3;

    // 25 MHz pixel clock from 50 MHz oscillator
    reg clk_25;
    always @(posedge clk_50 or posedge rst) begin
        if (rst) clk_25 <= 1'b0;
        else     clk_25 <= ~clk_25;
    end
    assign VGA_CLK = clk_25;

    wire       video_on;
    wire [9:0] pixel_x;
    wire [9:0] pixel_y;
    wire       frame_tick;

    vga_sync u_sync (
        .clk_25(clk_25),
        .rst(rst),
        .hsync(VGA_HS),
        .vsync(VGA_VS),
        .video_on(video_on),
        .pixel_x(pixel_x),
        .pixel_y(pixel_y),
        .frame_tick(frame_tick)
    );
    assign VGA_BLANK_N = video_on;

    // Single-pulse edge detection for directional buttons
    reg  [3:0] btn_prev;
    wire [3:0] btn_now   = {btn_up, btn_down, btn_left, btn_right};
    wire [3:0] btn_pulse = btn_now & ~btn_prev;

    // Frog & lane state (640x480 grid: 12 rows of 40 px)
    reg [9:0] frog_x;
    reg [9:0] frog_y;
    reg [9:0] car_x;
    reg [9:0] log_x;
    reg [5:0] pause_cnt;
    reg [4:0] home_mask;

    localparam FROG_W  = 10'd32,  FROG_H  = 10'd32;
    localparam CAR_W   = 10'd80,  CAR_Y   = 10'd320; // road lane
    localparam LOG_W   = 10'd128, LOG_Y   = 10'd160; // river lane
    localparam START_X = 10'd304, START_Y = 10'd444;

    wire in_river  = (frog_y >= 10'd80) && (frog_y < 10'd240);
    wire on_log    = (frog_y == LOG_Y) && (frog_x + FROG_W > log_x) && (frog_x < log_x + LOG_W);
    wire hit_car   = (frog_y == CAR_Y) && (frog_x + FROG_W > car_x) && (frog_x < car_x + CAR_W);
    wire hit_water = in_river && !on_log;
    wire hit_edge  = (frog_x > 10'd630); // unsigned underflow guard
    wire at_goal   = (frog_y < 10'd80);

    always @(posedge clk_25 or posedge rst) begin
        if (rst) begin
            state     <= S_TITLE;
            lives     <= 3'd3;
            score     <= 16'd0;
            frog_x    <= START_X;
            frog_y    <= START_Y;
            car_x     <= 10'd0;
            log_x     <= 10'd120;
            home_mask <= 5'd0;
            btn_prev  <= 4'd0;
            pause_cnt <= 6'd0;
        end else if (frame_tick) begin
            btn_prev <= btn_now;

            // Move traffic & river log
            car_x <= (car_x >= 10'd640) ? 10'd0 : (car_x + 10'd3);
            log_x <= (log_x >= 10'd640) ? 10'd0 : (log_x + 10'd2);

            case (state)
                S_TITLE: begin
                    if (|btn_pulse) state <= S_PLAYING;
                end

                S_PLAYING: begin
                    // Ride log when on the log lane
                    if (on_log) begin
                        if (frog_x + 10'd2 + FROG_W <= 10'd640)
                            frog_x <= frog_x + 10'd2;
                    end

                    // Directional hops
                    if (btn_pulse[3] && frog_y >= 10'd40)  frog_y <= frog_y - 10'd40;
                    if (btn_pulse[2] && frog_y <= 10'd400) frog_y <= frog_y + 10'd40;
                    if (btn_pulse[1] && frog_x >= 10'd20)  frog_x <= frog_x - 10'd20;
                    if (btn_pulse[0] && frog_x <= 10'd588) frog_x <= frog_x + 10'd20;

                    if (at_goal) begin
                        score     <= score + 16'd100;
                        home_mask <= {home_mask[3:0], 1'b1};
                        frog_x    <= START_X;
                        frog_y    <= START_Y;
                    end else if (hit_car || hit_water || hit_edge) begin
                        lives     <= lives - 3'd1;
                        pause_cnt <= 6'd45;
                        state     <= (lives <= 3'd1) ? S_GAME_OVER : S_LIFE_LOST;
                    end
                end

                S_LIFE_LOST: begin
                    if (pause_cnt == 6'd0) begin
                        frog_x <= START_X;
                        frog_y <= START_Y;
                        state  <= S_PLAYING;
                    end else begin
                        pause_cnt <= pause_cnt - 6'd1;
                    end
                end

                S_GAME_OVER: begin
                    if (|btn_pulse) begin
                        lives     <= 3'd3;
                        score     <= 16'd0;
                        home_mask <= 5'd0;
                        frog_x    <= START_X;
                        frog_y    <= START_Y;
                        state     <= S_PLAYING;
                    end
                end
            endcase
        end
    end

    // Simple layered RGB output
    wire frog_px = (pixel_x >= frog_x) && (pixel_x < frog_x + FROG_W) &&
                   (pixel_y >= frog_y) && (pixel_y < frog_y + FROG_H);
    wire car_px  = (pixel_x >= car_x)  && (pixel_x < car_x  + CAR_W)  &&
                   (pixel_y >= CAR_Y)  && (pixel_y < CAR_Y  + FROG_H);
    wire log_px  = (pixel_x >= log_x)  && (pixel_x < log_x  + LOG_W)  &&
                   (pixel_y >= LOG_Y)  && (pixel_y < LOG_Y  + FROG_H);

    reg [23:0] rgb;
    always @(*) begin
        if (!video_on) begin
            rgb = 24'h000000;
        end else if (state == S_GAME_OVER) begin
            rgb = 24'h880000;
        end else if (frog_px) begin
            rgb = 24'h00FF00;
        end else if (car_px) begin
            rgb = 24'hFF2222;
        end else if (log_px) begin
            rgb = 24'h8B4513;
        end else if (pixel_y < 10'd80) begin
            rgb = 24'h005500;
        end else if (pixel_y < 10'd240) begin
            rgb = 24'h003399;
        end else if (pixel_y < 10'd280 || pixel_y >= 10'd440) begin
            rgb = 24'h442266;
        end else begin
            rgb = 24'h222222;
        end
    end

    assign {VGA_R, VGA_G, VGA_B} = rgb;
endmodule
