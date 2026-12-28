// A thin bridge between Lean and SDL2.
// Lean calls these functions through @[extern] declarations in Bouncing/SDL.lean.

#include <lean/lean.h>
#include <SDL2/SDL.h>

#include <stdlib.h>

// By default the Lean runtime runs `main` on a separate thread (to give it a
// bigger stack). macOS only allows windows on the real main thread, so tell
// Lean to stay on it. This runs before `main`; a value already set wins.
__attribute__((constructor))
static void keep_lean_on_main_thread(void) {
  setenv("LEAN_MAIN_USE_THREAD", "0", 0);
}

static SDL_Window *window = NULL;
static SDL_Renderer *renderer = NULL;

static lean_obj_res io_unit(void) {
  return lean_io_result_mk_ok(lean_box(0));
}

static lean_obj_res io_sdl_error(const char *what) {
  char msg[512];
  SDL_snprintf(msg, sizeof msg, "%s failed: %s", what, SDL_GetError());
  return lean_io_result_mk_error(lean_mk_io_user_error(lean_mk_string(msg)));
}

lean_obj_res lean_sdl_init(uint32_t w, uint32_t h, b_lean_obj_arg title, lean_obj_arg world) {
  if (SDL_Init(SDL_INIT_VIDEO) != 0) return io_sdl_error("SDL_Init");
  window = SDL_CreateWindow(lean_string_cstr(title),
                            SDL_WINDOWPOS_CENTERED, SDL_WINDOWPOS_CENTERED,
                            (int)w, (int)h, SDL_WINDOW_SHOWN);
  if (!window) return io_sdl_error("SDL_CreateWindow");
  renderer = SDL_CreateRenderer(window, -1,
                                SDL_RENDERER_ACCELERATED | SDL_RENDERER_PRESENTVSYNC);
  if (!renderer) return io_sdl_error("SDL_CreateRenderer");
  return io_unit();
}

lean_obj_res lean_sdl_quit(lean_obj_arg world) {
  if (renderer) SDL_DestroyRenderer(renderer);
  if (window) SDL_DestroyWindow(window);
  renderer = NULL;
  window = NULL;
  SDL_Quit();
  return io_unit();
}

// Drain pending events; true if the window was closed or Esc was pressed.
lean_obj_res lean_sdl_quit_requested(lean_obj_arg world) {
  SDL_Event e;
  int quit = 0;
  while (SDL_PollEvent(&e)) {
    if (e.type == SDL_QUIT) quit = 1;
    if (e.type == SDL_KEYDOWN && e.key.keysym.sym == SDLK_ESCAPE) quit = 1;
  }
  return lean_io_result_mk_ok(lean_box(quit));
}

lean_obj_res lean_sdl_set_color(uint8_t r, uint8_t g, uint8_t b, uint8_t a, lean_obj_arg world) {
  SDL_SetRenderDrawColor(renderer, r, g, b, a);
  return io_unit();
}

lean_obj_res lean_sdl_clear(lean_obj_arg world) {
  SDL_RenderClear(renderer);
  return io_unit();
}

lean_obj_res lean_sdl_draw_line(double x1, double y1, double x2, double y2, lean_obj_arg world) {
  SDL_RenderDrawLine(renderer, (int)x1, (int)y1, (int)x2, (int)y2);
  return io_unit();
}

lean_obj_res lean_sdl_present(lean_obj_arg world) {
  SDL_RenderPresent(renderer);
  return io_unit();
}

lean_obj_res lean_sdl_ticks(lean_obj_arg world) {
  return lean_io_result_mk_ok(lean_box_uint32(SDL_GetTicks()));
}
