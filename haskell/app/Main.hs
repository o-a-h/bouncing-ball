module Main (main) where

import Graphics.Gloss
import Graphics.Gloss.Interface.Pure.Simulate (ViewPort)
import System.Random (StdGen, newStdGen, randomR)

-- Window and ball settings
width, height :: Int
width = 800
height = 600

radius, speed :: Float
radius = 25
speed = 300 -- pixels per second

-- The ball's position, velocity, and a random generator for new directions
data World = World
  { pos :: (Float, Float)
  , vel :: (Float, Float)
  , gen :: StdGen
  }

main :: IO ()
main = do
  g <- newStdGen
  let (angle, g') = randomAngle g
  simulate
    (InWindow "Bouncing Ball" (width, height) (100, 100))
    black
    60
    (World (0, 0) (velocityFrom angle) g')
    draw
    step

-- A random direction in radians
randomAngle :: StdGen -> (Float, StdGen)
randomAngle = randomR (0, 2 * pi)

velocityFrom :: Float -> (Float, Float)
velocityFrom a = (speed * cos a, speed * sin a)

draw :: World -> Picture
draw w = uncurry translate (pos w) (color yellow (circleSolid radius))

step :: ViewPort -> Float -> World -> World
step _ dt w = bounce (w { pos = (x + vx * dt, y + vy * dt) })
  where
    (x, y) = pos w
    (vx, vy) = vel w

-- When the ball hits a wall, send it off in a new random direction
-- that points away from that wall.
bounce :: World -> World
bounce w
  | not (hitX || hitY) = w
  | otherwise = w { pos = (cx, cy), vel = (vx', vy'), gen = g' }
  where
    (x, y) = pos w
    maxX = fromIntegral width / 2 - radius
    maxY = fromIntegral height / 2 - radius
    hitX = abs x >= maxX
    hitY = abs y >= maxY
    cx = max (-maxX) (min maxX x)
    cy = max (-maxY) (min maxY y)
    (a, g') = randomAngle (gen w)
    (rx, ry) = velocityFrom a
    -- Flip the random direction so it moves away from any wall it touched
    vx' | hitX = negate (signum x) * abs rx
        | otherwise = rx
    vy' | hitY = negate (signum y) * abs ry
        | otherwise = ry
