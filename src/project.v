
`default_nettype none

module tt_um_vga_example (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);

    // VGA interface
    wire hsync, vsync, display_on;
    wire [9:0] hpos, vpos;
    reg [5:0] rgb;

    assign uo_out = {
        hsync, rgb[0], rgb[2], rgb[4],
        vsync, rgb[1], rgb[3], rgb[5]
    };

    assign uio_out = 8'b0;
    assign uio_oe  = 8'b0;

    hvsync_generator sync_gen (
        .clk(clk),
        .reset(~rst_n),
        .hsync(hsync),
        .vsync(vsync),
        .display_on(display_on),
        .hpos(hpos),
        .vpos(vpos)
    );

    // Low-resolution pixel art: 160 x 120
    wire [7:0] x = hpos[9:2];
    wire [7:0] y = vpos[9:2];

    // Animation counter
    reg [7:0] frame;
    reg previous_vsync;

    always @(posedge clk) begin
        if (!rst_n) begin
            frame <= 8'd0;
            previous_vsync <= 1'b0;
        end else begin
            previous_vsync <= vsync;

            if (vsync && !previous_vsync && !ui_in[2])
                frame <= frame + 8'd1;
        end
    end

    // Simple dithering
    wire dither = x[0] ^ y[0];

    // Mountain silhouettes
    wire [7:0] mountain_edge =
        x[6] ?
        8'd30 + {2'b00, x[5:0]} :
        8'd93 - {2'b00, x[5:0]};

    wire mountain = y >= mountain_edge;

    wire snowcap =
        mountain &&
        (y < mountain_edge + 8'd8) &&
        (y < 8'd55);

    // Simple octagonal sun
    wire sun =
        (x >= 8'd105) &&
        (x < 8'd129) &&
        (y >= 8'd16) &&
        (y < 8'd36) &&
        !((x < 8'd109 || x >= 8'd125) &&
          (y < 8'd20 || y >= 8'd32));

    // Procedural city skyline
    wire [4:0] building_id = x[7:3];

    wire [3:0] building_hash =
        building_id[3:0] ^ building_id[4:1];

    wire [7:0] roof =
        8'd90 - {3'b000, building_hash, 1'b0};

    wire building =
        (y >= roof) &&
        (y < 8'd100) &&
        (x[2:0] != 3'd7);

    wire roof_snow =
        building && (y == roof);

    wire window_pixel =
        building &&
        (y > roof + 8'd2) &&
        (x[1:0] == 2'b01) &&
        (y[1:0] == 2'b01);

    // Single animated snowfall layer
    wire [7:0] snow_y =
        y - {2'b00, frame[7:2]};

    wire [5:0] snow_hash =
        x[5:0] ^
        {snow_y[2:0], snow_y[5:3]};

    wire snowflake =
        (snow_hash == 6'd21) &&
        (snow_y[3:0] == 4'd3);

    // Scene renderer
    always @(*) begin

        // Sky and lighting modes
        case (ui_in[1:0])

            // Sunrise
            2'b00:
                rgb = (y < 8'd35) ?
                    6'b01_01_10 : 6'b11_10_10;

            // Sunset
            2'b01:
                rgb = (y < 8'd35) ?
                    6'b01_00_10 : 6'b11_01_10;

            // Overcast
            2'b10:
                rgb = (y < 8'd35) ?
                    6'b01_01_10 : 6'b10_10_11;

            // Night
            2'b11:
                rgb = (y < 8'd35) ?
                    6'b00_00_01 : 6'b00_01_10;

            default:
                rgb = 6'b00_00_00;

        endcase

        // Sun
        if (sun && ui_in[1:0] != 2'b10)
            rgb = (ui_in[1:0] == 2'b11) ?
                6'b10_10_11 : 6'b11_10_01;

        // Mountains
        if (mountain)
            rgb = 6'b01_01_10;

        // Mountain snow
        if (snowcap)
            rgb = dither ?
                6'b11_11_11 : 6'b10_10_11;

        // Snowy ground
        if (y >= 8'd85)
            rgb = 6'b10_10_11;

        // Buildings
        if (building)
            rgb = 6'b01_01_01;

        // Snow-covered rooftops
        if (roof_snow)
            rgb = 6'b11_11_11;

        // Warm windows
        if (window_pixel)
            rgb = 6'b11_10_01;

        // Foreground snow
        if (y >= 8'd100)
            rgb = dither ?
                6'b10_10_11 : 6'b11_11_11;

        // Falling snow
        if (!ui_in[3] && snowflake)
            rgb = 6'b11_11_11;

        // VGA blanking
        if (!display_on)
            rgb = 6'b00_00_00;

    end

endmodule

`default_nettype wire
