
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

    // =========================================
    // VGA INTERFACE
    // =========================================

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

    // =========================================
    // PIXEL ART RESOLUTION: 320 x 240
    // =========================================

    wire [8:0] x = hpos[9:1];
    wire [8:0] y = vpos[9:1];

    // =========================================
    // FRAME ANIMATION
    // =========================================

    reg previous_vsync;
    reg [11:0] frame;

    always @(posedge clk) begin
        if (!rst_n) begin
            previous_vsync <= 1'b0;
            frame <= 12'd0;
        end else begin
            previous_vsync <= vsync;

            if (vsync && !previous_vsync) begin
                if (!ui_in[2])
                    frame <= frame + 12'd1;
            end
        end
    end

    // =========================================
    // COLOUR PALETTE: RR_GG_BB
    // =========================================

    localparam SKY_TOP    = 6'b01_01_10;
    localparam SKY_MID    = 6'b10_01_10;
    localparam SKY_LOW    = 6'b10_10_10;
    localparam SKY_WARM   = 6'b11_10_10;

    localparam SUN_LIGHT  = 6'b11_10_10;
    localparam SUN_DARK   = 6'b11_10_01;

    localparam FAR_MTN    = 6'b10_10_11;
    localparam MID_MTN    = 6'b01_01_10;
    localparam NEAR_MTN   = 6'b01_01_01;

    localparam SNOW_LIGHT = 6'b11_11_11;
    localparam SNOW_MID   = 6'b10_10_11;
    localparam SNOW_DARK  = 6'b01_10_10;

    localparam BUILDING_A = 6'b01_01_01;
    localparam BUILDING_B = 6'b01_01_10;
    localparam BUILDING_C = 6'b10_10_10;

    localparam WINDOW_ON  = 6'b11_10_01;
    localparam WINDOW_DIM = 6'b10_10_01;
    localparam WINDOW_OFF = 6'b00_00_01;

    localparam TREE_DARK  = 6'b00_01_01;
    localparam TREE_LIGHT = 6'b01_01_10;
    localparam TRUNK      = 6'b01_00_00;

    wire dither = x[0] ^ y[0];

    // =========================================
    // DIM WINTER SUN
    // =========================================

    wire [8:0] sun_dx =
        (x >= 210) ? x - 210 : 210 - x;

    wire [8:0] sun_dy =
        (y >= 83) ? y - 83 : 83 - y;

    // Octagonal approximation of a circle.
    // No multipliers required.

    wire sun =
        (sun_dx < 27) &&
        (sun_dy < 27) &&
        ({1'b0, sun_dx} +
         {1'b0, sun_dy} < 38);

    wire sun_halo =
        (sun_dx < 32) &&
        (sun_dy < 32) &&
        ({1'b0, sun_dx} +
         {1'b0, sun_dy} < 45);

    // =========================================
    // DISTANT MOUNTAIN RANGE
    // =========================================

    wire [8:0] md1 =
        (x >= 35) ? x - 35 : 35 - x;

    wire [8:0] md2 =
        (x >= 105) ? x - 105 : 105 - x;

    wire [8:0] md3 =
        (x >= 175) ? x - 175 : 175 - x;

    wire [8:0] md4 =
        (x >= 280) ? x - 280 : 280 - x;

    wire [9:0] peak1 =
        10'd82 + (md1 >> 1) + (md1 >> 2);

    wire [9:0] peak2 =
        10'd56 + md2;

    wire [9:0] peak3 =
        10'd91 + (md3 >> 1);

    wire [9:0] peak4 =
        10'd73 + (md4 >> 1) + (md4 >> 2);

    wire mountain1 = y >= peak1;
    wire mountain2 = y >= peak2;
    wire mountain3 = y >= peak3;
    wire mountain4 = y >= peak4;

    wire far_mountains =
        mountain1 || mountain2 ||
        mountain3 || mountain4;

    // Snow caps with irregular edges.

    wire [9:0] snow_depth =
        10'd13 + {7'b0, x[3:1]};

    wire mountain_snow =
        (mountain1 &&
         y < peak1 + snow_depth &&
         y < 105) ||

        (mountain2 &&
         y < peak2 + snow_depth &&
         y < 94) ||

        (mountain4 &&
         y < peak4 + snow_depth &&
         y < 105);

    // =========================================
    // SECOND MOUNTAIN LAYER
    // =========================================

    wire [8:0] nd1 =
        (x >= 15) ? x - 15 : 15 - x;

    wire [8:0] nd2 =
        (x >= 150) ? x - 150 : 150 - x;

    wire [8:0] nd3 =
        (x >= 305) ? x - 305 : 305 - x;

    wire [9:0] ridge1 =
        10'd111 + (nd1 >> 2);

    wire [9:0] ridge2 =
        10'd103 + (nd2 >> 2);

    wire [9:0] ridge3 =
        10'd108 + (nd3 >> 2);

    wire middle_mountains =
        (y >= ridge1) ||
        (y >= ridge2) ||
        (y >= ridge3);

    // =========================================
    // DRIFTING CLOUDS
    // =========================================

    wire [8:0] cloud_x =
        x - {3'b000, frame[11:6]};

    wire cloud1 =
        ((cloud_x >= 15) &&
         (cloud_x < 95) &&
         (y >= 37) && (y < 40)) ||

        ((cloud_x >= 30) &&
         (cloud_x < 75) &&
         (y >= 34) && (y < 37));

    wire cloud2 =
        ((cloud_x >= 180) &&
         (cloud_x < 290) &&
         (y >= 49) && (y < 52)) ||

        ((cloud_x >= 200) &&
         (cloud_x < 265) &&
         (y >= 46) && (y < 49));

    // =========================================
    // PROCEDURAL DISTANT CITY
    // =========================================

    // Each 8-pixel column generates a building.
    // Building heights vary using bitwise hashing.

    wire [5:0] far_id = x[8:3];

    wire [5:0] far_hash =
        far_id ^
        (far_id << 2) ^
        (far_id >> 1);

    wire [8:0] far_height =
        9'd5 + {5'b00000, far_hash[3:0]};

    wire [8:0] far_roof =
        9'd154 - far_height;

    wire far_building =
        (y >= far_roof) &&
        (y < 154) &&
        (x[2:0] < 7);

    wire far_snow =
        far_building &&
        (y == far_roof);

    wire far_window =
        far_building &&
        (y > far_roof + 2) &&
        (x[1:0] == 2'b01) &&
        (y[1:0] == 2'b01);

    // =========================================
    // MIDDLE CITY LAYER
    // =========================================

    wire [4:0] mid_id = x[8:4];

    wire [4:0] mid_hash =
        mid_id ^
        (mid_id << 2) ^
        (mid_id >> 2);

    wire [8:0] mid_height =
        9'd13 + {4'b0000, mid_hash};

    wire [8:0] mid_roof =
        9'd183 - mid_height;

    wire mid_building =
        (y >= mid_roof) &&
        (y < 183) &&
        (x[3:0] < 13);

    wire mid_snow =
        mid_building &&
        (y < mid_roof + 2);

    wire mid_window =
        mid_building &&
        (y >= mid_roof + 4) &&
        (x[2:0] >= 2) &&
        (x[2:0] < 5) &&
        (y[2:0] >= 2) &&
        (y[2:0] < 5);

    wire mid_window_lit =
        (mid_id[1:0] ^
         y[4:3] ^
         frame[10:9]) != 2'b00;

    // =========================================
    // NEAR CITY BUILDINGS
    // =========================================

    wire [8:0] near_x = x + 9'd9;

    wire [3:0] near_id = near_x[8:5];

    wire [3:0] near_hash =
        near_id ^
        (near_id << 1) ^
        (near_id >> 2);

    wire [8:0] near_height =
        9'd16 + {4'b0000, near_hash, 1'b0};

    wire [8:0] near_roof =
        9'd205 - near_height;

    wire near_building =
        (y >= near_roof) &&
        (y < 205) &&
        (near_x[4:0] < 23);

    wire near_snow =
        near_building &&
        (y < near_roof + 3);

    wire near_window =
        near_building &&
        (y >= near_roof + 6) &&
        (near_x[2:0] >= 2) &&
        (near_x[2:0] < 5) &&
        (y[2:0] >= 2) &&
        (y[2:0] < 6);

    wire near_window_lit =
        (near_id[1:0] ^
         y[4:3] ^
         near_x[4:3] ^
         frame[11:10]) != 2'b00;

    // =========================================
    // CITY TOWER
    // =========================================

    wire tower_body =
        (x >= 157) && (x < 165) &&
        (y >= 123) && (y < 174);

    wire tower_top =
        (x >= 153) && (x < 169) &&
        (y >= 129) && (y < 134);

    wire tower_antenna =
        (x == 161) &&
        (y >= 111) && (y < 123);

    wire tower_light =
        (x == 161) &&
        (y == 111) &&
        frame[5];

    // =========================================
    // DISTANT STREET AND MOVING CARS
    // =========================================

    wire street =
        (y >= 183) && (y < 187);

    wire [8:0] traffic =
        x + {1'b0, frame[9:2]};

    wire car_light =
        street &&
        (y == 184) &&
        (traffic[5:0] < 3);

    wire car_tail =
        street &&
        (y == 185) &&
        (traffic[6:0] >= 35) &&
        (traffic[6:0] < 38);

    // =========================================
    // FOREGROUND SNOWY MOUNTAIN
    // =========================================

    wire [8:0] centre_distance =
        (x >= 160) ? x - 160 : 160 - x;

    wire [8:0] hill_edge =
        9'd220 -
        (centre_distance >> 2) -
        (centre_distance >> 3);

    wire foreground =
        y >= hill_edge;

    wire foreground_snow =
        foreground &&
        (y < hill_edge + 7);

    wire foreground_shadow =
        foreground &&
        (y >= hill_edge + 15) &&
        (x[4:2] < 3);

    // =========================================
    // SNOW-COVERED PINE TREE FUNCTION
    // =========================================

    function [2:0] pine_pixel;

        input [8:0] px;
        input [8:0] py;
        input [8:0] tx;
        input [8:0] ty;

        reg signed [10:0] dx;
        reg signed [10:0] dy;

        reg [10:0] ax;
        reg [10:0] level;
        reg [10:0] branch_width;

        begin

            dx = $signed({2'b00, px}) -
                 $signed({2'b00, tx});

            dy = $signed({2'b00, py}) -
                 $signed({2'b00, ty});

            ax = (dx < 0) ? -dx : dx;

            level = 0;
            branch_width = 0;
            pine_pixel = 3'd0;

            // Tree trunk.

            if ((dy >= 35) && (dy < 78) &&
                (ax < 3))
                pine_pixel = 3'd1;

            // Four triangular branch layers.

            if ((dy >= 0) && (dy < 60)) begin

                if (dy < 15) begin
                    level = dy;
                    branch_width = level >> 1;
                end
                else if (dy < 30) begin
                    level = dy - 15;
                    branch_width =
                        4 + (level >> 1);
                end
                else if (dy < 45) begin
                    level = dy - 30;
                    branch_width =
                        8 + (level >> 1);
                end
                else begin
                    level = dy - 45;
                    branch_width =
                        12 + (level >> 1);
                end

                if (ax <= branch_width) begin

                    pine_pixel = 3'd2;

                    // Lit side of the tree.

                    if (dx < 0)
                        pine_pixel = 3'd3;

                    // Snow on the branches.

                    if ((level < 4) ||
                        ((branch_width - ax) < 2 &&
                         level < 11))
                        pine_pixel = 3'd4;

                    // Snow shadow.

                    if (level == 4)
                        pine_pixel = 3'd5;
                end
            end
        end
    endfunction

    // Four foreground trees.

    wire [2:0] tree1 =
        pine_pixel(x, y, 9'd20, 9'd111);

    wire [2:0] tree2 =
        pine_pixel(x, y, 9'd54, 9'd153);

    wire [2:0] tree3 =
        pine_pixel(x, y, 9'd299, 9'd105);

    wire [2:0] tree4 =
        pine_pixel(x, y, 9'd266, 9'd151);

    wire [2:0] tree =
        (tree1 != 0) ? tree1 :
        (tree2 != 0) ? tree2 :
        (tree3 != 0) ? tree3 :
        tree4;

    // =========================================
    // THREE LAYERS OF ANIMATED SNOW
    // =========================================

    // Small distant snowflakes.

    wire [8:0] snow1_y =
        y - {1'b0, frame[10:3]};

    wire [8:0] snow1_x =
        x - {3'b000, frame[11:6]};

    wire [8:0] snow1_hash =
        snow1_x ^
        (snow1_y << 2) ^
        (snow1_y >> 2);

    wire snow_far =
        (snow1_hash[6:0] == 7'd37) &&
        (snow1_y[3:0] == 4'd5);

    // Medium snowflakes.

    wire [8:0] snow2_y =
        y - frame[10:2];

    wire [8:0] snow2_x =
        x - {2'b00, frame[11:5]};

    wire [8:0] snow2_hash =
        snow2_x ^
        (snow2_y << 1) ^
        (snow2_y >> 3);

    wire snow_mid =
        (snow2_hash[5:0] == 6'd21) &&
        (snow2_y[3:0] == 4'd3);

    // Larger foreground snowflakes.

    wire [8:0] snow3_y =
        y - frame[9:1];

    wire [8:0] snow3_x =
        x - {1'b0, frame[11:4]};

    wire [8:0] snow3_hash =
        (snow3_x >> 1) ^
        (snow3_y >> 1) ^
        (snow3_y << 2);

    wire snow_near =
        (snow3_hash[6:0] == 7'd53) &&
        (snow3_y[4:1] == 4'd7);

    // =========================================
    // MAIN SCENE RENDERER
    // =========================================

    reg [5:0] scene;

    always @(*) begin

        // -------------------------------------
        // DITHERED PASTEL SKY
        // -------------------------------------

        scene = SKY_TOP;

        if (y >= 25 && y < 50)
            scene = dither ? SKY_TOP : SKY_MID;

        if (y >= 50 && y < 70)
            scene = SKY_MID;

        if (y >= 70 && y < 90)
            scene = dither ? SKY_MID : SKY_LOW;

        if (y >= 90 && y < 110)
            scene = dither ? SKY_LOW : SKY_WARM;

        if (y >= 110)
            scene = SKY_WARM;

        // -------------------------------------
        // DIM SUN AND HALO
        // -------------------------------------

        if (sun_halo && dither)
            scene = SKY_WARM;

        if (sun)
            scene = dither ?
                    SUN_LIGHT : SUN_DARK;

        // -------------------------------------
        // CLOUDS
        // -------------------------------------

        if ((cloud1 || cloud2) && dither)
            scene = SNOW_MID;

        // -------------------------------------
        // MOUNTAINS
        // -------------------------------------

        if (far_mountains)
            scene = FAR_MTN;

        if (mountain_snow)
            scene = dither ?
                    SNOW_LIGHT : SNOW_MID;

        if (middle_mountains)
            scene = MID_MTN;

        // Atmospheric haze at mountain base.

        if ((y >= 125) && (y < 135) &&
            dither)
            scene = FAR_MTN;

        // -------------------------------------
        // CITY GROUND
        // -------------------------------------

        if (y >= 140)
            scene = SNOW_MID;

        // -------------------------------------
        // DISTANT BUILDINGS
        // -------------------------------------

        if (far_building)
            scene = far_hash[0] ?
                    BUILDING_B : BUILDING_C;

        if (far_snow)
            scene = SNOW_LIGHT;

        if (far_window)
            scene = far_hash[1] ?
                    WINDOW_DIM : WINDOW_OFF;

        // -------------------------------------
        // CITY TOWER
        // -------------------------------------

        if (tower_body || tower_antenna)
            scene = BUILDING_A;

        if (tower_top)
            scene = WINDOW_DIM;

        if (tower_light)
            scene = 6'b11_00_00;

        // -------------------------------------
        // MIDDLE CITY
        // -------------------------------------

        if (mid_building)
            scene = mid_hash[0] ?
                    BUILDING_A : BUILDING_B;

        if (mid_snow)
            scene = SNOW_LIGHT;

        if (mid_window)
            scene = mid_window_lit ?
                    WINDOW_ON : WINDOW_OFF;

        // -------------------------------------
        // NEAR CITY
        // -------------------------------------

        if (near_building)
            scene = near_hash[0] ?
                    BUILDING_B : BUILDING_A;

        if (near_snow)
            scene = SNOW_LIGHT;

        if (near_window)
            scene = near_window_lit ?
                    WINDOW_ON : WINDOW_OFF;

        // -------------------------------------
        // STREET AND TRAFFIC
        // -------------------------------------

        if (street)
            scene = BUILDING_A;

        if (car_light)
            scene = SUN_LIGHT;

        if (car_tail)
            scene = 6'b10_00_00;

        // -------------------------------------
        // FOREGROUND SNOW
        // -------------------------------------

        if (foreground)
            scene = SNOW_MID;

        if (foreground_snow)
            scene = SNOW_LIGHT;

        if (foreground_shadow)
            scene = SNOW_DARK;

        // -------------------------------------
        // PINE TREES
        // -------------------------------------

        case (tree)
            3'd1: scene = TRUNK;
            3'd2: scene = TREE_DARK;
            3'd3: scene = TREE_LIGHT;
            3'd4: scene = SNOW_LIGHT;
            3'd5: scene = SNOW_MID;
            default: ;
        endcase

        // -------------------------------------
        // FALLING SNOW
        // -------------------------------------

        if (!ui_in[3]) begin

            if (snow_far)
                scene = SNOW_MID;

            if (snow_mid)
                scene = SNOW_LIGHT;

            if (snow_near)
                scene = SNOW_LIGHT;
        end

    end

    // =========================================
    // LIGHTING MODES
    //
    // 00 = Sunrise
    // 01 = Sunset
    // 10 = Overcast winter
    // 11 = Night
    // =========================================

    always @(*) begin

        rgb = scene;

        case (ui_in[1:0])

            // SUNRISE

            2'b00: begin
                rgb = scene;
            end

            // SUNSET

            2'b01: begin

                case (scene)

                    SKY_TOP:
                        rgb = 6'b01_00_10;

                    SKY_MID:
                        rgb = 6'b10_00_10;

                    SKY_LOW:
                        rgb = 6'b10_01_10;

                    SKY_WARM:
                        rgb = 6'b11_01_10;

                    SUN_DARK:
                        rgb = 6'b11_01_00;

                    SNOW_LIGHT:
                        rgb = 6'b11_10_11;

                    SNOW_MID:
                        rgb = 6'b10_01_10;

                    default:
                        rgb = scene;

                endcase
            end

            // OVERCAST

            2'b10: begin

                case (scene)

                    SKY_TOP:
                        rgb = 6'b01_01_01;

                    SKY_MID:
                        rgb = 6'b01_01_10;

                    SKY_LOW:
                        rgb = 6'b10_10_10;

                    SKY_WARM:
                        rgb = 6'b10_10_11;

                    SUN_DARK:
                        rgb = 6'b10_10_10;

                    default:
                        rgb = scene;

                endcase
            end

            // NIGHT

            2'b11: begin

                case (scene)

                    SKY_TOP:
                        rgb = 6'b00_00_01;

                    SKY_MID:
                        rgb = 6'b00_00_01;

                    SKY_LOW:
                        rgb = 6'b00_00_10;

                    SKY_WARM:
                        rgb = 6'b00_01_10;

                    SUN_DARK:
                        rgb = 6'b10_10_10;

                    WINDOW_DIM:
                        rgb = 6'b11_10_01;

                    SNOW_LIGHT:
                        rgb = 6'b10_10_11;

                    SNOW_MID:
                        rgb = 6'b01_01_10;

                    default:
                        rgb = scene;

                endcase
            end

        endcase

        // VGA blanking.

        if (!display_on)
            rgb = 6'b000000;

    end

endmodule

`default_nettype wire
