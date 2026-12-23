/*
 * Bouncing name: your name flies around a VGA monitor and changes color at every wall.
 *
 * Copyright (c) 2026 Thomas McDonagh
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module tt_um_tmcdonagh_bouncing_name (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    input  wire       ena,      // always 1 when the design is powered, so you can ignore it
    input  wire       clk,      // clock
    input  wire       rst_n     // reset_n - low to reset
);

  // ==========================================================================
  // Put your name here, then commit. Up to 12 characters: A-Z 0-9 space - ' . !
  localparam NAME = "THOMAS";
  // ==========================================================================

  // Colors are two bits each of red, green and blue.
  localparam [5:0] BLACK  = 6'b00_00_00;
  localparam [5:0] GRAY   = 6'b01_01_01;
  localparam [5:0] YELLOW = 6'b11_11_00;
  localparam [5:0] GREEN  = 6'b00_11_00;
  localparam [5:0] CYAN   = 6'b00_11_11;
  localparam [5:0] BLUE   = 6'b01_01_11;
  localparam [5:0] PINK   = 6'b11_00_11;
  localparam [5:0] ORANGE = 6'b11_01_00;

  // How big the name is. Every dot of a letter covers 4x4 pixels, so a letter is 32 pixels wide.
  localparam LETTERS = $bits(NAME) / 8;
  localparam [9:0] WIDTH = LETTERS * 32 - 4;  // the last dot of a letter is always empty
  localparam [9:0] HEIGHT = 32;

  // The furthest the name can go right and down on a 640x480 screen.
  localparam [9:0] X_MAX = 640 - WIDTH;
  localparam [9:0] Y_MAX = 480 - HEIGHT;

  // --------------------------------------------------------------------------
  // The monitor draws one pixel per clock, left to right and top to bottom.
  // This counts along: (pixel_x, pixel_y) is the pixel being drawn right now.

  wire hsync, vsync, visible;
  wire [9:0] pixel_x, pixel_y;

  hvsync_generator sync_generator (
      .clk(clk),
      .reset(~rst_n),
      .hsync(hsync),
      .vsync(vsync),
      .display_on(visible),
      .hpos(pixel_x),
      .vpos(pixel_y)
  );

  // High for one clock after each picture, 60 times a second. Things move then, out of sight.
  wire picture_done = (pixel_x == 0) && (pixel_y == 480);

  // --------------------------------------------------------------------------
  // Moving and bouncing

  // The switches can change at any moment, so let them settle for two clocks before using them.
  reg [1:0] switches, speed;
  always @(posedge clk) begin
    if (!rst_n) {speed, switches} <= 0;
    else {speed, switches} <= {switches, ui_in[1:0]};
  end
  wire [9:0] step = {8'd0, speed} + 1;  // 1 to 4 pixels per picture

  reg [9:0] x, y;  // the top left corner of the name
  reg going_right, going_down;

  wire hit_side = going_right ? (x + step >= X_MAX) : (x <= step);
  wire hit_top_or_bottom = going_down ? (y + step >= Y_MAX) : (y <= step);

  always @(posedge clk) begin
    if (!rst_n) begin
      x <= 0;
      y <= 0;
      going_right <= 1;
      going_down <= 1;
    end else if (picture_done) begin
      if (hit_side) begin
        x <= going_right ? X_MAX : 0;
        going_right <= !going_right;
      end else begin
        x <= going_right ? x + step : x - step;
      end

      if (hit_top_or_bottom) begin
        y <= going_down ? Y_MAX : 0;
        going_down <= !going_down;
      end else begin
        y <= going_down ? y + step : y - step;
      end
    end
  end

  // Every wall gives the next color. Hitting a corner exactly lights up the background for a second.
  reg [2:0] color;
  reg [6:0] flash;

  always @(posedge clk) begin
    if (!rst_n) begin
      color <= 0;
      flash <= 0;
    end else if (picture_done) begin
      if (hit_side || hit_top_or_bottom) color <= (color == 5) ? 0 : color + 1;

      if (hit_side && hit_top_or_bottom) flash <= 64;
      else if (flash != 0) flash <= flash - 1;
    end
  end

  reg [5:0] name_color;
  always @(*) begin
    case (color)
      0: name_color = YELLOW;
      1: name_color = GREEN;
      2: name_color = CYAN;
      3: name_color = BLUE;
      4: name_color = PINK;
      default: name_color = ORANGE;
    endcase
  end

  // --------------------------------------------------------------------------
  // Drawing

  // The dots of the whole name, one letter after the other. These never change, so they
  // become part of the chip itself.
  wire [16*64-1:0] dots;
  genvar i;
  generate
    for (i = 0; i < 16; i = i + 1) begin : each_letter
      if (i < LETTERS) begin : used
        // The first character of a Verilog string has the highest bits.
        letter #(.CHAR(NAME[(LETTERS-1-i)*8+:8])) shape (.picture(dots[i*64+:64]));
      end else begin : unused
        assign dots[i*64+:64] = 64'd0;
      end
    end
  endgenerate

  // Drawing takes two steps of one clock each, so that each step is short enough for 25 MHz.
  // Step 1: where in the name is this pixel?
  wire [9:0] from_left = pixel_x - x;  // left of the name this wraps round to a big number
  wire [9:0] from_top = pixel_y - y;

  reg in_name, visible_1, hsync_1, vsync_1;
  reg [3:0] which_letter;
  reg [2:0] row, column;

  always @(posedge clk) begin
    if (!rst_n) begin
      {in_name, visible_1, which_letter, row, column} <= 0;
    end else begin
      in_name <= (from_left < WIDTH) && (from_top < HEIGHT);
      which_letter <= from_left[8:5];
      column <= from_left[4:2];
      row <= from_top[4:2];
      visible_1 <= visible;
    end
  end

  // Step 2: which color is it?
  // Each letter has its top left dot in its highest bit, so count down from 63.
  wire dot = dots[{which_letter, 6'd63 - {row, column}}];

  reg [5:0] rgb;
  always @(posedge clk) begin
    if (!rst_n) begin
      rgb <= BLACK;
      {hsync_1, vsync_1} <= 2'b11;
    end else begin
      if (!visible_1) rgb <= BLACK;  // monitors need black outside the picture
      else if (in_name && dot) rgb <= name_color;
      else rgb <= (flash != 0) ? GRAY : BLACK;

      // The sync signals have to be as late as the colors.
      hsync_1 <= hsync;
      vsync_1 <= vsync;
    end
  end

  // --------------------------------------------------------------------------
  // Pins of the Tiny VGA Pmod
  wire [1:0] red, green, blue;
  assign {red, green, blue} = rgb;
  assign uo_out = {hsync_1, blue[0], green[0], red[0], vsync_1, blue[1], green[1], red[1]};

  // The bidirectional pins aren't used.
  assign uio_out = 0;
  assign uio_oe  = 0;
  wire _unused = &{ena, uio_in, ui_in[7:2], 1'b0};

endmodule
