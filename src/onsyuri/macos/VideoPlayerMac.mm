#include "VideoPlayerMac.h"

#import <AppKit/AppKit.h>
#import <AVFoundation/AVFoundation.h>
#include <SDL.h>
#include <SDL_syswm.h>
#include <algorithm>

// Pass pointer input to the SDL view below this overlay.
@interface ONSVideoOverlay : NSView
@end

@implementation ONSVideoOverlay
- (CALayer *)makeBackingLayer { return [AVPlayerLayer layer]; }
- (NSView *)hitTest:(NSPoint)point { return nil; }
@end

namespace onsyuri_video {
namespace {

struct Input {
    Uint32 windowID;
    bool allowSkip;
    bool skip;
    bool quit;
};

int SDLCALL filterInput(void *userdata, SDL_Event *event) {
    Input &input = *static_cast<Input *>(userdata);
    if (event->type == SDL_QUIT ||
        (event->type == SDL_WINDOWEVENT &&
         event->window.windowID == input.windowID &&
         event->window.event == SDL_WINDOWEVENT_CLOSE)) {
        input.quit = true;
        return 0;
    }
    if (event->type >= SDL_KEYDOWN && event->type <= SDL_TEXTINPUT &&
        event->key.windowID == input.windowID) {
        if (event->type == SDL_KEYUP)
            input.skip |= input.allowSkip;
        return 0;
    }
    if (event->type >= SDL_MOUSEMOTION && event->type <= SDL_MOUSEWHEEL &&
        event->motion.windowID == input.windowID) {
        if (event->type == SDL_MOUSEBUTTONUP)
            input.skip |= input.allowSkip;
        return 0;
    }
    // Keep engine timers, audio notifications, and window updates queued.
    return 1;
}

} // namespace

int play(SDL_Window *window, const char *path, bool allowSkip, bool loop,
         int volume) {
    @autoreleasepool {
        SDL_SysWMinfo info;
        SDL_VERSION(&info.version);
        if (![NSThread isMainThread] || !window || !path ||
            !SDL_GetWindowWMInfo(window, &info) ||
            info.subsystem != SDL_SYSWM_COCOA) {
            SDL_LogError(SDL_LOG_CATEGORY_APPLICATION,
                         "[VideoPlayer] Invalid macOS window or thread");
            return 0;
        }
        NSString *filename = [NSString stringWithUTF8String:path];
        BOOL directory = NO;
        if (!filename || ![NSFileManager.defaultManager fileExistsAtPath:filename
                                                            isDirectory:&directory] ||
            directory) {
            SDL_LogError(SDL_LOG_CATEGORY_APPLICATION,
                         "[VideoPlayer] Local video file not found: %s", path);
            return 0;
        }

        NSView *host = info.info.cocoa.window.contentView;
        AVPlayerItem *item = [AVPlayerItem playerItemWithURL:
                             [NSURL fileURLWithPath:filename]];
        AVPlayer *player = [AVPlayer playerWithPlayerItem:item];
        player.volume = std::max(0, std::min(volume, 100)) / 100.0f;
        player.actionAtItemEnd = AVPlayerActionAtItemEndPause;

        ONSVideoOverlay *overlay = [[ONSVideoOverlay alloc] initWithFrame:host.bounds];
        overlay.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
        overlay.wantsLayer = YES;
        AVPlayerLayer *layer = (AVPlayerLayer *)overlay.layer;
        layer.player = player;
        layer.videoGravity = AVLayerVideoGravityResizeAspect;
        layer.backgroundColor = NSColor.blackColor.CGColor;
        [host addSubview:overlay positioned:NSWindowAbove relativeTo:nil];

        __block bool ended = false;
        __block NSError *failure = nil;
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        id endObserver = [center addObserverForName:AVPlayerItemDidPlayToEndTimeNotification
                                            object:item queue:NSOperationQueue.mainQueue
                                        usingBlock:^(NSNotification *) { ended = true; }];
        id failureObserver = [center addObserverForName:AVPlayerItemFailedToPlayToEndTimeNotification
                                                object:item queue:NSOperationQueue.mainQueue
                                            usingBlock:^(NSNotification *note) {
            failure = note.userInfo[AVPlayerItemFailedToPlayToEndTimeErrorKey];
            if (!failure) failure = [NSError errorWithDomain:@"ONSVideo" code:1 userInfo:nil];
        }];
        Input input{SDL_GetWindowID(window), allowSkip, false, false};
        const Uint64 started = SDL_GetTicks64();
        [player play];
        SDL_Log("[VideoPlayer] Playing %s (skip=%d loop=%d)", path, allowSkip, loop);

        while (!input.quit && !input.skip) {
            @autoreleasepool {
                SDL_PumpEvents();
                SDL_FilterEvents(filterInput, &input);
                if (input.quit || input.skip) break;
                if (item.status == AVPlayerItemStatusFailed ||
                    player.status == AVPlayerStatusFailed || failure) {
                    SDL_LogError(SDL_LOG_CATEGORY_APPLICATION,
                                 "[VideoPlayer] Playback failed: %s",
                                 (failure ?: item.error ?: player.error).description.UTF8String);
                    break;
                }
                if (ended) {
                    if (!loop) break;
                    ended = false;
                    [player seekToTime:kCMTimeZero toleranceBefore:kCMTimeZero
                        toleranceAfter:kCMTimeZero];
                    [player play];
                }
                if (item.status == AVPlayerItemStatusUnknown &&
                    SDL_GetTicks64() - started > 15000) {
                    SDL_LogError(SDL_LOG_CATEGORY_APPLICATION,
                                 "[VideoPlayer] Timed out loading %s", path);
                    break;
                }
                [NSRunLoop.currentRunLoop runUntilDate:
                    [NSDate dateWithTimeIntervalSinceNow:0.01]];
            }
        }

        [player pause];
        [center removeObserver:endObserver];
        [center removeObserver:failureObserver];
        layer.player = nil;
        [player replaceCurrentItemWithPlayerItem:nil];
        [overlay removeFromSuperview];
        SDL_Log("[VideoPlayer] Finished %s (%s)", path,
                input.quit ? "quit" : input.skip ? "skip" : "end/error");
        return input.quit ? 1 : 0;
    }
}

} // namespace onsyuri_video
