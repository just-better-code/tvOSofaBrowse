#import "BrowserVLCCompressor.h"
#import <TVVLCKit/TVVLCKit.h>

#import "BrowserVLCCoreCompat.h"
#include <dlfcn.h>
#include <stdlib.h>
#include <string.h>

// The selector is declared in the framework's private VLCLibVLCBridging.h.
// Do not import its unrelated internals or access media-player struct fields.
@interface VLCMediaPlayer (BrowserCompressorCore)
@property (nonatomic, readonly) void *libVLCMediaPlayer;
@end

static BOOL BrowserVLCLoadCore(BrowserVLCCore *core) {
    core->create = (int (*)(BrowserVLCObject *, const char *, int))dlsym(RTLD_DEFAULT, "var_Create");
    core->type = (int (*)(BrowserVLCObject *, const char *))dlsym(RTLD_DEFAULT, "var_Type");
    core->set = (int (*)(BrowserVLCObject *, const char *, int, BrowserVLCValue))dlsym(RTLD_DEFAULT, "var_SetChecked");
    core->get = (int (*)(BrowserVLCObject *, const char *, int, BrowserVLCValue *))dlsym(RTLD_DEFAULT, "var_GetChecked");
    core->children = (BrowserVLCList *(*)(BrowserVLCObject *))dlsym(RTLD_DEFAULT, "vlc_list_children");
    core->releaseList = (void (*)(BrowserVLCList *))dlsym(RTLD_DEFAULT, "vlc_list_release");
    return core->create && core->type && core->set && core->get && core->children && core->releaseList;
}

static BOOL BrowserVLCHasType(BrowserVLCCore core, BrowserVLCObject *object, const char *name, int type) {
    return (core.type(object, name) & BrowserVLCVariableTypeMask) == type;
}

static BOOL BrowserVLCSetFloat(BrowserVLCCore core, BrowserVLCObject *object, const char *name, float number) {
    int type = core.type(object, name);
    if (type == 0 && core.create(object, name, BrowserVLCVariableFloat) != 0) return NO;
    if (!BrowserVLCHasType(core, object, name, BrowserVLCVariableFloat)) return NO;
    BrowserVLCValue value = {0}, stored = {0};
    value.f_float = number;
    return core.set(object, name, BrowserVLCVariableFloat, value) == 0 &&
        core.get(object, name, BrowserVLCVariableFloat, &stored) == 0 && stored.f_float == number;
}

static BOOL BrowserVLCAppendCompressor(BrowserVLCCore core, BrowserVLCObject *object) {
    BrowserVLCValue previous = {0};
    if (core.get(object, "audio-filter", BrowserVLCVariableString, &previous) != 0) return NO;
    NSString *chain = previous.psz_string ? [NSString stringWithUTF8String:previous.psz_string] : @"";
    free(previous.psz_string);
    if (!chain) return NO;
    NSArray *filters = [chain componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@" :"]];
    if (![filters containsObject:@"compressor"]) chain = chain.length ? [chain stringByAppendingString:@":compressor"] : @"compressor";
    BrowserVLCValue value = {0}, stored = {0};
    value.psz_string = (char *)chain.UTF8String;
    if (core.set(object, "audio-filter", BrowserVLCVariableString, value) != 0) return NO;
    if (core.get(object, "audio-filter", BrowserVLCVariableString, &stored) != 0) return NO;
    BOOL matches = stored.psz_string && [chain isEqualToString:[NSString stringWithUTF8String:stored.psz_string]];
    free(stored.psz_string);
    return matches;
}

static BOOL BrowserVLCConfigureCompressor(VLCMediaPlayer *player) {
    // Accept only the archive revision or the locally inspected binary build.
    // A library update needs a new source/ABI review, not relaxed matching.
    NSString *revision = player.libraryInstance.changeset;
    BOOL known = [revision containsString:@"79128878"] || [revision isEqualToString:@"3.0.23-2-47-g738f288a1c"];
    if (!known || ![player.libraryInstance.version hasPrefix:@"3.0."]) return NO;
    BrowserVLCCore core = {0};
    if (!BrowserVLCLoadCore(&core)) return NO;
    if (![player respondsToSelector:@selector(libVLCMediaPlayer)]) return NO;
    BrowserVLCObject *object = player.libVLCMediaPlayer;
    if (!object || !BrowserVLCHasType(core, object, "audio-filter", BrowserVLCVariableString)) return NO;

    // media_player_new already created an aout. Enumerate only direct children
    // while the fresh player has no media/input; retain via the list until done.
    BrowserVLCList *children = core.children(object);
    if (!children) return NO;
    BrowserVLCObject *output = NULL;
    NSUInteger matches = 0;
    for (int i = 0; i < children->i_count; i++) {
        BrowserVLCObject *child = children->p_values[i].p_address;
        if (BrowserVLCHasType(core, child, "audio-filter", BrowserVLCVariableString) &&
            BrowserVLCHasType(core, child, "stereo-mode", BrowserVLCVariableInteger) &&
            BrowserVLCHasType(core, child, "device", BrowserVLCVariableString)) {
            output = child;
            matches++;
        }
    }
    if (matches != 1) { core.releaseList(children); return NO; }
    BrowserVLCValue device = {0};
    BOOL pcm = core.get(output, "device", BrowserVLCVariableString, &device) == 0 &&
        device.psz_string && strcmp(device.psz_string, "pcm") == 0;
    free(device.psz_string);
    if (!pcm) { core.releaseList(children); return NO; }
    BOOL configured = YES;
    const struct { const char *name; float value; } parameters[] = {
        {"compressor-rms-peak", 0.2f}, {"compressor-attack", 6.0f},
        {"compressor-release", 250.0f}, {"compressor-threshold", -24.0f},
        {"compressor-ratio", 10.0f}, {"compressor-knee", 4.0f},
        {"compressor-makeup-gain", 12.0f},
    };
    for (NSUInteger i = 0; i < sizeof(parameters) / sizeof(parameters[0]); i++) {
        if (!BrowserVLCSetFloat(core, object, parameters[i].name, parameters[i].value) ||
            !BrowserVLCSetFloat(core, output, parameters[i].name, parameters[i].value)) {
            configured = NO;
            break;
        }
    }
    if (configured &&
        (!BrowserVLCAppendCompressor(core, object) || !BrowserVLCAppendCompressor(core, output))) configured = NO;
    core.releaseList(children);
    return configured;
}
VLCMediaPlayer *BrowserVLCCreatePlayer(BOOL nightMode, BOOL *configured) {
    if (configured) *configured = NO;
    if (nightMode) {
        VLCLibrary *library = [[VLCLibrary alloc] initWithOptions:@[@"--no-spdif"]];
        VLCMediaPlayer *player = library ? [[VLCMediaPlayer alloc] initWithLibrary:library] : nil;
        player.audio.passthrough = NO;
        if (player && BrowserVLCConfigureCompressor(player)) {
            if (configured) *configured = YES;
            return player;
        }
        // The ordinary replacement must not inherit partial filter writes.
        [player stop];
    }
    return [[VLCMediaPlayer alloc] initWithOptions:@[]];
}
