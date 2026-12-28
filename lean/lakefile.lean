import Lake
open Lake DSL System

package bouncing where
  -- Link against Homebrew's SDL2
  moreLinkArgs := #["-L/opt/homebrew/lib", "-lSDL2"]

lean_lib Bouncing

@[default_target]
lean_exe bouncing where
  root := `Main

/-- Compile the C bridge to SDL2. -/
target sdl_shim.o pkg : FilePath := do
  let oFile := pkg.buildDir / "c" / "sdl_shim.o"
  let srcJob ← inputTextFile <| pkg.dir / "c" / "sdl_shim.c"
  let weakArgs := #["-I", (← getLeanIncludeDir).toString, "-I/opt/homebrew/include"]
  buildO oFile srcJob weakArgs #["-fPIC", "-O2"] "cc"

extern_lib libsdlshim pkg := do
  let shimO ← sdl_shim.o.fetch
  buildStaticLib (pkg.staticLibDir / nameToStaticLib "sdlshim") #[shimO]
