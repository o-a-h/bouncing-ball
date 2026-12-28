/-! Lean declarations for the C functions in `c/sdl_shim.c`. -/

namespace Bouncing.SDL

/-- Open a window of the given size. -/
@[extern "lean_sdl_init"]
opaque init (w h : UInt32) (title : @& String) : IO Unit

/-- Close the window and shut SDL down. -/
@[extern "lean_sdl_quit"]
opaque quit : IO Unit

/-- True once the window has been closed or Esc pressed. -/
@[extern "lean_sdl_quit_requested"]
opaque quitRequested : IO Bool

@[extern "lean_sdl_set_color"]
opaque setColor (r g b a : UInt8) : IO Unit

@[extern "lean_sdl_clear"]
opaque clear : IO Unit

@[extern "lean_sdl_draw_line"]
opaque drawLine (x1 y1 x2 y2 : Float) : IO Unit

@[extern "lean_sdl_present"]
opaque present : IO Unit

/-- Milliseconds since SDL started. -/
@[extern "lean_sdl_ticks"]
opaque ticks : IO UInt32

end Bouncing.SDL
