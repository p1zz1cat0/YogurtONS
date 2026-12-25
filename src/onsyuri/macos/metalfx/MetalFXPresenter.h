// SDL adapter for Yoghourt's shared SpatialPresenter (macOS only).

#ifndef ONSYURI_METALFX_PRESENTER_H
#define ONSYURI_METALFX_PRESENTER_H

#include <YoghourtSpatialPresenter.h>

#include <memory>

struct SDL_Window;
struct SDL_Surface;

namespace onsyuri_metalfx {

// Create the Metal view when the launch environment needs the presenter.
// Return null in all other cases. Call this before SDL_CreateRenderer, so that
// SDL's Metal renderer uses the same view. SDL owns the view.
void *createView(SDL_Window *window);

// Return null when `metal_view` is null.
std::unique_ptr<yoghourt_spatial::Presenter> createPresenter(void *metal_view, int game_width, int game_height);

// Return false when SDL must present the frame. The alpha of `text_layer`
// keeps the upscaler away from text; the layer can be null.
bool present(yoghourt_spatial::Presenter &presenter, const SDL_Surface *frame, const SDL_Surface *text_layer);

} // namespace onsyuri_metalfx

#endif // ONSYURI_METALFX_PRESENTER_H
