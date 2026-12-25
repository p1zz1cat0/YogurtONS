#pragma once

struct SDL_Window;

namespace onsyuri_video {

// Call on the SDL main thread with a UTF-8 path to a loose local file.
// Return 1 to quit the script; return 0 after completion, skip, or failure.
int play(SDL_Window *window, const char *path, bool allowSkip, bool loop,
         int volume);

} // namespace onsyuri_video
