# Bouncing Ball

The same small app written in three languages: **Haskell**, **Common Lisp** and **Lean**. Each one opens an 800×600 window with a yellow ball on a black background. Whenever the ball hits a wall, it heads off in a new random direction away from that wall.

| Folder | Language | Graphics |
|---|---|---|
| [`haskell/`](haskell/) | Haskell (GHC 9.10) | [gloss](https://hackage.haskell.org/package/gloss) |
| [`lisp/`](lisp/) | Common Lisp (SBCL) | SDL2, called directly from Lisp |
| [`lean/`](lean/) | Lean 4 | SDL2, through a small C file |

All three use the same settings: speed 300 pixels per second, radius 25. Press **Esc** or close the window to quit.

## Running each version

These instructions are for macOS with [Homebrew](https://brew.sh) on Apple Silicon.

### Haskell
Install GHC and cabal with [GHCup](https://www.haskell.org/ghcup/), then:
```sh
cd haskell
cabal run
```

### Common Lisp
```sh
brew install sbcl sdl2
cd lisp
sbcl --script bouncing-ball.lisp
```
The script loads SDL2 from `/opt/homebrew/lib/libSDL2.dylib`. On another setup, change that path at the top of the file.

### Lean
Install Lean with [elan](https://github.com/leanprover/elan) (`brew install elan-init`), then:
```sh
brew install sdl2
cd lean
lake exe bouncing
```

## How the versions compare

### At a glance

| | Haskell | Common Lisp | Lean |
|---|---|---|---|
| Lines of code | 71 | 133 | ~240 (130 Lean + 84 C + 23 build) |
| Files | 1 (+ `.cabal`) | 1 | 6 |
| Graphics | gloss library | SDL2, called directly from Lisp | SDL2, through a small C file |
| Who runs the frame loop | gloss | your code | your code |
| Ball state | replaced each frame | changed in place | replaced each frame |
| Random numbers | generator kept in the state | global generator | generator kept in the state |
| Type checking | when compiling | while running | when compiling |
| Build/run | `cabal run` | `sbcl --script` (no build step) | `lake exe bouncing` |
| Extra setup | download gloss + random | none | install Lean, write C bridge, fix thread issue |

### 1. The ball logic is nearly identical
The bounce rule (stay inside the walls, pick a random angle, flip it away from the wall that was hit) reads almost the same in all three:

```haskell
-- Haskell
vx' | hitX = negate (signum x) * abs rx
    | otherwise = rx
```
```lisp
;; Lisp
(setf (ball-vx ball) (if hit-x (* (- (signum x)) (abs rx)) rx))
```
```lean
-- Lean
vx := if hitX then -(sign w.x) * rx.abs else rx
```

Haskell and Lean look alike because they think alike: `bounce` takes a ball and returns a new one, and the random generator comes back as part of the result. In Lisp, `bounce` changes the existing ball, and the random generator sits in a global variable.

### 2. How each one reaches the screen
This is where most of the difference in size comes from.

- **Haskell:** the gloss library handles the window, timing, the frame loop and circle drawing. You write three functions (start state, draw, update) and hand them to `simulate`.
- **Lisp:** SBCL can call C libraries directly, so the Lisp file declares each SDL function itself. The cost is that key presses are read from fixed byte positions in SDL's data, which would break silently if SDL changed.
- **Lean:** Lean can call C functions that follow its own conventions, but it can't call arbitrary ones like SDL's. So `c/sdl_shim.c` wraps each SDL call in a form Lean understands. The C file uses SDL's own headers, so it doesn't have Lisp's byte-position risk.

SDL2 has no "filled circle" function, so the Lisp and Lean versions both draw the ball as a stack of horizontal lines.

### 3. Problems that came up on macOS
Each language needed its own workaround to get along with macOS graphics:

| | Problem | Fix |
|---|---|---|
| Haskell | none | gloss handled it |
| Lisp | macOS graphics code can trigger floating-point errors that SBCL treats as crashes | turn those errors off around the program (`with-float-traps-masked`) |
| Lean | Lean runs programs on a background thread, but macOS only allows windows on the main thread | set `LEAN_MAIN_USE_THREAD=0` automatically at startup |

### 4. When mistakes get caught
- **Haskell and Lean** check types when compiling, so a whole category of mistakes can't reach the running program. Both built correctly on the first try.
- **Lisp** checks types while running. A missing package prefix (`sb-sys:`) was only caught after the window had already opened. On the other hand, you can change code while it runs, which neither of the others can.

### 5. Code style
- **Haskell** is the most concise. Pattern guards (`| hitX = ...`) and a high-level library keep it short.
- **Lisp** puts everything in one flat file with plenty of brackets. It's easy to follow from top to bottom, but much of it is low-level setup.
- **Lean** reads like Haskell with a slightly different syntax. It also supports `while` loops and `let mut` variables inside `do` blocks, which the circle drawing uses. Lean is mainly known as a tool for mathematical proofs, though it works as an ordinary programming language too, as this app shows.

### Which to pick for this kind of app
- **Haskell:** the shortest and safest code, thanks to a library built for exactly this.
- **Lisp:** the quickest to try ideas in. It needs no build step, and you can change code while it runs.
- **Lean:** works, but it has the most setup because its graphics libraries are less developed. It makes the most sense if you also want to prove things about your code, such as that the ball always stays inside the window.
