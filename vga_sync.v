module vga_sync (
    input  wire       clk_25,
    input  wire       rst,
    output reg        hsync,
    output reg        vsync,
    output reg        video_on,
    output reg  [9:0] pixel_x,
    output reg  [9:0] pixel_y,
    output wire       frame_tick
);
    localparam H_DISPLAY = 640, H_FP = 16, H_SYNC = 96, H_BP = 48, H_TOTAL = 800;
    localparam V_DISPLAY = 480, V_FP = 10, V_SYNC = 2,  V_BP = 33, V_TOTAL = 525;

    reg [9:0] h_cnt;
    reg [9:0] v_cnt;

    assign frame_tick = (h_cnt == H_DISPLAY) && (v_cnt == V_DISPLAY);

    always @(posedge clk_25 or posedge rst) begin
        if (rst) begin
            h_cnt    <= 10'd0;
            v_cnt    <= 10'd0;
            hsync    <= 1'b1;
            vsync    <= 1'b1;
            video_on <= 1'b0;
            pixel_x  <= 10'd0;
            pixel_y  <= 10'd0;
        end else begin
            if (h_cnt == H_TOTAL - 1) begin
                h_cnt <= 10'd0;
                if (v_cnt == V_TOTAL - 1)
                    v_cnt <= 10'd0;
                else
                    v_cnt <= v_cnt + 10'd1;
            end else begin
                h_cnt <= h_cnt + 10'd1;
            end

            hsync    <= ~((h_cnt >= (H_DISPLAY + H_FP)) && (h_cnt < (H_DISPLAY + H_FP + H_SYNC)));
            vsync    <= ~((v_cnt >= (V_DISPLAY + V_FP)) && (v_cnt < (V_DISPLAY + V_FP + V_SYNC)));
            video_on <= (h_cnt < H_DISPLAY) && (v_cnt < V_DISPLAY);
            pixel_x  <= h_cnt;
            pixel_y  <= v_cnt;
        end
    end
endmodule
