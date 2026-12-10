<!---

This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.

You can also include images in this folder and reference them in the markdown. Each image must be less than
512 kb in size, and the combined size of all images must be less than 1 MB.
-->


# Snowy Mountain Town — Winter Sunrise

Snowy Mountain Town is a standalone animated pixel-art graphics chip inspired
by nostalgic Japanese landscapes and retro 1980s video games.

The design generates a snowy cityscape viewed from a mountain,
featuring a soft winter sunrise, distant snow-covered mountains,
glowing city windows, pine trees and animated snowfall.

## How it works

The design generates a 640 x 480 VGA video signal using a
25.175 MHz input clock. An internal virtual resolution of
320 x 240 creates a retro pixel-art appearance.

The entire scene is rendered procedurally using digital logic.
Each pixel's colour is calculated in real time based on its
horizontal and vertical coordinates.

The design does not require a framebuffer, external memory,
stored images or an external processor.

### Graphics features

- Dithered pastel sky and a dim winter sun.
- Multiple layers of snow-covered mountains.
- Procedurally generated buildings of varying heights.
- Illuminated city windows that change over time.
- A city tower with a blinking indicator light.
- Moving vehicle lights along a distant street.
- Snow-covered pine trees in the foreground.
- Three layers of animated snowfall.
- Slowly drifting clouds.
- Four selectable lighting modes.

### Animation

An internal frame counter advances once per VGA frame.
This counter controls the movement of snowflakes, clouds,
vehicle lights and changes in building illumination.

Snowflakes move at different speeds to create an impression
of depth within the landscape.

### Colour generation

The design uses two bits per RGB colour channel, providing
64 possible hardware colours.

Spatial dithering is used to approximate additional shades
and create softer transitions between colours.

### Lighting modes

| UI[1] | UI[0] | Lighting mode |
|-------|-------|---------------|
| 0     | 0     | Winter sunrise |
| 0     | 1     | Winter sunset |
| 1     | 0     | Overcast winter |
| 1     | 1     | Night |

## How to test

1. Connect a Tiny VGA PMOD to the dedicated output pins.
2. Connect the VGA adapter to a compatible monitor.
3. Supply a 25.175 MHz clock to the design.
4. Enable the project and reset the design.
5. Set all dedicated input pins to LOW.
6. Observe the animated winter sunrise scene.

### Testing the controls

Change the input switches to test the following features:

| Input | Function |
|-------|----------|
| UI[0] | Lighting mode selection bit 0 |
| UI[1] | Lighting mode selection bit 1 |
| UI[2] | Pause animation when HIGH |
| UI[3] | Disable snowfall when HIGH |
| UI[4] | Unused |
| UI[5] | Unused |
| UI[6] | Unused |
| UI[7] | Unused |

Verify that:

- A stable cityscape is displayed on the monitor.
- Snowflakes fall continuously across the screen.
- Clouds and vehicle lights move over time.
- The lighting modes change when UI[0] and UI[1] are toggled.
- Animation stops when UI[2] is HIGH.
- Animation resumes when UI[2] returns to LOW.
- Snowfall disappears when UI[3] is HIGH.
- Snowfall returns when UI[3] returns to LOW.

### VGA output pinout

| Output | Signal |
|--------|--------|
| UO[0] | Red MSB |
| UO[1] | Green MSB |
| UO[2] | Blue MSB |
| UO[3] | Vertical sync |
| UO[4] | Red LSB |
| UO[5] | Green LSB |
| UO[6] | Blue LSB |
| UO[7] | Horizontal sync |

## External hardware

- Tiny Tapeout demonstration board.
- Tiny VGA PMOD or compatible VGA adapter.
- VGA-compatible monitor.
- VGA cable.

No external RAM, microcontroller or graphics processor
is required for rendering.

## Technical specifications

| Parameter | Specification |
|-----------|---------------|
| Hardware description language | Verilog |
| Input clock | 25.175 MHz |
| VGA resolution | 640 x 480 |
| Internal pixel resolution | 320 x 240 |
| Target refresh rate | Approximately 60 Hz |
| Colour depth | 6 bits |
| Hardware colours | 64 |
| Rendering method | Procedural |
| Framebuffer | None |
| External memory | None |

## Verification status

The original VGA example's automated reference tests have
been bypassed because the original reference images do not
represent this design.

Functional simulation, physical design validation and
hardware testing are required to confirm correct operation.
