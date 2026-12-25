#include "MetalFXPresenter.h"

#include <SDL.h>
#include <SDL_metal.h>
#include <QuartzCore/CAMetalLayer.h>

#include <cstdlib>
#include <string_view>

namespace onsyuri_metalfx {

namespace {

using yoghourt_spatial::ScalerMode;

std::string_view environmentValue(const char *name) {
    const char *value = std::getenv(name);
    return value ? value : "";
}

ScalerMode scalerMode() {
    const std::string_view value = environmentValue("YOGHOURT_SPATIAL_SCALER");
    if (value.empty() || value == "linear") return ScalerMode::linear;
    if (value == "cunny") return ScalerMode::cuNNy;
    if (value == "cunny+metalfx") return ScalerMode::cuNNyPlusMetalFX;
    return ScalerMode::metalFX;
}

bool isBGRA8(const SDL_Surface *surface) {
    return surface && surface->format->format == SDL_PIXELFORMAT_ARGB8888;
}

yoghourt_spatial::CPUFrame frameView(const SDL_Surface *surface) {
    return {surface->pixels, surface->w, surface->h, static_cast<size_t>(surface->pitch),
            yoghourt_spatial::PixelFormat::bgra8Unorm};
}

} // namespace

void *createView(SDL_Window *window) {
    if (environmentValue("YOGHOURT_SPATIAL_SCALER").empty() &&
        environmentValue("YOGHOURT_SKIP_BRIGHTNESS").empty()) {
        return nullptr;
    }
    void *view = SDL_Metal_CreateView(window);
    if (!view) SDL_Log("[SpatialPresenter] disabled: SDL_Metal_CreateView failed: %s", SDL_GetError());
    return view;
}

std::unique_ptr<yoghourt_spatial::Presenter> createPresenter(void *metal_view, int game_width, int game_height) {
    if (!metal_view) return nullptr;
    yoghourt_spatial::Options options;
    options.scaler = scalerMode();
    options.enableOverlayMask = true;
    return std::make_unique<yoghourt_spatial::Presenter>(
        SDL_Metal_GetLayer(metal_view), game_width, game_height, options);
}

bool present(yoghourt_spatial::Presenter &presenter, const SDL_Surface *frame, const SDL_Surface *text_layer) {
    if (!isBGRA8(frame)) return false;
    if (!isBGRA8(text_layer)) return presenter.present(frameView(frame));
    const auto mask = frameView(text_layer);
    return presenter.present(frameView(frame), &mask);
}

} // namespace onsyuri_metalfx
