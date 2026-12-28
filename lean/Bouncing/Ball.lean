import Bouncing.SDL

namespace Bouncing

-- Window and ball settings
def width : Nat := 800
def height : Nat := 600
def radius : Float := 25
def speed : Float := 300 -- pixels per second

def pi : Float := 3.141592653589793

/-- The ball's position, velocity, and a random generator for new directions. -/
structure World where
  x : Float
  y : Float
  vx : Float
  vy : Float
  gen : StdGen

/-- A velocity of length `speed` in a random direction. -/
def randomVelocity (g : StdGen) : Float × Float × StdGen :=
  let (n, g') := randNat g 0 1000000
  let angle := n.toFloat / 1000000 * 2 * pi
  (speed * Float.cos angle, speed * Float.sin angle, g')

/-- The ball starts in the centre, heading in a random direction. -/
def World.initial (g : StdGen) : World :=
  let (vx, vy, g') := randomVelocity g
  { x := 0, y := 0, vx, vy, gen := g' }

def clamp (lo hi v : Float) : Float := max lo (min hi v)

def sign (v : Float) : Float :=
  if v < 0 then -1 else if v > 0 then 1 else 0

/-- When the ball hits a wall, send it off in a new random direction
that points away from that wall. -/
def bounce (w : World) : World :=
  let maxX := width.toFloat / 2 - radius
  let maxY := height.toFloat / 2 - radius
  let hitX : Bool := w.x.abs >= maxX
  let hitY : Bool := w.y.abs >= maxY
  if !(hitX || hitY) then w
  else
    let (rx, ry, g') := randomVelocity w.gen
    { x := clamp (-maxX) maxX w.x
      y := clamp (-maxY) maxY w.y
      -- Flip the random direction so it moves away from any wall it touched
      vx := if hitX then -(sign w.x) * rx.abs else rx
      vy := if hitY then -(sign w.y) * ry.abs else ry
      gen := g' }

/-- Move the ball forward by `dt` seconds. -/
def step (dt : Float) (w : World) : World :=
  bounce { w with x := w.x + w.vx * dt, y := w.y + w.vy * dt }

/-- Draw a filled circle as a stack of horizontal lines. -/
def drawFilledCircle (cx cy r : Float) : IO Unit := do
  let ri := r.round
  let mut dy := -ri
  while dy <= ri do
    let half := (Float.sqrt (max 0 (r * r - dy * dy))).round
    SDL.drawLine (cx - half) (cy + dy) (cx + half) (cy + dy)
    dy := dy + 1

def draw (w : World) : IO Unit := do
  SDL.setColor 0 0 0 255 -- black background
  SDL.clear
  SDL.setColor 255 255 0 255 -- yellow ball
  -- Ball coordinates are centred on the window; SDL's origin is top-left,
  -- and its y axis points down.
  drawFilledCircle (width.toFloat / 2 + w.x) (height.toFloat / 2 - w.y) radius
  SDL.present

end Bouncing
