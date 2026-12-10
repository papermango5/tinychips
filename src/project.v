
`default_nettype none

module tt_um_papermango5_snowy_mountain_town (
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

    // 160 x 120 pixel art
    wire [7:0] x = hpos[9:2];
    wire [7:0] y = vpos[9:2];

    wire dither = x[0] ^ y[0];

    // Animation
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

    // ====================================
    // MOUNTAINS
    // ====================================

    wire [5:0] mountain_slope =
        x[6] ? ~x[5:0] : x[5:0];

    wire [7:0] mountain_edge =
        8'd20 + {2'b00, mountain_slope};

    wire mountain = y >= mountain_edge;

    wire mountain_snow =
        mountain &&
        (y < mountain_edge + 8'd9) &&
        (y < 8'd48);

    // ====================================
    // SUN / MOON
    // ====================================

    wire sun =
        (x >= 8'd112) &&
        (x < 8'd134) &&
        (y >= 8'd14) &&
        (y < 8'd34) &&
        !((x < 8'd116 || x >= 8'd130) &&
          (y < 8'd18 || y >= 8'd30));

    // ====================================
    // UNEVEN SNOWY TERRAIN
    // ====================================

    wire [4:0] hill_slope =
        x[5] ? ~x[4:0] : x[4:0];

    wire [7:0] ground_edge =
        8'd83 + {5'b00000, hill_slope[4:2]};

    // ====================================
    // STAGGERED MOUNTAIN VILLAGE
    // ====================================

    wire [3:0] house_id = x[7:4];
    wire [3:0] house_x = x[3:0];

    wire [3:0] house_hash =
        house_id ^ {house_id[1:0], house_id[3:2]};

    // Different elevations for each house
    wire [7:0] house_base =
        8'd86 + {4'b0000, house_hash};

    // Different building heights
    wire [7:0] house_top =
        house_base - 8'd14 -
        {4'b0000, house_hash[2:0], 1'b0};

    wire house =
        (house_x >= 4'd3) &&
        (house_x <= 4'd12) &&
        (y >= house_top) &&
        (y < house_base);

    // Triangular roof
    wire [3:0] roof_distance =
        house_x[3] ? ~house_x : house_x;

    wire [7:0] roof_top =
        house_top - {4'b0000, roof_distance};

    wire roof =
        (house_x >= 4'd1) &&
        (house_x <= 4'd14) &&
        (y >= roof_top) &&
        (y < house_top);

    // Snow along roof
    wire roof_snow =
        roof && (y == roof_top);

    // Warm glowing windows
    wire window_pixel =
        house &&
        (y > house_top + 8'd3) &&
        (y[2:0] == 3'd3 ||
         y[2:0] == 3'd4) &&
        (house_x == 4'd5 ||
         house_x == 4'd6 ||
         house_x == 4'd9 ||
         house_x == 4'd10);

    // Small door
    wire door =
        house &&
        (y >= house_base - 8'd5) &&
        (house_x == 4'd7 ||
         house_x == 4'd8);

    // ====================================
    // FOREGROUND SNOW
    // ====================================

    wire [7:0] foreground_edge =
        8'd108 + {5'b00000, hill_slope[4:2]};

    // ====================================
    // ANIMATED SNOWFALL
    // ====================================

    wire [7:0] snow_y =
        y - {2'b00, frame[7:2]};

    wire [5:0] snow_hash =
        x[5:0] ^
        {snow_y[2:0], snow_y[5:3]};

    wire snowflake =
        (snow_hash == 6'd21) &&
        (snow_y[3:0] == 4'd3);

    // ====================================
    // SCENE RENDERER
    // ====================================

    always @(*) begin

        // Layer 1: Sky
        case (ui_in[1:0])

            // Sunrise
            2'b00: begin
                if (y < 8'd25)
                    rgb = 6'b01_01_10;
                else if (y < 8'd50)
                    rgb = 6'b10_01_10;
                else
                    rgb = 6'b11_10_10;
            end

            // Sunset
            2'b01: begin
                if (y < 8'd25)
                    rgb = 6'b01_00_10;
                else if (y < 8'd50)
                    rgb = 6'b10_01_10;
                else
                    rgb = 6'b11_01_10;
            end

            // Overcast
            2'b10:
                rgb = (y < 8'd40) ?
                    6'b01_01_10 : 6'b10_10_11;

            // Night
            2'b11:
                rgb = (y < 8'd40) ?
                    6'b00_00_01 : 6'b00_01_10;

            default:
                rgb = 6'b00_00_00;

        endcase

        // Layer 2: Sun or moon
        if (sun && ui_in[1:0] != 2'b10)
            rgb = (ui_in[1:0] == 2'b11) ?
                6'b10_10_11 : 6'b11_10_01;

        // Layer 3: Mountains
        if (mountain)
            rgb = (ui_in[1:0] == 2'b11) ?
                6'b00_01_01 : 6'b01_01_10;

        // Layer 4: Mountain snowcaps
        if (mountain_snow)
            rgb = dither ?
                6'b11_11_11 : 6'b10_10_11;

        // Layer 5: Uneven snowy hillside
        if (y >= ground_edge)
            rgb = 6'b10_10_11;

        // Layer 6: Houses
        if (house)
            rgb = house_id[0] ?
                6'b01_01_01 : 6'b01_00_01;

        // Layer 7: Sloping roofs
        if (roof)
            rgb = 6'b10_10_11;

        if (roof_snow)
            rgb = 6'b11_11_11;

        // Layer 8: Glowing windows
        if (window_pixel)
            rgb = 6'b11_10_01;

        if (door)
            rgb = 6'b00_00_01;

        // Layer 9: Foreground snow
        if (y >= foreground_edge)
            rgb = dither ?
                6'b10_10_11 : 6'b11_11_11;

        // Layer 10: Falling snow
        if (!ui_in[3] && snowflake)
            rgb = 6'b11_11_11;

        // VGA blanking
        if (!display_on)
            rgb = 6'b00_00_00;

    end

endmodule

`default_nettype wire
