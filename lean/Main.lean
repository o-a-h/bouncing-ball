import Bouncing

open Bouncing

/-- Run one frame at a time until the window is closed or Esc is pressed. -/
partial def loop (w : World) (last : UInt32) : IO Unit := do
  if ← SDL.quitRequested then return
  let now ← SDL.ticks
  -- cap dt so a stalled frame doesn't teleport the ball
  let dt := min 0.05 ((now - last).toNat.toFloat / 1000)
  let w := step dt w
  draw w
  loop w now

def main : IO Unit := do
  SDL.init width.toUInt32 height.toUInt32 "Bouncing Ball"
  let seed ← IO.monoNanosNow
  try
    loop (World.initial (mkStdGen seed)) (← SDL.ticks)
  finally
    SDL.quit
