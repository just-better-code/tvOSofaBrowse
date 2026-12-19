#import "BrowserAdBlockPolicy.h"
#import "BrowserAdBlockService.h"
#import "BrowserTVAppearance.h"
#import "BrowserWebView.h"
#import <math.h>
#import "BrowserPreferencesStore.h"
#import "BrowserWebsiteLanguage.h"

@interface BrowserWebView (InputState)
- (void)updatePageFullscreenActive:(BOOL)active;
@end

#import <dlfcn.h>
#import <objc/message.h>
#import <objc/runtime.h>

static NSString * const kBrowserWebViewClassName = @"WKWebView";
static NSString * const kBrowserWebViewConfigurationClassName = @"WKWebViewConfiguration";
static NSString * const kBrowserWebsiteDataStoreClassName = @"WKWebsiteDataStore";
static NSString * const kBrowserUserContentControllerClassName = @"WKUserContentController";
static NSString * const kBrowserUserScriptClassName = @"WKUserScript";
static NSString * const kBrowserAdBlockEnabledDefaultsKey = @"AdBlockEnabled";
static char kBrowserNavigationURLObservationContext;
// WebKit's _WKRenderingProgressEventFirstVisuallyNonEmptyLayout.
static const NSUInteger kBrowserFirstVisuallyNonEmptyLayout = 1 << 1;

static NSString *BrowserAdBlockEnabledSourceConfiguration(void) {
    NSMutableArray<NSString *> *enabled = [NSMutableArray array];
    for (NSDictionary *source in BrowserAdBlockSources()) {
        if ([BrowserAdBlockService adBlockSourceEnabled:source[@"id"]]) [enabled addObject:source[@"id"]];
    }
    return [enabled componentsJoinedByString:@","];
}

static void BrowserEnsureWebKitRuntimeLoaded(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        if (NSClassFromString(kBrowserWebViewClassName) != Nil) {
            return;
        }

        NSArray<NSString *> *candidatePaths = @[
            @"/System/Library/Frameworks/WebKit.framework/WebKit",
            @"/System/Library/PrivateFrameworks/WebKit.framework/WebKit",
            @"/System/Library/StagedFrameworks/Safari/WebKit.framework/WebKit",
        ];

        for (NSString *candidatePath in candidatePaths) {
            if (dlopen(candidatePath.UTF8String, RTLD_NOW | RTLD_GLOBAL) != NULL && NSClassFromString(kBrowserWebViewClassName) != Nil) {
                break;
            }
        }
    });
}

// Components own their registration; replacing one never identifies another by source text.
static char BrowserScriptRegistryKey;
static dispatch_group_t BrowserCookieRestoreGroup;
static void BrowserReplaceScriptComponent(id controller, NSString *name, NSArray *scripts) {
    SEL remove = NSSelectorFromString(@"removeAllUserScripts"), add = NSSelectorFromString(@"addUserScript:");
    if (![controller respondsToSelector:remove] || ![controller respondsToSelector:add]) return;
    NSMutableDictionary *registry = objc_getAssociatedObject(controller, &BrowserScriptRegistryKey);
    if (!registry) {
        registry = [NSMutableDictionary dictionary];
        objc_setAssociatedObject(controller, &BrowserScriptRegistryKey, registry, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    registry[name] = scripts ?: @[];
    ((void (*)(id, SEL))objc_msgSend)(controller, remove);
    for (NSString *component in @[@"website-language", @"interaction-media-fullscreen", @"network-requests", @"ublock"]) {
        for (id script in registry[component]) ((void (*)(id, SEL, id))objc_msgSend)(controller, add, script);
    }
}

static id BrowserCreateUserScript(NSString *source, NSInteger injectionTime, BOOL mainFrameOnly, NSString *worldName) {
    Class scriptClass = NSClassFromString(kBrowserUserScriptClassName);
    SEL initializer = NSSelectorFromString(@"initWithSource:injectionTime:forMainFrameOnly:");
    id script = ((id (*)(id, SEL))objc_msgSend)((id)scriptClass, @selector(alloc));
    if (worldName) {
        Class worldClass = NSClassFromString(@"WKContentWorld");
        SEL worldSelector = NSSelectorFromString(@"worldWithName:");
        initializer = NSSelectorFromString(@"initWithSource:injectionTime:forMainFrameOnly:inContentWorld:");
        if (![worldClass respondsToSelector:worldSelector] || ![scriptClass instancesRespondToSelector:initializer]) return nil;
        id world = ((id (*)(id, SEL, id))objc_msgSend)((id)worldClass, worldSelector, worldName);
        return ((id (*)(id, SEL, id, NSInteger, BOOL, id))objc_msgSend)(script, initializer, source, injectionTime, mainFrameOnly, world);
    }
    if (![scriptClass instancesRespondToSelector:initializer]) return nil;
    return ((id (*)(id, SEL, id, NSInteger, BOOL))objc_msgSend)(script, initializer, source, injectionTime, mainFrameOnly);
}

// Cache immutable runtime objects, never the per-document configuration/token.
// The limit accounts for UTF-8 source bytes, not a claimed process memory cap.
static NSMutableDictionary<NSString *, NSArray *> *sBrowserUBlockScriptCache;
static NSMutableArray<NSString *> *sBrowserUBlockScriptCacheOrder;
static NSUInteger sBrowserUBlockScriptCacheBytes;
static id BrowserCachedUBlockUserScript(NSString *source, NSString *worldName, NSString *artifactIdentity) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        sBrowserUBlockScriptCache = [NSMutableDictionary dictionary];
        sBrowserUBlockScriptCacheOrder = [NSMutableArray array];
        [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationDidReceiveMemoryWarningNotification
            object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *notification) {
            [sBrowserUBlockScriptCache removeAllObjects];
            [sBrowserUBlockScriptCacheOrder removeAllObjects];
            sBrowserUBlockScriptCacheBytes = 0;
        }];
    });
    NSString *key = [NSString stringWithFormat:@"%@|%@", artifactIdentity, worldName ?: @"MAIN"];
    NSArray *cached = sBrowserUBlockScriptCache[key];
    if (cached) {
        [sBrowserUBlockScriptCacheOrder removeObject:key];
        [sBrowserUBlockScriptCacheOrder addObject:key];
        return cached[0];
    }
    id script = BrowserCreateUserScript(source, 0, NO, worldName);
    if (!script) return nil;
    const NSUInteger budget = 64 * 1024 * 1024;
    NSUInteger sourceBytes = [source lengthOfBytesUsingEncoding:NSUTF8StringEncoding];
    if (sourceBytes > budget) return script;
    while (sBrowserUBlockScriptCacheOrder.count &&
           (sBrowserUBlockScriptCacheOrder.count >= 8 || sBrowserUBlockScriptCacheBytes > budget - sourceBytes)) {
        NSString *oldest = sBrowserUBlockScriptCacheOrder.firstObject;
        sBrowserUBlockScriptCacheBytes -= [sBrowserUBlockScriptCache[oldest][1] unsignedIntegerValue];
        [sBrowserUBlockScriptCache removeObjectForKey:oldest];
        [sBrowserUBlockScriptCacheOrder removeObjectAtIndex:0];
    }
    sBrowserUBlockScriptCache[key] = @[script, @(sourceBytes)];
    [sBrowserUBlockScriptCacheOrder addObject:key];
    sBrowserUBlockScriptCacheBytes += sourceBytes;
    return script;
}

static NSString *BrowserStringFromJavaScriptResult(id result) {
    if (result == nil || result == [NSNull null]) {
        return nil;
    }
    if ([result isKindOfClass:[NSString class]]) {
        return result;
    }
    if ([result respondsToSelector:@selector(stringValue)]) {
        return [result stringValue];
    }
    return [result description];
}

static id BrowserObjectResultForGetter(id object, NSString *selectorName) {
    if (object == nil || selectorName.length == 0) {
        return nil;
    }

    SEL selector = NSSelectorFromString(selectorName);
    if (![object respondsToSelector:selector]) {
        return nil;
    }

    NSMethodSignature *signature = [object methodSignatureForSelector:selector];
    if (signature == nil || signature.numberOfArguments != 2) {
        return nil;
    }

    const char *returnType = signature.methodReturnType;
    if (returnType == NULL || returnType[0] != '@') {
        return nil;
    }

    return ((id (*)(id, SEL))objc_msgSend)(object, selector);
}

static void BrowserSetBooleanSelectorIfAvailable(id object, NSString *selectorName, BOOL value) {
    if (object == nil || selectorName.length == 0) {
        return;
    }

    SEL selector = NSSelectorFromString(selectorName);
    if ([object respondsToSelector:selector]) {
        ((void (*)(id, SEL, BOOL))objc_msgSend)(object, selector, value);
    }
}

static void BrowserConfigurePrivateMediaPreferences(id configuration) {
    if (configuration == nil) {
        return;
    }

    SEL preferencesSelector = NSSelectorFromString(@"preferences");
    if (![configuration respondsToSelector:preferencesSelector]) {
        return;
    }

    id preferences = ((id (*)(id, SEL))objc_msgSend)(configuration, preferencesSelector);
    if (preferences == nil) {
        return;
    }

    BrowserSetBooleanSelectorIfAvailable(preferences, @"_setMediaSourceEnabled:", YES);
    BrowserSetBooleanSelectorIfAvailable(preferences, @"_setManagedMediaSourceEnabled:", YES);
    BrowserSetBooleanSelectorIfAvailable(preferences, @"_setMediaCapabilityGrantsEnabled:", YES);
    BrowserSetBooleanSelectorIfAvailable(preferences, @"_setVideoQualityIncludesDisplayCompositingEnabled:", YES);
}

static NSString *BrowserFrameClickBridgeScript(NSString *secret, NSString *nativeToken) {
    NSString *path = [NSBundle.mainBundle pathForResource:@"BrowserFullscreenMediaBridge" ofType:@"js"];
    NSString *mediaBridge = path ? [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil] : @"";
    return [NSString stringWithFormat:
            @"(function(){"
                "if (window.__browserTVFrameClick) { return; }"
                "var secret = '%@';"
                "var fullscreenTarget = null;"
                "var fullscreenTargetStyle = '';"
                "var fullscreenFrame = null;"
                "var fullscreenFrameStyle = '';"
                "var theaterBackdrop = null;"
                "var raisedAncestors = [];"
                "var lastActiveFrame = null;"
                "var nativeToken = '%@';"
                "%@"
                "var nativeVideoFullscreen = false;"
                "function reportPageFullscreenState() {"
                    "if (window !== window.top) { return; }"
                    "try { webkit.messageHandlers.browserFullscreenMedia.postMessage({token:nativeToken,session:'fullscreen-scope',fullscreenState:!!(fullscreenTarget || fullscreenFrame || nativeVideoFullscreen || document.fullscreenElement || document.webkitFullscreenElement)}); } catch (error) {}"
                "}"
                "document.addEventListener('fullscreenchange',reportPageFullscreenState,true);"
                "document.addEventListener('webkitfullscreenchange',reportPageFullscreenState,true);"
                "document.addEventListener('webkitbeginfullscreen',function(){nativeVideoFullscreen=true;reportPageFullscreenState();},true);"
                "document.addEventListener('webkitendfullscreen',function(){nativeVideoFullscreen=false;reportPageFullscreenState();},true);"
                "window.addEventListener('pageshow',reportPageFullscreenState);"
                "function notifyFullscreenChange() {"
                    "reportPageFullscreenState();"
                    "refreshFullscreenMedia();"
                    "try { document.dispatchEvent(new Event('fullscreenchange')); } catch (error) {}"
                    "try { document.dispatchEvent(new Event('webkitfullscreenchange')); } catch (error) {}"
                "}"
                "function sendFullscreenToParent(action) {"
                    "if (window.parent !== window) {"
                        "window.parent.postMessage({browserTVFrameFullscreen: secret, action: action}, '*');"
                    "}"
                "}"
                "function beginTheater(element) {"
                    "var body = document.body;"
                    "if (!body) { return; }"
                    "theaterBackdrop = document.createElement('div');"
                    "theaterBackdrop.style.cssText = 'position:fixed!important;inset:0!important;width:100vw!important;height:100vh!important;background:rgba(0,0,0,.88)!important;z-index:2147483645!important;opacity:0;transition:opacity .22s ease!important';"
                    "theaterBackdrop.addEventListener('click', function() { if (window.__browserTVExitFullscreen) { window.__browserTVExitFullscreen(); } });"
                    "body.appendChild(theaterBackdrop);"
                    "requestAnimationFrame(function() { if (theaterBackdrop) { theaterBackdrop.style.opacity = '1'; } });"
                    "var ancestor = element.parentElement || (element.getRootNode && element.getRootNode().host);"
                    "while (ancestor && ancestor !== body) {"
                        "raisedAncestors.push({element:ancestor, style:ancestor.style.cssText});"
                        "if (getComputedStyle(ancestor).position === 'static') { ancestor.style.setProperty('position', 'relative', 'important'); }"
                        "ancestor.style.setProperty('z-index', '2147483646', 'important');"
                        "ancestor.style.setProperty('overflow', 'visible', 'important');"
                        "ancestor = ancestor.parentElement || (ancestor.getRootNode && ancestor.getRootNode().host);"
                    "}"
                "}"
                "function endTheater() {"
                    "for (var i = raisedAncestors.length - 1; i >= 0; i--) {"
                        "raisedAncestors[i].element.style.cssText = raisedAncestors[i].style;"
                    "}"
                    "raisedAncestors = [];"
                    "if (theaterBackdrop) { theaterBackdrop.remove(); theaterBackdrop = null; }"
                "}"
                "function enterFullscreen(element) {"
                    "if (!element || fullscreenTarget) { return; }"
                    "fullscreenTarget = element;"
                    "fullscreenTargetStyle = element.style.cssText;"
                    "beginTheater(element);"
                    "element.style.cssText += ';position:fixed!important;left:0!important;top:0!important;width:100vw!important;height:100vh!important;max-width:none!important;max-height:none!important;z-index:2147483647!important;background:#000!important';"
                    "sendFullscreenToParent('enter');"
                    "notifyFullscreenChange();"
                    "requestVLCFullscreen(element);"
                "}"
                "function exitFullscreen() {"
                    "if (!fullscreenTarget) { return false; }"
                    "fullscreenTarget.style.cssText = fullscreenTargetStyle;"
                    "endTheater();"
                    "fullscreenTarget = null;"
                    "fullscreenTargetStyle = '';"
                    "sendFullscreenToParent('exit');"
                    "notifyFullscreenChange();"
                    "return true;"
                "}"
                "function toggleVideo() {"
                    "var frame = fullscreenFrame || (lastActiveFrame && lastActiveFrame.isConnected ? lastActiveFrame : null);"
                    "if (frame && frame.contentWindow) {"
                        "frame.contentWindow.postMessage({browserTVFullscreenCommand: secret, action: 'toggle'}, '*');"
                        "return true;"
                    "}"
                    "var videos = document.querySelectorAll('video');"
                    "var video = null;"
                    "var bestArea = 0;"
                    "for (var i = 0; i < videos.length; i++) {"
                        "if (!videos[i].paused && !videos[i].ended) { video = videos[i]; break; }"
                        "var rect = videos[i].getBoundingClientRect();"
                        "var area = Math.max(0, Math.min(rect.right, innerWidth) - Math.max(rect.left, 0)) * Math.max(0, Math.min(rect.bottom, innerHeight) - Math.max(rect.top, 0));"
                        "if (area > bestArea) { bestArea = area; video = videos[i]; }"
                    "}"
                    "if (video) {"
                        "if (video.paused) { var result = video.play(); if (result && result.catch) { result.catch(function(){}); } }"
                        "else { video.pause(); }"
                        "return true;"
                    "}"
                    "return false;"
                "}"
                "function handleMediaHorizontalPress(direction) {"
                    "if (fullscreenFrame && fullscreenFrame.contentWindow) {"
                        "fullscreenFrame.contentWindow.postMessage({browserTVFullscreenCommand: secret, action: 'seek', direction: direction}, '*');"
                        "return true;"
                    "}"
                    "var video = fullscreenTarget && fullscreenTarget.tagName === 'VIDEO' ? fullscreenTarget :"
                        "(fullscreenTarget && fullscreenTarget.querySelector ? fullscreenTarget.querySelector('video') : null);"
                    "var videos = document.querySelectorAll('video');"
                    "if (!video) {"
                        "for (var i = 0; i < videos.length; i++) {"
                            "if (!videos[i].paused && !videos[i].ended) { video = videos[i]; break; }"
                        "}"
                    "}"
                    "if (video) {"
                        "var delta = direction === 'right' ? 10 : -10;"
                        "var current = Number(video.currentTime);"
                        "var duration = Number(video.duration);"
                        "var targetTime = (isFinite(current) ? current : 0) + delta;"
                        "if (isFinite(duration) && duration > 0) { targetTime = Math.min(targetTime, Math.max(0, duration - 0.05)); }"
                        "video.currentTime = Math.max(0, targetTime);"
                        "return true;"
                    "}"
                    "if (lastActiveFrame && lastActiveFrame.isConnected && lastActiveFrame.contentWindow) {"
                        "lastActiveFrame.contentWindow.postMessage({browserTVFullscreenCommand: secret, action: 'seek', direction: direction}, '*');"
                        "return true;"
                    "}"
                    "return false;"
                "}"
                "function frameForSource(source) {"
                    "function search(root) {"
                        "var elements = root.querySelectorAll('*');"
                        "for (var i = 0; i < elements.length; i++) {"
                            "var element = elements[i];"
                            "if (element.tagName === 'IFRAME' && element.contentWindow === source) { return element; }"
                            "if (element.shadowRoot) { var nested = search(element.shadowRoot); if (nested) { return nested; } }"
                        "}"
                        "return null;"
                    "}"
                    "return search(document);"
                "}"
                "function frameAtPoint(x, y) {"
                    "var hit = document.elementFromPoint(x, y);"
                    "if (!hit) { return null; }"
                    "if (hit.tagName === 'IFRAME') { return hit; }"
                    "function search(root) {"
                        "var elements = root.querySelectorAll('*');"
                        "for (var i = elements.length - 1; i >= 0; i--) {"
                            "var element = elements[i];"
                            "if (element.shadowRoot) { var nested = search(element.shadowRoot); if (nested) { return nested; } }"
                            "if (element.tagName !== 'IFRAME') { continue; }"
                            "var rect = element.getBoundingClientRect();"
                            "if (x >= rect.left && x <= rect.right && y >= rect.top && y <= rect.bottom && rect.width > 0 && rect.height > 0) { return element; }"
                        "}"
                        "return null;"
                    "}"
                    "for (var element = hit; element; element = element.parentElement) {"
                        "if (element.shadowRoot) { var frame = search(element.shadowRoot); if (frame) { return frame; } }"
                    "}"
                    "return null;"
                "}"
                "function pointInFrame(frame, x, y) {"
                    "const rect = frame.getBoundingClientRect();"
                    "const scaleX = rect.width ? frame.offsetWidth / rect.width : 1;"
                    "const scaleY = rect.height ? frame.offsetHeight / rect.height : 1;"
                    "return {x:(x-rect.left)*scaleX-frame.clientLeft,y:(y-rect.top)*scaleY-frame.clientTop,scaleY:scaleY};"
                "}"
                "function isFullscreenButton(element) {"
                    "if (!element || !document.querySelector('video')) { return false; }"
                    "var label = [element.id || '', element.className || '', element.getAttribute('aria-label') || '', element.getAttribute('title') || '', element.getAttribute('data-plyr') || ''].join(' ').toLowerCase();"
                    "return /full.?screen|expand|maximize|enlarge|розгорнути|повн.*екран/.test(label);"
                "}"
                "function videoContainer(element) {"
                    "var video = document.querySelector('video');"
                    "var candidate = element;"
                    "while (candidate && candidate !== document.body) {"
                        "if (candidate !== video && candidate.querySelector && candidate.querySelector('video')) { return candidate; }"
                        "candidate = candidate.parentElement;"
                    "}"
                    "return (video && video.parentElement) || element;"
                "}"
                "var lastClick = null;"
                "function clickAt(x, y, stamp, resolvedTarget) {"
                    "stamp = Number.isFinite(stamp) ? stamp : Date.now();"
                    "if (!isFinite(x) || !isFinite(y)) { return false; }"
                    "var element = document.elementFromPoint(x, y);"
                    "if (!element) { return false; }"
                    "var frame = frameAtPoint(x, y);"
                    "if (frame && frame.contentWindow) {"
                        "lastActiveFrame = frame;"
                        "var point = pointInFrame(frame, x, y);"
                        "frame.contentWindow.postMessage({browserTVFrameClick:secret,x:point.x,y:point.y,stamp:stamp}, '*');"
                        "return true;"
                    "}"
                    "var target = resolvedTarget || (element.closest ? (element.closest('a, button, input, label, select, [role=button], [onclick], [tabindex]') || element) : element);"
                    "if (window.__browserTVOpenControlledVideo && window.__browserTVOpenControlledVideo(element)) { return true; }"
                    "if (isFullscreenButton(target) || isFullscreenButton(element)) {"
                        "if (!exitFullscreen()) { enterFullscreen(videoContainer(target)); }"
                        "return true;"
                    "}"
                    "try { if (target.focus) { target.focus(); } } catch (error) {}"
                    "var doubleClick = lastClick && lastClick.target === target && stamp >= lastClick.stamp && stamp - lastClick.stamp <= 400 && Math.hypot(x-lastClick.x,y-lastClick.y) <= 12;"
                    "var detail = doubleClick ? 2 : 1;"
                    "lastClick = doubleClick ? null : {target:target,stamp:stamp,x:x,y:y};"
                    "function dispatch(type, constructorName) {"
                        "try {"
                            "var Constructor = window[constructorName];"
                            "if (Constructor) {"
                                "target.dispatchEvent(new Constructor(type, {bubbles:true, cancelable:true, composed:true, view:window, clientX:x, clientY:y, screenX:x, screenY:y, detail:detail, button:0, buttons:(type === 'pointerdown' || type === 'mousedown') ? 1 : 0, pointerType:'mouse'}));"
                                "return;"
                            "}"
                        "} catch (error) {}"
                        "var event = document.createEvent('MouseEvents');"
                        "event.initMouseEvent(type, true, true, window, detail, x, y, x, y, false, false, false, false, 0, null);"
                        "target.dispatchEvent(event);"
                    "}"
                    "dispatch('pointerdown', 'PointerEvent');"
                    "dispatch('mousedown', 'MouseEvent');"
                    "dispatch('pointerup', 'PointerEvent');"
                    "dispatch('mouseup', 'MouseEvent');"
                    "dispatch('click', 'MouseEvent');"
                    "if (doubleClick) { dispatch('dblclick', 'MouseEvent'); }"
                    "return true;"
                "}"
                "window.__browserTVFrameClick = clickAt;"
                "function pointerElementAtPoint(x, y) {"
                    "let target = document.elementFromPoint(x, y);"
                    "while (target && target.shadowRoot && target.shadowRoot.elementFromPoint) {"
                        "const child = target.shadowRoot.elementFromPoint(x, y);"
                        "if (!child || child === target || child.getRootNode() !== target.shadowRoot) break;"
                        "target = child;"
                    "}"
                    "return target;"
                "}"
                "let hoveredFrame = null, hoveredElement = null, hoverX = 0, hoverY = 0;"
                "function hoverAncestors(node) {"
                    "const chain = [];"
                    "for (; node; node = node.assignedSlot || node.parentElement || node.getRootNode().host) chain.push(node);"
                    "return chain;"
                "}"
                "function dispatchHover(node, action, related, bubbles) {"
                    "const options = {clientX:hoverX,clientY:hoverY,relatedTarget:related,view:window,bubbles:bubbles,"
                        "composed:bubbles,cancelable:bubbles,buttons:0};"
                    "if (window.PointerEvent) node.dispatchEvent(new PointerEvent('pointer'+action,"
                        "Object.assign({pointerType:'mouse',pointerId:1,isPrimary:true,button:-1},options)));"
                    "node.dispatchEvent(new MouseEvent('mouse'+action,options));"
                "}"
                "function updateHover(target) {"
                    "const previous = hoveredElement;"
                    "hoveredElement = target;"
                    "if (previous !== target) {"
                        "const leaving = hoverAncestors(previous), entering = hoverAncestors(target);"
                        "while (leaving.length && entering.length && leaving.at(-1) === entering.at(-1)) {"
                            "leaving.pop(); entering.pop();"
                        "}"
                        "if (previous) dispatchHover(previous,'out',target,true);"
                        "for (const node of leaving) dispatchHover(node,'leave',target,false);"
                        "if (target) dispatchHover(target,'over',previous,true);"
                        "for (const node of entering.reverse()) dispatchHover(node,'enter',previous,false);"
                    "}"
                    "if (target) dispatchHover(target,'move',null,true);"
                "}"
                "function clearHoveredFrame() {"
                    "if (hoveredFrame) hoveredFrame.postMessage({browserTVFramePointer:secret,leave:true}, '*');"
                    "hoveredFrame = null;"
                "}"
                "function moveFramePointer(x, y) {"
                    "if (!Number.isFinite(x) || !Number.isFinite(y)) return;"
                    "const target = pointerElementAtPoint(x, y);"
                    "const frame = target && target.tagName === 'IFRAME' ? target.contentWindow : null;"
                    "hoverX = x; hoverY = y;"
                    "if (hoveredFrame !== frame) clearHoveredFrame();"
                    "if (frame) {"
                        "updateHover(null);"
                        "hoveredFrame = frame;"
                        "const point = pointInFrame(target, x, y);"
                        "frame.postMessage({browserTVFramePointer:secret,x:point.x,y:point.y}, '*');"
                    "} else if (window !== window.top) updateHover(target);"
                "}"
                "function resetFramePointer() { clearHoveredFrame(); updateHover(null); }"
                "window.__browserTVFramePointerMove = moveFramePointer;"
                "window.__browserTVResetFramePointer = resetFramePointer;"
                "window.addEventListener('pagehide',resetFramePointer);"
                "const wheelTargets = new WeakMap();"
                "function scrollWheelTarget(node, deltaY, smooth) {"
                    "const root = node === document.scrollingElement;"
                    "const scroller = root ? window : node;"
                    "const start = root ? window.scrollY : node.scrollTop;"
                    "const now = performance.now();"
                    "const previous = wheelTargets.get(node);"
                    "const base = smooth && previous && now < previous.until ? previous.end : start;"
                    "const height = root ? window.innerHeight : node.clientHeight;"
                    "const end = Math.max(0, Math.min(base + deltaY, node.scrollHeight - height));"
                    "if (end === base) return base !== start;"
                    "if (smooth) {"
                        "wheelTargets.set(node, {end:end, until:now+350});"
                        "scroller.scrollTo({top:end, behavior:'smooth'});"
                        "return true;"
                    "}"
                    "wheelTargets.delete(node);"
                    "scroller.scrollTo({top:end, behavior:'instant'});"
                    "return (root ? window.scrollY : node.scrollTop) !== start;"
                "}"
                "function wheelAt(x, y, deltaY, smooth, rootOnly) {"
                    "if (!Number.isFinite(x) || !Number.isFinite(y) || !Number.isFinite(deltaY) || !deltaY) return '';"
                    "const root = document.scrollingElement;"
                    "if (rootOnly) {"
                        "return root && scrollWheelTarget(root, deltaY, smooth) ? 'page' : 'page-edge';"
                    "}"
                    "const target = pointerElementAtPoint(x, y) || root;"
                    "if (!target) return 'page-edge';"
                    "if (target.tagName === 'IFRAME' && target.contentWindow) {"
                        "const point = pointInFrame(target,x,y);"
                        "target.contentWindow.postMessage({browserTVFrameWheel:secret,x:point.x,y:point.y,"
                            "deltaY:deltaY*point.scaleY,smooth:smooth}, '*');"
                        "return 'frame';"
                    "}"
                    "const wheel = new WheelEvent('wheel', {"
                        "deltaY:deltaY, clientX:x, clientY:y, bubbles:true, cancelable:true, composed:true"
                    "});"
                    "if (!target.dispatchEvent(wheel)) return 'content';"
                    // Synthetic wheel events do not perform the default WebKit scroll.
                    "for (let node = target; node;) {"
                        "const style = getComputedStyle(node);"
                        "if (node.scrollHeight > node.clientHeight &&"
                            " (node === root ? !/^(hidden|clip)$/.test(style.overflowY) : /^(auto|scroll|overlay)$/.test(style.overflowY))) {"
                            "if (scrollWheelTarget(node, deltaY, smooth)) return node === root ? 'page' : 'content';"
                            "if (/^(contain|none)$/.test(style.overscrollBehaviorY)) return node === root ? 'page-edge' : 'content';"
                        "}"
                        "node = node === root ? null : (node.parentElement || node.getRootNode().host || root);"
                    "}"
                    "return 'page-edge';"
                "}"
                "window.__browserTVWheelAt = wheelAt;"
                "window.__browserTVResetClickSequence = function() { lastClick = null; };"
                "window.addEventListener('pagehide',window.__browserTVResetClickSequence);"
                "window.__browserTVFrameAtPoint = function(x, y) { return !!frameAtPoint(x, y); };"
                "window.__browserTVExitFullscreen = function() {"
                    "var exited = exitFullscreen();"
                    "if (fullscreenFrame) {"
                        "var frame = fullscreenFrame;"
                        "if (frame.contentWindow) frame.contentWindow.postMessage({browserTVFullscreenCommand: secret, action: 'exit'}, '*');"
                        "frame.style.cssText = fullscreenFrameStyle;"
                        "endTheater(); fullscreenFrame = null; fullscreenFrameStyle = '';"
                        "sendFullscreenToParent('exit'); notifyFullscreenChange();"
                        "exited = true;"
                    "}"
                    "return exited;"
                "};"
                "window.__browserTVToggleVideo = toggleVideo;"
                "window.__browserTVHandleMediaHorizontalPress = handleMediaHorizontalPress;"
                "function fullscreenElement() { return fullscreenTarget || fullscreenFrame; }"
                "try { Object.defineProperty(document, 'fullscreenElement', {configurable:true, get:fullscreenElement}); } catch (error) {}"
                "try { Object.defineProperty(document, 'webkitFullscreenElement', {configurable:true, get:fullscreenElement}); } catch (error) {}"
                "try { Object.defineProperty(document, 'webkitIsFullScreen', {configurable:true, get:function() { return !!fullscreenElement(); }}); } catch (error) {}"
                "try { Object.defineProperty(document, 'fullscreenEnabled', {configurable:true, get:function() { return true; }}); } catch (error) {}"
                "try { Object.defineProperty(document, 'webkitFullscreenEnabled', {configurable:true, get:function() { return true; }}); } catch (error) {}"
                "function overrideMethod(object, name, implementation) {"
                    "try { Object.defineProperty(object, name, {configurable:true, writable:true, value:implementation}); } catch (error) {}"
                "}"
                "if (window.Element && Element.prototype) {"
                    "overrideMethod(Element.prototype, 'requestFullscreen', function() { enterFullscreen(this); return Promise.resolve(); });"
                    "overrideMethod(Element.prototype, 'webkitRequestFullscreen', function() { enterFullscreen(this); });"
                    "overrideMethod(Element.prototype, 'webkitRequestFullScreen', function() { enterFullscreen(this); });"
                "}"
                "if (window.HTMLVideoElement && HTMLVideoElement.prototype) {"
                    "overrideMethod(HTMLVideoElement.prototype, 'webkitEnterFullscreen', function() { enterFullscreen(videoContainer(this)); });"
                    "overrideMethod(HTMLVideoElement.prototype, 'webkitEnterFullScreen', function() { enterFullscreen(videoContainer(this)); });"
                "}"
                "overrideMethod(document, 'exitFullscreen', function() { exitFullscreen(); return Promise.resolve(); });"
                "overrideMethod(document, 'webkitExitFullscreen', exitFullscreen);"
                "overrideMethod(document, 'webkitCancelFullScreen', exitFullscreen);"
                "window.addEventListener('message', function(event) {"
                    "var data = event.data;"
                    "if (!data) { return; }"
                    "if (event.source === window.parent && data.browserTVFrameClick === secret) {"
                        "clickAt(Number(data.x), Number(data.y), data.stamp);"
                    "} else if (window !== window.top && event.source === window.parent && data.browserTVFramePointer === secret) {"
                        "if (data.leave === true) resetFramePointer();"
                        "else moveFramePointer(data.x, data.y);"
                    "} else if (event.source === window.parent && data.browserTVFrameWheel === secret) {"
                        "wheelAt(data.x, data.y, data.deltaY, data.smooth === true);"
                    "} else if (event.source === window.parent && data.browserTVFullscreenCommand === secret) {"
                        "if (data.action === 'exit') { window.__browserTVExitFullscreen(); }"
                        "if (data.action === 'toggle') { toggleVideo(); }"
                        "if (data.action === 'seek') { handleMediaHorizontalPress(data.direction); }"
                        "if (data.action === 'media') { performMediaCommand(data.command, data.value, data.request); }"
                        "if (data.action === 'resetVolume') { window.__browserTVResetMediaVolume(); }"
                    "} else if (data.browserTVMediaState === secret) {"
                        "receiveMediaState(event, data);"
                    "} else if (data.browserTVFrameFullscreen === secret) {"
                        "var frame = frameForSource(event.source);"
                        "if (!frame) { return; }"
                        "if (data.action === 'vlcExit') {"
                            "if (fullscreenFrame === frame || (fullscreenTarget && fullscreenTarget.contains(frame))) {"
                                "window.__browserTVExitFullscreen();"
                            "} else { sendFullscreenToParent('vlcExit'); }"
                            "return;"
                        "}"
                        "if (data.action === 'enter') {"
                            "fullscreenFrame = frame;"
                            "fullscreenFrameStyle = frame.style.cssText;"
                            "beginTheater(frame);"
                            "frame.style.cssText += ';position:fixed!important;left:0!important;top:0!important;width:100vw!important;height:100vh!important;max-width:none!important;max-height:none!important;z-index:2147483647!important;background:#000!important';"
                        "} else if (data.action === 'exit' && fullscreenFrame === frame) {"
                            "frame.style.cssText = fullscreenFrameStyle;"
                            "endTheater();"
                            "fullscreenFrame = null;"
                            "fullscreenFrameStyle = '';"
                        "}"
                        "sendFullscreenToParent(data.action);"
                        "refreshFullscreenMedia();"
                    "}"
                "});"
            "})();", secret, nativeToken, mediaBridge ?: @"function refreshFullscreenMedia() {} function receiveMediaState() {} function performMediaCommand() {}"];
}

// tvOS denies WebKit's default Library/WebKit directory. Use one shared
// persistent store rooted in the app's writable cache directory instead.
static id BrowserPersistentWebsiteDataStore(void) {
    BrowserEnsureWebKitRuntimeLoaded();
    static id store;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        Class storeClass = NSClassFromString(kBrowserWebsiteDataStoreClassName);
        Class configurationClass = NSClassFromString(@"_WKWebsiteDataStoreConfiguration");
        SEL directoryInitializer = NSSelectorFromString(@"initWithDirectory:");
        SEL storeFactory = NSSelectorFromString(@"_storeWithConfiguration:");
        SEL storeInitializer = NSSelectorFromString(@"_initWithConfiguration:");
        NSURL *cache = [NSFileManager.defaultManager URLsForDirectory:NSCachesDirectory inDomains:NSUserDomainMask].firstObject;
        NSURL *directory = [cache URLByAppendingPathComponent:@"BrowserWebsiteData" isDirectory:YES];
        NSError *error = nil;
        if (directory && [configurationClass instancesRespondToSelector:directoryInitializer] &&
            ([storeClass respondsToSelector:storeFactory] || [storeClass instancesRespondToSelector:storeInitializer]) &&
            [NSFileManager.defaultManager createDirectoryAtURL:directory withIntermediateDirectories:YES attributes:nil error:&error]) {
            id configuration = ((id (*)(id, SEL))objc_msgSend)((id)configurationClass, @selector(alloc));
            configuration = ((id (*)(id, SEL, id))objc_msgSend)(configuration, directoryInitializer, directory);
            if ([storeClass respondsToSelector:storeFactory])
                store = ((id (*)(id, SEL, id))objc_msgSend)((id)storeClass, storeFactory, configuration);
            else {
                id allocated = ((id (*)(id, SEL))objc_msgSend)((id)storeClass, @selector(alloc));
                store = ((id (*)(id, SEL, id))objc_msgSend)(allocated, storeInitializer, configuration);
            }
        }
        if (store == nil && [storeClass respondsToSelector:NSSelectorFromString(@"defaultDataStore")]) {
            store = ((id (*)(id, SEL))objc_msgSend)((id)storeClass, NSSelectorFromString(@"defaultDataStore"));
        }
    });
    return store;
}

// WebKit retains its handler; retain only a weak owner to avoid a cycle.
@interface BrowserFullscreenMediaHandler : NSObject
@property (nonatomic, weak) BrowserWebView *owner;
@property (nonatomic, copy) NSString *token;
@end
@implementation BrowserFullscreenMediaHandler
- (void)userContentController:(id)controller didReceiveScriptMessage:(id)message {
    BrowserWebView *owner = self.owner;
    if (!owner) return;
    id frame = [message valueForKey:@"frameInfo"];
    BOOL mainFrame = [[frame valueForKey:@"isMainFrame"] boolValue];
    NSURLRequest *request = [frame valueForKey:@"request"];
    id body = [message valueForKey:@"body"];
    if (![body isKindOfClass:NSDictionary.class] || ![body[@"token"] isEqual:self.token]) return;
    if (![body[@"session"] isKindOfClass:NSString.class] || [body[@"session"] length] > 128) return;
    if (mainFrame && [body[@"episodeMetadata"] boolValue]) {
        // Same-document replaceState may race the URL observation. Bind this
        // title-only update to the accepted capture session instead of a URL.
        NSString *title = body[@"pageTitle"];
        if (owner.loading || !owner.window || UIApplication.sharedApplication.applicationState != UIApplicationStateActive ||
            ![title isKindOfClass:NSString.class] || title.length > 512) return;
        if ([owner.delegate respondsToSelector:@selector(webView:didUpdateEpisodeMetadata:)])
            [owner.delegate webView:owner didUpdateEpisodeMetadata:@{@"session":body[@"session"], @"pageTitle":title}];
        return;
    }
    // Configuration only returns a boolean; it may arrive during redirect/commit.
    // Playback and media-state messages retain exact document URL validation.
    if (mainFrame && ![body[@"vlcConfigRequest"] boolValue] && ![request.URL isEqual:owner.request.URL]) return;
    if (mainFrame && [body[@"vlcConfigRequest"] boolValue]) {
        BOOL active = !owner.fullscreenMediaSuspended && owner.window && UIApplication.sharedApplication.applicationState == UIApplicationStateActive;
        NSString *script = [NSString stringWithFormat:@"window.__browserTVSetAutomaticVLCCapture && window.__browserTVSetAutomaticVLCCapture(%@,%@)",
            BrowserPreferencesStore.automaticWebVLCEnabled ? @"true" : @"false", active ? @"true" : @"false"];
        [owner evaluateJavaScript:script completionHandler:^(__unused NSString *result, __unused NSError *error) {}];
        return;
    }
    if (!owner.window) {
        [owner setFullscreenMediaControlsSuspended:YES];
        return;
    }

    BOOL websiteHandoff = mainFrame && ([body[@"iframeRelay"] boolValue] || [body[@"automatic"] boolValue]) && [body[@"vlcRequest"] boolValue];
    if (!mainFrame || (websiteHandoff && !BrowserPreferencesStore.automaticWebVLCEnabled)) return;
    if ([body[@"fullscreenState"] isKindOfClass:NSNumber.class]) {
        [owner updatePageFullscreenActive:[body[@"fullscreenState"] boolValue]];
        return;
    }
    if (owner.loading && ![body[@"vlcRequest"] boolValue]) return;
    if ([body[@"vlcRequest"] boolValue]) {
        // Direct offers retain exact WebKit document binding. Frame relay
        // context is checked against MessageEvent.origin by the first parent;
        // subsequent hops are restricted to the selected fullscreen frame.
        NSString *documentString = [body[@"documentURL"] isKindOfClass:NSString.class] ? body[@"documentURL"] : nil;
        NSURL *documentURL = documentString.length > 0 && documentString.length <= 8192 ? [NSURL URLWithString:documentString] : nil;
        if ((![body[@"iframeRelay"] boolValue] && ![documentURL isEqual:request.URL]) ||
            !documentURL.host.length || documentURL.user.length || documentURL.password.length ||
            ![@[@"http", @"https"] containsObject:documentURL.scheme.lowercaseString]) {
            return;
        }
        NSString *URLString = [body[@"url"] isKindOfClass:NSString.class] ? body[@"url"] : nil;
        NSURL *URL = URLString.length > 0 && URLString.length <= 8192 ? [NSURL URLWithString:URLString] : nil;
        if (!URL.host.length || URL.user.length || URL.password.length || ![@[@"http", @"https"] containsObject:URL.scheme.lowercaseString]) return;
        double time = [body[@"currentTime"] isKindOfClass:NSNumber.class] ? [body[@"currentTime"] doubleValue] : 0;
        double volume = [body[@"volume"] isKindOfClass:NSNumber.class] ? [body[@"volume"] doubleValue] : 1;
        NSMutableDictionary *info = [@{@"session": body[@"session"], @"url": URLString,
            @"mediaTitle": [body[@"mediaTitle"] isKindOfClass:NSString.class] && [body[@"mediaTitle"] length] <= 512 ? body[@"mediaTitle"] : @"",
            @"currentTime": @(isfinite(time) && time >= 0 && time < 1e9 ? time : 0),
            @"volume": @(isfinite(volume) ? MIN(1, MAX(0, volume)) : 1),
            @"muted": @([body[@"muted"] isKindOfClass:NSNumber.class] && [body[@"muted"] boolValue]),
            @"documentURL": [body[@"documentURL"] isKindOfClass:NSString.class] && [body[@"documentURL"] length] <= 8192 ? body[@"documentURL"] : @"",
            @"referrerPolicy": [body[@"referrerPolicy"] isKindOfClass:NSString.class] && [body[@"referrerPolicy"] length] <= 64 ? body[@"referrerPolicy"] : @"",
            @"crossOrigin": [body[@"crossOrigin"] isKindOfClass:NSString.class] && [body[@"crossOrigin"] length] <= 32 ? body[@"crossOrigin"] : @""} mutableCopy];
        if (websiteHandoff) info[@"websiteHandoff"] = @YES;
        info[@"automatic"] = @([body[@"automatic"] boolValue]);
        if ([owner.delegate respondsToSelector:@selector(webView:didRequestVLCPlayback:)]) {
            [owner.delegate webView:owner didRequestVLCPlayback:info];
        }
        return;
    }
    if ([body[@"loadVolume"] boolValue]) {
        NSNumber *volume = [[BrowserPreferencesStore new] playerVolumeForURL:request.URL];
        NSData *data = [NSJSONSerialization dataWithJSONObject:@[body[@"session"], volume ?: NSNull.null] options:0 error:nil];
        NSString *arguments = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
        if (arguments) [owner evaluateJavaScript:[NSString stringWithFormat:@"window.__browserTVRestoreFullscreenVolume && window.__browserTVRestoreFullscreenVolume.apply(null,%@)", arguments]
                            completionHandler:^(__unused NSString *result, __unused NSError *error) {}];
        return;
    }
    NSMutableDictionary *state = [NSMutableDictionary dictionaryWithObject:body[@"session"] forKey:@"session"];
    state[@"pageTitle"] = [body[@"pageTitle"] isKindOfClass:NSString.class] && [body[@"pageTitle"] length] <= 512 ? body[@"pageTitle"] : @"";
    for (NSString *key in @[@"active", @"available", @"paused", @"seekAtStart", @"seekAtEnd", @"canSeekBack", @"canSeekForward", @"canPrevious", @"canNext", @"routesNext", @"routesPrevious", @"canRestart", @"canEnd", @"muted", @"canMute", @"canVolume"]) {
        state[key] = @([body[key] isKindOfClass:NSNumber.class] && [body[key] boolValue]);
    }
    for (NSString *key in @[@"currentTime", @"duration"]) {
        double value = [body[key] isKindOfClass:NSNumber.class] ? [body[key] doubleValue] : 0;
        state[key] = @(isfinite(value) && value >= 0 && value < 1e12 ? value : 0);
    }
    double volume = [body[@"volume"] isKindOfClass:NSNumber.class] ? [body[@"volume"] doubleValue] : 0;
    state[@"volume"] = @(isfinite(volume) ? MIN(1, MAX(0, volume)) : 0);
    if ([state[@"active"] boolValue] && [state[@"canVolume"] boolValue] &&
        [body[@"volume"] isKindOfClass:NSNumber.class] && isfinite(volume)) {
        [[BrowserPreferencesStore new] setPlayerVolume:volume forURL:request.URL];
    }
    if ([owner.delegate respondsToSelector:@selector(webView:didUpdateFullscreenMediaState:)]) {
        [owner.delegate webView:owner didUpdateFullscreenMediaState:state];
    }
}
@end

static void BrowserInstallUserScripts(id configuration, NSString *mediaBridgeToken, BrowserWebView *owner) {
    if (configuration == nil) {
        return;
    }

    Class userContentControllerClass = NSClassFromString(kBrowserUserContentControllerClassName);
    Class userScriptClass = NSClassFromString(kBrowserUserScriptClassName);
    if (userContentControllerClass == Nil || userScriptClass == Nil) {
        return;
    }

    SEL userContentControllerGetter = NSSelectorFromString(@"userContentController");
    SEL setUserContentControllerSelector = NSSelectorFromString(@"setUserContentController:");
    id userContentController = nil;
    if ([configuration respondsToSelector:userContentControllerGetter]) {
        userContentController = ((id (*)(id, SEL))objc_msgSend)(configuration, userContentControllerGetter);
    }

    if (userContentController == nil && [configuration respondsToSelector:setUserContentControllerSelector]) {
        userContentController = ((id (*)(id, SEL))objc_msgSend)((id)userContentControllerClass, @selector(new));
        ((void (*)(id, SEL, id))objc_msgSend)(configuration, setUserContentControllerSelector, userContentController);
    }

    SEL addUserScriptSelector = NSSelectorFromString(@"addUserScript:");
    SEL userScriptInitializer = NSSelectorFromString(@"initWithSource:injectionTime:forMainFrameOnly:");
    if (userContentController == nil ||
        ![userContentController respondsToSelector:addUserScriptSelector] ||
        ![userScriptClass instancesRespondToSelector:userScriptInitializer]) {
        return;
    }

    SEL addHandler = NSSelectorFromString(@"addScriptMessageHandler:name:");
    if ([userContentController respondsToSelector:addHandler]) {
        BrowserFullscreenMediaHandler *mediaHandler = [BrowserFullscreenMediaHandler new];
        mediaHandler.owner = owner; mediaHandler.token = mediaBridgeToken;
        ((void (*)(id, SEL, id, id))objc_msgSend)(userContentController, addHandler, mediaHandler, @"browserFullscreenMedia");
    }

    NSString *frameClickSecret = [NSUUID UUID].UUIDString;
    id frameClickScript = BrowserCreateUserScript(BrowserFrameClickBridgeScript(frameClickSecret, mediaBridgeToken), 0, NO, nil);
    if (frameClickScript != nil) {
        // Track edits from document start even before the first filter build,
        // independently in every frame, including cross-origin documents.
        id editTracker = BrowserCreateUserScript(@"addEventListener('input',function(){window.__browserAdBlockInputDirty=true},true);", 0, NO, nil);
        BrowserReplaceScriptComponent(userContentController, @"interaction-media-fullscreen", editTracker ? @[frameClickScript, editTracker] : @[frameClickScript]);
    }
}

@interface BrowserUBlockHandler : NSObject
@property (nonatomic, weak) BrowserWebView *owner;
- (void)userContentController:(id)controller didReceiveScriptMessage:(id)message;
@end

@interface BrowserNetworkRequestHandler : NSObject
@property (nonatomic, weak) BrowserWebView *owner;
- (void)userContentController:(id)controller didReceiveScriptMessage:(id)message replyHandler:(void (^)(id, NSString *))reply;
@end

@interface BrowserWebView ()

@property (nullable, nonatomic, strong) id runtimeWebView;
@property (nonatomic, readwrite) NSUInteger documentGeneration;
@property (nonatomic, readwrite) NSUInteger playbackDocumentGeneration;
@property (nonatomic) BOOL waitingForInitialWebsitePaint;
@property (nonatomic) BOOL initialWebsiteCommitted;
@property (nonatomic, readwrite) NSUInteger javaScriptGeneration;
@property (nonatomic, readwrite) BOOL pageFullscreenActive;
@property (nullable, nonatomic, strong) NSURLRequest *lastRequest;
@property (nonatomic) BOOL adBlockRefreshAfterNavigation;
@property (nullable, nonatomic, copy) NSString *lastTitle;
@property (nonatomic, copy) NSString *userAgent;
@property (nonatomic, copy) NSString *websiteLanguage;
@property (nonatomic) BOOL loading;
@property (nonatomic, strong) id userContentController;
@property (nonatomic, copy) NSString *mediaBridgeToken;
@property (nonatomic, strong) NSArray *appliedAdBlockRuleLists;
@property (nonatomic, readwrite) BOOL adBlockEnabled;
@property (nonatomic, readwrite, copy) NSString *adBlockStatus;
@property (nonatomic, strong) UILabel *adBlockPreparingBadge;
@property (nonatomic, strong) UIView *adBlockInitialIndicator;
@property (nonatomic, strong) UIActivityIndicatorView *adBlockInitialSpinner;
@property (nonatomic) BOOL adBlockRuntimePreparing;
@property (nonatomic, strong) BrowserUBlockHandler *uBlockHandler;
@property (nonatomic, strong) BrowserNetworkRequestHandler *networkRequestHandler;
@property (nonatomic) BOOL networkReplyAvailable;
@property (nonatomic) BOOL networkFetchObserved;
@property (nonatomic) BOOL networkXHRObserved;
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSNumber *> *networkRequestCounts;
@property (nonatomic) NSUInteger adBlockPolicyGeneration;
@property (nonatomic) NSUInteger adBlockNavigationGeneration;
@property (nonatomic, copy) NSString *installedAdBlockNativePolicy;
@property (nonatomic, copy) NSString *installedAdBlockNativeSourceConfiguration;
@property (nonatomic, copy) NSString *adBlockDocumentToken;
@property (nonatomic, copy) NSString *adBlockActiveDocumentToken;
@property (nonatomic) BOOL adBlockReloadCheckPending;
@property (nonatomic) BOOL adBlockReloadDeferred;
@property (nonatomic, strong) NSURL *adBlockPolicyURL;
@property (nonatomic) BOOL adBlockIsolatedAvailable;
@property (nonatomic) BOOL adBlockRuntimeAvailable;
@property (nonatomic, copy) NSString *installedUBlockIdentity;
@property (nonatomic) CGFloat lastAppliedPageZoom;
@property (nonatomic) CGFloat lastAppliedTextZoom;

- (void)handleUBlockPolicyMarker:(NSDictionary *)body;
- (BOOL)submitSystemMediaTrackCommand:(BOOL)nextTrack reply:(void (^ _Nullable)(BOOL unavailable))reply;
@property (nonatomic, copy) NSString *adBlockRecoveredPolicy;
- (void)prepareEarlyAdBlockForURL:(NSURL *)URL completion:(void (^)(BOOL ready))completion;
- (void)prepareAdBlockForNavigationURL:(NSURL *)URL;
- (void)matchAdBlockNavigationAction:(id)navigationAction webView:(id)webView mainFrame:(BOOL)mainFrame
                 adBlockPrepared:(BOOL)prepared decisionHandler:(void (^)(NSInteger))decisionHandler;
- (void)webView:(id)webView finishNavigationAction:(id)navigationAction
    adBlockPrepared:(BOOL)prepared decisionHandler:(void (^)(NSInteger))decisionHandler;
@end

@implementation BrowserUBlockHandler
- (void)userContentController:(id)controller didReceiveScriptMessage:(id)message {
    id body = [message valueForKey:@"body"];
    if (![body isKindOfClass:NSDictionary.class]) return;
    if ([body[@"event"] isEqual:@"document-policy"]) {
        id frame = [message valueForKey:@"frameInfo"];
        if ([[frame valueForKey:@"mainFrame"] boolValue]) [self.owner handleUBlockPolicyMarker:body];
        return;
    }
}
@end

@implementation BrowserNetworkRequestHandler
- (void)userContentController:(id)controller didReceiveScriptMessage:(id)message replyHandler:(void (^)(id, NSString *))reply {
    (void)controller;
    BrowserWebView *owner = self.owner;
    NSDictionary *body = BrowserObjectResultForGetter(message, @"body");
    if (!owner || ![body isKindOfClass:NSDictionary.class] || ![body[@"token"] isKindOfClass:NSString.class] ||
        (![body[@"token"] isEqual:owner.adBlockDocumentToken] &&
         ![body[@"token"] isEqual:owner.adBlockActiveDocumentToken])) { reply(@{@"cancel":@YES}, nil); return; }
    NSString *kind = body[@"kind"];
    if ([kind isEqual:@"ready"]) {
        owner.networkFetchObserved |= [body[@"fetch"] isKindOfClass:NSNumber.class] && [body[@"fetch"] boolValue];
        owner.networkXHRObserved |= [body[@"xhr"] isKindOfClass:NSNumber.class] && [body[@"xhr"] boolValue];

        reply(@{@"action":@0}, nil); return;
    }
    if ([kind isEqual:@"event"]) {
        NSString *event = body[@"event"];
        if ([@[@"fetch-blocked", @"xhr-blocked", @"fallback", @"cancelled", @"sync-bypass", @"fetch-modified", @"modifier-bypass", @"worker-ready", @"worker-bypass", @"worker-unready", @"worker-closed"] containsObject:event]) {
            NSUInteger count = [owner.networkRequestCounts[event] unsignedIntegerValue];
            owner.networkRequestCounts[event] = @(MIN(count + 1, 1000000));
        }
        reply(@{@"action":@0}, nil); return;
    }
    NSString *URLString = body[@"url"], *method = body[@"method"], *api = body[@"api"];
    if (![kind isEqual:@"match"] || ![URLString isKindOfClass:NSString.class] || URLString.length > 16384 ||
        ![method isKindOfClass:NSString.class] || method.length > 32 || ![@[@"fetch", @"xhr"] containsObject:api]) {
        reply(@{@"action":@0}, nil); return;
    }
    NSURL *URL = [NSURL URLWithString:URLString];
    if (!URL.host.length || ![@[@"http", @"https"] containsObject:URL.scheme.lowercaseString] || !owner.adBlockEffectiveEnabled) {
        reply(@{@"action":@0}, nil); return;
    }
    id frame = BrowserObjectResultForGetter(message, @"frameInfo");
    NSURLRequest *frameRequest = BrowserObjectResultForGetter(frame, @"request");
    // Origin and top context come from WebKit/the owner, never from page-supplied metadata.
    NSURL *origin = frameRequest.URL;
    if (!origin) { reply(@{@"action":@0}, nil); return; }
    if ([origin.absoluteString isEqual:@"about:blank"]) {
        id security = BrowserObjectResultForGetter(frame, @"securityOrigin");
        NSString *scheme = BrowserObjectResultForGetter(security, @"protocol");
        NSString *host = BrowserObjectResultForGetter(security, @"host");
        if ([@[@"http", @"https"] containsObject:scheme] && host.length) {
            NSURLComponents *components = [NSURLComponents new]; components.scheme = scheme; components.host = host;
            SEL portSelector = NSSelectorFromString(@"port");
            if ([security respondsToSelector:portSelector]) {
                NSInteger port = ((NSInteger (*)(id, SEL))objc_msgSend)(security, portSelector);
                if (port > 0) components.port = @(port);
            }
            origin = components.URL ?: origin;
        }
    }
    NSDictionary *details = @{@"url":URLString, @"originURL":origin.absoluteString ?: @"", @"topURL":owner.request.URL.absoluteString ?: @"",
        @"type":@"xmlhttprequest", @"method":method};
    NSUInteger generation = owner.documentGeneration, policy = owner.adBlockPolicyGeneration;
    NSString *token = body[@"token"];
    NSString *key = [api stringByAppendingString:@"-decisions"];
    owner.networkRequestCounts[key] = @(MIN([owner.networkRequestCounts[key] unsignedIntegerValue] + 1, 1000000));
    __block BOOL finished = NO;
    __weak BrowserWebView *weakOwner = owner;
    void (^finish)(NSDictionary *) = ^(NSDictionary *decision) {
        if (finished) return; finished = YES;
        BrowserWebView *current = weakOwner;
        if (!current || current.documentGeneration != generation || current.adBlockPolicyGeneration != policy ||
            (![token isEqual:current.adBlockDocumentToken] && ![token isEqual:current.adBlockActiveDocumentToken])) { reply(@{@"cancel":@YES}, nil); return; }
        NSInteger action = current.adBlockEffectiveEnabled ? [decision[@"action"] integerValue] : 0;
        NSMutableDictionary *result = [@{@"action":@(action)} mutableCopy];
        if ([api isEqual:@"fetch"] && action != 1 && [decision[@"modifiedURL"] isKindOfClass:NSString.class]) {
            NSURLComponents *before = [NSURLComponents componentsWithURL:URL resolvingAgainstBaseURL:NO];
            NSURLComponents *after = [NSURLComponents componentsWithString:decision[@"modifiedURL"]];
            // Match the same resource with only a changed query; do not expose
            // general redirects or echo unvalidated page-supplied context.
            before.query = nil; after.query = nil;
            if (after.URL && [before.URL isEqual:after.URL]) result[@"modifiedURL"] = decision[@"modifiedURL"];
        }
        reply(result, nil);
    };
    [BrowserAdBlockService matchRequest:details completion:finish];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 4), dispatch_get_main_queue(), ^{
        if (!finished) {
            BrowserWebView *current = weakOwner;
            current.networkRequestCounts[@"fallback"] = @(MIN([current.networkRequestCounts[@"fallback"] unsignedIntegerValue] + 1, 1000000));
            finish(@{@"action":@0});
        }
    });
}
@end

@implementation BrowserWebView

- (void)setDocumentGeneration:(NSUInteger)generation {
    _documentGeneration = generation;
    _playbackDocumentGeneration += 1;
}

- (void)updatePageFullscreenActive:(BOOL)active {
    BOOL exited = self.pageFullscreenActive && !active;
    self.pageFullscreenActive = active;
    if (exited && self.adBlockReloadDeferred) [self reloadWithPreparedAdBlock];
}

- (void)handleUBlockPolicyMarker:(NSDictionary *)body {
    NSString *identity = body[@"identity"];
    if (![identity isKindOfClass:NSString.class] || ![body[@"host"] isEqual:BrowserAdBlockHost(self.request.URL)]) return;
    if ([body[@"token"] isKindOfClass:NSString.class]) self.adBlockActiveDocumentToken = body[@"token"];
    [self updateAdBlockPreparingBadge];
    if ([identity isEqual:self.installedUBlockIdentity]) {
        self.adBlockRecoveredPolicy = nil;
        if (self.window && self.adBlockEffectiveEnabled && self.adBlockRuntimeAvailable && !self.adBlockRuntimePreparing)
            [BrowserAdBlockService recordFiltersAppliedToPage];
        return;
    }
    if ([self.adBlockRecoveredPolicy isEqual:self.installedUBlockIdentity]) return;
    self.adBlockRecoveredPolicy = self.installedUBlockIdentity;
    [self reloadWithPreparedAdBlock];
}

+ (NSString *)dynamicAdBlockPolicyForHost:(NSString *)host { return [BrowserAdBlockService dynamicAdBlockPolicyForHost:host]; }
+ (NSString *)effectiveDynamicAdBlockPolicyForHost:(NSString *)host { return [BrowserAdBlockService effectiveDynamicAdBlockPolicyForHost:host]; }
+ (void)setDynamicAdBlockPolicy:(NSString *)policy forHost:(NSString *)host { [BrowserAdBlockService setDynamicAdBlockPolicy:policy forHost:host]; }

- (void)setAdBlockStatus:(NSString *)status {
    _adBlockStatus = [status copy];
    [self updateAdBlockPreparingBadge];
}

- (void)updateAdBlockInitialIndicatorVisible:(BOOL)visible {
    if (visible && !self.adBlockInitialIndicator) {
        UIView *indicator = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 400, 344)];
        CGFloat width = CGRectGetWidth(indicator.bounds);
        CGFloat shieldSize = 192;
        UIImageView *shield = [[UIImageView alloc] initWithFrame:CGRectMake((width - shieldSize) / 2, 0, shieldSize, shieldSize)];
        shield.image = [UIImage imageNamed:@"AdBlockPreparing"];
        shield.contentMode = UIViewContentModeScaleAspectFit;

        UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(0, 205, width, 49)];
        title.text = @"Ad Block";
        title.font = [UIFont systemFontOfSize:39 weight:UIFontWeightSemibold];
        title.textColor = BrowserTVFocusedSurfaceColor();
        title.textAlignment = NSTextAlignmentCenter;

        UILabel *message = [[UILabel alloc] initWithFrame:CGRectMake(0, 254, width, 36)];
        message.text = @"Preparing filters…";
        message.font = [UIFont systemFontOfSize:26 weight:UIFontWeightMedium];
        message.textColor = [BrowserTVFocusedSurfaceColor() colorWithAlphaComponent:0.76];
        message.textAlignment = NSTextAlignmentCenter;

        UIActivityIndicatorView *spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleLarge];
        spinner.color = BrowserTVFocusedSurfaceColor();
        spinner.center = CGPointMake(width / 2, 325);

        indicator.userInteractionEnabled = NO;
        indicator.isAccessibilityElement = YES;
        indicator.accessibilityIdentifier = @"AdBlockInitialPreparation";
        indicator.accessibilityLabel = @"Ad Block, preparing filters";
        for (UIView *view in @[shield, title, message, spinner]) [indicator addSubview:view];
        [self addSubview:indicator];
        self.adBlockInitialIndicator = indicator;
        self.adBlockInitialSpinner = spinner;
    }
    self.adBlockInitialIndicator.hidden = !visible;
    if (visible) {
        self.adBlockInitialIndicator.center = CGPointMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds));
        [self bringSubviewToFront:self.adBlockInitialIndicator];
        [self.adBlockInitialSpinner startAnimating];
    } else {
        [self.adBlockInitialSpinner stopAnimating];
    }
}

- (void)updateAdBlockPreparingBadge {
    NSURL *URL = self.adBlockPolicyURL ?: self.request.URL;
    BOOL website = [@[@"http", @"https"] containsObject:URL.scheme.lowercaseString];
    BOOL pending = self.adBlockRuntimePreparing || ![self.adBlockStatus isEqualToString:@"on"] ||
        !self.adBlockRuntimeAvailable || ![BrowserAdBlockService.networkSummary[@"available"] boolValue] ||
        BrowserAdBlockService.nativePreparationFailed ||
        ![self.adBlockActiveDocumentToken isEqualToString:self.adBlockDocumentToken];
    BOOL failed = [@[@"update-failed", @"unavailable", @"installation-unavailable"] containsObject:self.adBlockStatus];
    BOOL visible = website && self.adBlockEnabled && BrowserAdBlockSiteEnabled(URL) && pending;
    BOOL preparingOnBlankPage = visible && !failed && self.window && self.loading && self.waitingForInitialWebsitePaint &&
        (self.adBlockRuntimePreparing || self.adBlockPolicyPreparing);
    [self updateAdBlockInitialIndicatorVisible:preparingOnBlankPage];
    BOOL reloadPending = self.adBlockReloadDeferred && !self.adBlockRuntimePreparing;
    visible = visible && !preparingOnBlankPage && (failed || reloadPending);
    if (visible && !self.adBlockPreparingBadge) {
        UILabel *badge = [[UILabel alloc] init];
        badge.font = [UIFont systemFontOfSize:16 weight:UIFontWeightMedium];
        badge.textColor = [UIColor colorWithWhite:1 alpha:0.78];
        badge.backgroundColor = [BrowserTVToggleBadgeColor(NO) colorWithAlphaComponent:0.35];
        badge.textAlignment = NSTextAlignmentCenter;
        badge.layer.cornerRadius = 11;
        badge.layer.masksToBounds = YES;
        badge.userInteractionEnabled = NO;
        badge.accessibilityIdentifier = @"AdBlockPreparingBadge";
        self.adBlockPreparingBadge = badge;
        [self addSubview:badge];
    }
    self.adBlockPreparingBadge.text = failed ? @"Ad Block · Not ready" : @"Ad Block · Reload pending";
    self.adBlockPreparingBadge.hidden = !visible;
    [self setNeedsLayout];
}

- (BOOL)adBlockPolicyPreparing { return [self.adBlockStatus isEqualToString:@"loading"]; }

- (NSArray<NSDictionary *> *)adBlockDiagnosticSections {
    NSUInteger scripts = 0, cosmetics = 0, unsupported = 0;
    for (NSDictionary *count in BrowserAdBlockService.statistics.allValues) {
        scripts += [count[@"scriptlet"] unsignedIntegerValue];
        cosmetics += [count[@"cosmetic"] unsignedIntegerValue];
        unsupported += [count[@"unsupported"] unsignedIntegerValue];
    }
    NSString *(^number)(NSUInteger) = ^NSString *(NSUInteger value) { return [NSString stringWithFormat:@"%lu", (unsigned long)value]; };
    NSString *(^observed)(NSString *) = ^NSString *(NSString *key) { return number([self.networkRequestCounts[key] unsignedIntegerValue]); };
    NSDictionary *bake = BrowserAdBlockService.lastFilterBake;
    NSDictionary *stages = [bake[@"stages"] isKindOfClass:NSDictionary.class] ? bake[@"stages"] : @{};
    NSString *(^stageTime)(NSString *) = ^NSString *(NSString *key) {
        NSNumber *seconds = [stages[key] isKindOfClass:NSNumber.class] ? stages[key] : nil;
        return seconds ? [NSString stringWithFormat:@"%.1f s", seconds.doubleValue] : @"—";
    };
    NSDate *completed = [bake[@"completedAt"] isKindOfClass:NSDate.class] ? bake[@"completedAt"] : nil;
    NSString *date = completed ? [NSDateFormatter localizedStringFromDate:completed dateStyle:NSDateFormatterMediumStyle timeStyle:NSDateFormatterMediumStyle] : @"Not recorded yet";
    NSDictionary *network = BrowserAdBlockService.networkSummary;
    NSString *networkState = network[@"available"] ? ([network[@"available"] boolValue] ? @"Available" : @"Unavailable") : @"Preparing";
    NSMutableArray *sections = [NSMutableArray arrayWithArray:@[
        @{@"title":@"Preparation", @"metrics":@[
            @[@"Last successful bake", date],
            @[@"Preparation time", completed ? [NSString stringWithFormat:@"%.1f s", [bake[@"duration"] doubleValue]] : @"—"],
            @[@"Applied to page · total", bake[@"appliedDuration"] ? [NSString stringWithFormat:@"%.1f s", [bake[@"appliedDuration"] doubleValue]] : (completed ? @"Reload pending" : @"—")],
            @[@"Current page", ![self.adBlockActiveDocumentToken isEqualToString:self.adBlockDocumentToken] ? @"Reload pending" : (self.adBlockRuntimePreparing ? @"Preparing" : @"Current policy")],
            @[@"WebKit rules", self.adBlockStatus ?: @"off"],
            @[@"Advanced runtime", self.adBlockRuntimeAvailable ? @"Available" : @"Inactive"]]},
        @{@"title":@"Parallel preparation stages", @"metrics":@[
            @[@"List conversion", stageTime(@"nativeConversion")],
            @[@"WebKit compilation", stageTime(@"nativeWebKit")],
            @[@"Network engine", stageTime(@"network")],
            @[@"Page rules and scripts", stageTime(@"extended")]]},
        @{@"title":@"Filtering engines", @"metrics":@[
            @[@"Network core", networkState], @[@"Network filters", number([network[@"count"] unsignedIntegerValue])],
            @[@"Scriptlet rules", number(scripts)], @[@"Cosmetic rules", number(cosmetics)],
            @[@"Unsupported advanced", number(unsupported)], @[@"Isolated world", self.adBlockIsolatedAvailable ? @"Available" : @"Inactive"]]},
        @{@"title":@"Page and Blob-worker adapters", @"metrics":@[
            @[@"Reply bridge", self.networkReplyAvailable ? @"Available" : @"Unavailable"],
            @[@"Observed fetch / XHR", [NSString stringWithFormat:@"%@ / %@", self.networkFetchObserved ? @"Yes" : @"No", self.networkXHRObserved ? @"Yes" : @"No"]],
            @[@"Fetch decisions / blocks", [NSString stringWithFormat:@"%@ / %@", observed(@"fetch-decisions"), observed(@"fetch-blocked")]],
            @[@"XHR decisions / blocks", [NSString stringWithFormat:@"%@ / %@", observed(@"xhr-decisions"), observed(@"xhr-blocked")]],
            @[@"Fallback / sync XHR bypass", [NSString stringWithFormat:@"%@ / %@", observed(@"fallback"), observed(@"sync-bypass")]],
            @[@"Workers ready", observed(@"worker-ready")],
            @[@"Workers bypassed / unready", [NSString stringWithFormat:@"%@ / %@", observed(@"worker-bypass"), observed(@"worker-unready")]],
            @[@"Resource interception", @"Partial · WebKit fallback"]]}
    ]];
    NSDictionary *rejected = BrowserAdBlockService.runtime[@"rejected"];
    NSArray *reasons = @[@"syntax", @"response-body", @"response-header", @"scriptlet-name", @"untrusted-scriptlet", @"cosmetic", @"response-filter"];
    NSDictionary *titles = @{@"syntax":@"Invalid syntax", @"response-body":@"HTML delivery pending", @"response-header":@"Header delivery pending", @"scriptlet-name":@"Unknown scriptlet", @"untrusted-scriptlet":@"Trusted source required", @"cosmetic":@"Cosmetic compilation", @"response-filter":@"Other delivery pending"};
    NSMutableArray *metrics = [NSMutableArray array];
    for (NSString *reason in reasons) if ([rejected[reason] unsignedIntegerValue])
        [metrics addObject:@[titles[reason], number([rejected[reason] unsignedIntegerValue])]];
    if (metrics.count) [sections addObject:@{@"title":@"Advanced rejection reasons", @"metrics":metrics}];
    return sections;
}

- (NSString *)adBlockDiagnosticSummary {
    NSMutableArray *lines = [NSMutableArray array];
    for (NSDictionary *section in self.adBlockDiagnosticSections) {
        [lines addObject:section[@"title"]];
        for (NSArray *metric in section[@"metrics"]) [lines addObject:[NSString stringWithFormat:@"%@: %@", metric[0], metric[1]]];
    }
    return [lines componentsJoinedByString:@"\n"];
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (!self.window) {
        [self resetFramePointer];
        [self setFullscreenMediaControlsSuspended:YES];
    }
    [self updateAdBlockPreparingBadge];
}

// ABI and command values follow WebKit's MediaRemoteSPI.h and its MediaSession
// sendMediaRemoteCommand helper. Send to system Now Playing, letting WebKit select
// the actual media session rather than guessing which DOM frame owns its handler.
- (BOOL)sendSystemMediaTrackCommand:(BOOL)nextTrack {
    return [self submitSystemMediaTrackCommand:nextTrack reply:nil];
}

- (void)sendSystemMediaTrackCommand:(BOOL)nextTrack unavailableCompletion:(void (^)(BOOL))completion {
    __block BOOL finished = NO;
    void (^finish)(BOOL) = ^(BOOL unavailable) {
        if (finished) return;
        finished = YES;
        completion(unavailable);
    };
    if (![self submitSystemMediaTrackCommand:nextTrack reply:finish]) { finish(YES); return; }
    // No answer is ambiguous, never permission to submit another action.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{ finish(NO); });
}

- (BOOL)submitSystemMediaTrackCommand:(BOOL)nextTrack reply:(void (^)(BOOL))reply {
    if (!self.runtimeWebView || !self.window || self.loading ||
        UIApplication.sharedApplication.applicationState != UIApplicationStateActive) return NO;
    typedef Boolean (*SendCommandFunction)(uint32_t, CFDictionaryRef, void *, CFStringRef,
                                           uint32_t, dispatch_queue_t, void (^)(uint32_t, CFArrayRef));
    static SendCommandFunction sendCommand;
    static void *framework;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        framework = dlopen("/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote", RTLD_NOW | RTLD_LOCAL);
        if (framework) sendCommand = (SendCommandFunction)dlsym(framework, "MRMediaRemoteSendCommandToApp");
    });
    uint32_t command = nextTrack ? 4 : 5; // MRMediaRemoteCommandNextTrack / PreviousTrack.
    if (!sendCommand) {
        return NO;
    }
    // NULL origin/app matches WebKit's test helper: the current Now Playing client
    // can be WebKit's GPU process, so targeting our app bundle would miss it.
    Boolean accepted = sendCommand(command, NULL, NULL, NULL, 0, dispatch_get_main_queue(),
        ^(uint32_t error, CFArrayRef statuses) {
            NSArray *results = (__bridge NSArray *)statuses;
                    // WebKit's MediaRemoteSPI.h: NoActionableNowPlayingItem = 10.
            // NoSuchContent might instead be a legitimate playlist boundary.
            BOOL unavailable = error == 0 && results.count > 0;
            for (id result in results) {
                if (![result isKindOfClass:NSNumber.class] || [result unsignedIntValue] != 10) unavailable = NO;
            }
            if (reply) reply(unavailable);
        });
    // Do not send a second JS command after an ambiguous system result: that can
    // advance twice if the first command already reached the player.
    return YES;
}

- (void)setFullscreenMediaControlsSuspended:(BOOL)suspended {
    _fullscreenMediaSuspended = suspended;
    if (suspended) [self evaluateJavaScript:@"window.__browserTVResetClickSequence && window.__browserTVResetClickSequence()" completionHandler:^(__unused NSString *result, __unused NSError *error) {}];
    BOOL active = !suspended && self.window && UIApplication.sharedApplication.applicationState == UIApplicationStateActive;
    NSString *script = [NSString stringWithFormat:@"window.__browserTVSetFullscreenMediaSuspended && window.__browserTVSetFullscreenMediaSuspended(%@);window.__browserTVSetAutomaticVLCCapture && window.__browserTVSetAutomaticVLCCapture(%@,%@)",
        suspended ? @"true" : @"false", BrowserPreferencesStore.automaticWebVLCEnabled ? @"true" : @"false", active ? @"true" : @"false"];
    [self evaluateJavaScript:script completionHandler:^(__unused NSString *result, __unused NSError *error) {}];
}

+ (NSArray *)adBlockSources { return [BrowserAdBlockService adBlockSources]; }
+ (BOOL)adBlockSourceEnabled:(NSString *)identifier { return [BrowserAdBlockService adBlockSourceEnabled:identifier]; }
+ (void)setAdBlockSource:(NSString *)identifier enabled:(BOOL)enabled { [BrowserAdBlockService setAdBlockSource:identifier enabled:enabled]; }
+ (NSString *)adBlockSourceStatus:(NSString *)identifier { return [BrowserAdBlockService adBlockSourceStatus:identifier]; }
+ (NSString *)adBlockUserFilters { return [BrowserAdBlockService adBlockUserFilters]; }
+ (void)refreshAdBlockSources { [BrowserAdBlockService refreshAdBlockSources]; }

- (instancetype)initWithFrame:(CGRect)frame {
    return [self initWithUserAgent:nil allowsInlineMediaPlayback:YES];
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
        [self commonInitWithUserAgent:nil allowsInlineMediaPlayback:YES];
    }
    return self;
}

- (instancetype)initWithUserAgent:(NSString *)userAgent allowsInlineMediaPlayback:(BOOL)allowsInlineMediaPlayback {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        [self commonInitWithUserAgent:userAgent allowsInlineMediaPlayback:allowsInlineMediaPlayback];
    }
    return self;
}

- (void)commonInitWithUserAgent:(NSString *)userAgent allowsInlineMediaPlayback:(BOOL)allowsInlineMediaPlayback {
    BrowserEnsureWebKitRuntimeLoaded();
    [BrowserWebView applyNativeWebsiteLanguage];

    self.backgroundColor = UIColor.blackColor;
    _fullscreenMediaSuspended = YES;
    self.userAgent = userAgent;
    self.pageZoomFactor = 1.0;
    self.textZoomFactor = 1.0;

    Class configurationClass = NSClassFromString(kBrowserWebViewConfigurationClassName);
    Class webViewClass = NSClassFromString(kBrowserWebViewClassName);
    if (configurationClass == Nil || webViewClass == Nil) {
        return;
    }

    id configuration = ((id (*)(id, SEL))objc_msgSend)((id)configurationClass, @selector(new));
    // Remote commands and episode transitions run outside a DOM user gesture.
    // Do not make websites retry their next video with muted autoplay.
    SEL mediaUserActionSelector = NSSelectorFromString(@"setMediaTypesRequiringUserActionForPlayback:");
    if ([configuration respondsToSelector:mediaUserActionSelector]) {
        ((void (*)(id, SEL, NSUInteger))objc_msgSend)(configuration, mediaUserActionSelector, 0);
    }
    SEL allowsInlineMediaPlaybackSelector = NSSelectorFromString(@"setAllowsInlineMediaPlayback:");
    if (configuration != nil && [configuration respondsToSelector:allowsInlineMediaPlaybackSelector]) {
        ((void (*)(id, SEL, BOOL))objc_msgSend)(configuration, allowsInlineMediaPlaybackSelector, allowsInlineMediaPlayback);
    }
    SEL dataStoreSetter = NSSelectorFromString(@"setWebsiteDataStore:");
    id dataStore = BrowserPersistentWebsiteDataStore();
    if (dataStore && [configuration respondsToSelector:dataStoreSetter])
        ((void (*)(id, SEL, id))objc_msgSend)(configuration, dataStoreSetter, dataStore);
    BrowserConfigurePrivateMediaPreferences(configuration);
    self.mediaBridgeToken = [@"browserMedia_" stringByAppendingString:NSUUID.UUID.UUIDString];
    BrowserInstallUserScripts(configuration, self.mediaBridgeToken, self);
    SEL userContentControllerSelector = NSSelectorFromString(@"userContentController");
    if ([configuration respondsToSelector:userContentControllerSelector]) {
        self.userContentController = ((id (*)(id, SEL))objc_msgSend)(configuration, userContentControllerSelector);
    }
    [self applyWebsiteLanguage];

    self.networkRequestHandler = [BrowserNetworkRequestHandler new]; self.networkRequestHandler.owner = self;
    Class worldClass = NSClassFromString(@"WKContentWorld");
    SEL pageWorldSelector = NSSelectorFromString(@"pageWorld");
    SEL replySelector = NSSelectorFromString(@"addScriptMessageHandlerWithReply:contentWorld:name:");
    if ([worldClass respondsToSelector:pageWorldSelector] && [self.userContentController respondsToSelector:replySelector]) {
        id pageWorld = ((id (*)(id, SEL))objc_msgSend)((id)worldClass, pageWorldSelector);
        if (pageWorld) {
            ((void (*)(id, SEL, id, id, id))objc_msgSend)(self.userContentController, replySelector, self.networkRequestHandler, pageWorld, @"browserNetwork");
            self.networkReplyAvailable = YES;
        }
    }

    self.uBlockHandler = [BrowserUBlockHandler new]; self.uBlockHandler.owner = self;
    SEL uBlockHandlerSelector = NSSelectorFromString(@"addScriptMessageHandler:name:");
    if ([self.userContentController respondsToSelector:uBlockHandlerSelector])
        ((void (*)(id, SEL, id, id))objc_msgSend)(self.userContentController, uBlockHandlerSelector, self.uBlockHandler, @"browserUBlock");
    id webViewObject = ((id (*)(id, SEL))objc_msgSend)((id)webViewClass, @selector(alloc));
    SEL initializer = NSSelectorFromString(@"initWithFrame:configuration:");
    webViewObject = ((id (*)(id, SEL, CGRect, id))objc_msgSend)(webViewObject, initializer, self.bounds, configuration);
    if (webViewObject == nil) {
        return;
    }

    self.runtimeWebView = webViewObject;
#if DEBUG
    // Allow Safari to inspect the authorized development build on TV.
    BrowserSetBooleanSelectorIfAvailable(webViewObject, @"setInspectable:", BrowserPreferencesStore.debugEnabled);
#endif
    [webViewObject addObserver:self forKeyPath:@"URL" options:0 context:&kBrowserNavigationURLObservationContext];
    [webViewObject addObserver:self forKeyPath:@"loading" options:0 context:&kBrowserNavigationURLObservationContext];
    UIView *runtimeView = (UIView *)webViewObject;
    runtimeView.frame = self.bounds;
    runtimeView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;

    SEL navigationDelegateSelector = NSSelectorFromString(@"setNavigationDelegate:");
    if ([webViewObject respondsToSelector:navigationDelegateSelector]) {
        ((void (*)(id, SEL, id))objc_msgSend)(webViewObject, navigationDelegateSelector, self);
    }

    SEL UIDelegateSelector = NSSelectorFromString(@"setUIDelegate:");
    if ([webViewObject respondsToSelector:UIDelegateSelector]) {
        ((void (*)(id, SEL, id))objc_msgSend)(webViewObject, UIDelegateSelector, self);
    }

    [self setInitialPageBackdropVisible:YES];
    [self addSubview:runtimeView];
    [self setUserAgent:userAgent];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(adBlockRulesDidUpdate:)
                                                 name:BrowserAdBlockRulesDidUpdateNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(debugSettingsDidChange:)
                                                 name:BrowserDebugEnabledDidChangeNotification object:nil];
    [self setAdBlockEnabled:[[NSUserDefaults standardUserDefaults] boolForKey:kBrowserAdBlockEnabledDefaultsKey]];
}

- (void)setInitialPageBackdropVisible:(BOOL)visible {
    self.waitingForInitialWebsitePaint = visible;
    self.initialWebsiteCommitted = NO;
    // Paint behind WebKit, not over it. Site backgrounds and content can paint
    // immediately; only the default blank canvas is transparent while waiting.
    self.backgroundColor = visible ? [UIColor colorWithWhite:0.12 alpha:1] : UIColor.blackColor;
    UIView *runtimeView = self.runtimeWebView;
    runtimeView.backgroundColor = visible ? UIColor.clearColor : nil;
    runtimeView.opaque = !visible;
    SEL progress = NSSelectorFromString(@"_setObservedRenderingProgressEvents:");
    if ([runtimeView respondsToSelector:progress])
        ((void (*)(id, SEL, NSUInteger))objc_msgSend)(runtimeView, progress, visible ? kBrowserFirstVisuallyNonEmptyLayout : 0);
    [self updateAdBlockPreparingBadge];
}

- (void)_webView:(id)webView renderingProgressDidChange:(NSUInteger)events {
    if (webView == self.runtimeWebView && self.initialWebsiteCommitted && (events & kBrowserFirstVisuallyNonEmptyLayout))
        [self setInitialPageBackdropVisible:NO];
}

- (void)debugSettingsDidChange:(NSNotification *)notification {
    (void)notification;
#if DEBUG
    if (!NSThread.isMainThread) {
        __weak typeof(self) weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf debugSettingsDidChange:nil]; });
        return;
    }
    BrowserSetBooleanSelectorIfAvailable(self.runtimeWebView, @"setInspectable:", BrowserPreferencesStore.debugEnabled);
#endif
}

- (void)adBlockRulesDidUpdate:(NSNotification *)notification {
    if (self.adBlockEnabled) {
        [self refreshAdBlockWithExplicitReload:[notification.userInfo[@"explicitReload"] boolValue]];
    }
}

- (BOOL)adBlockSiteEnabled { return BrowserAdBlockSiteEnabled(self.request.URL); }
- (BOOL)adBlockEffectiveEnabled { return self.adBlockEnabled && BrowserAdBlockSiteEnabled(self.adBlockPolicyURL ?: self.request.URL); }
- (void)setAdBlockSiteEnabled:(BOOL)enabled { [BrowserAdBlockService setSiteEnabled:enabled forURL:self.request.URL]; }

- (void)replaceUBlockScripts:(NSDictionary *)runtime forURL:(NSURL *)URL enabled:(BOOL)enabled {
    // A last-good callback can race a newly completed full preparation. Bind
    // registration to the actual immutable payload, never a newer global ID.
    NSString *artifact = [runtime[@"artifactIdentity"] isKindOfClass:NSString.class] ? runtime[@"artifactIdentity"] : nil;
    NSString *identity = [NSString stringWithFormat:@"%@-%@-%d", artifact ?: BrowserAdBlockService.runtimeIdentifier ?: @"", BrowserAdBlockHost(URL), enabled];
    if ([self.installedUBlockIdentity isEqualToString:identity]) return;
    self.installedUBlockIdentity = nil;
    self.adBlockDocumentToken = NSUUID.UUID.UUIDString;
    self.networkRequestCounts = [NSMutableDictionary dictionary];
    self.networkFetchObserved = NO; self.networkXHRObserved = NO;
    id controller = self.userContentController;
    if (!controller) return;
    NSMutableArray *retained = [NSMutableArray array];
    NSDictionary *markerData = @{@"identity":identity, @"token":self.adBlockDocumentToken};
    NSString *markerJSON = [[NSString alloc] initWithData:[NSJSONSerialization dataWithJSONObject:markerData options:0 error:nil] encoding:NSUTF8StringEncoding];
    NSString *markerSource = [NSString stringWithFormat:@"/* BrowserUBlockPolicy */(function(){const policy=%@;addEventListener('pageshow',function(){try{webkit.messageHandlers.browserUBlock.postMessage({event:'document-policy',identity:policy.identity,token:policy.token,host:location.hostname.toLowerCase().replace(/\\.$/,'')})}catch(e){}})})();", markerJSON];
    id marker = BrowserCreateUserScript(markerSource, 0, YES, nil);
    if (marker) [retained addObject:marker];
    NSMutableArray *requestScripts = [NSMutableArray array];
    if (enabled && self.networkReplyAvailable) {
        NSString *path = [NSBundle.mainBundle pathForResource:@"UBlockRequests" ofType:@"js"];
        NSString *source = path ? [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil] : nil;
        NSData *data = [NSJSONSerialization dataWithJSONObject:@{@"token":self.adBlockDocumentToken} options:0 error:nil];
        NSString *JSON = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
        if (source.length && JSON.length) {
            id script = BrowserCreateUserScript([source stringByReplacingOccurrencesOfString:@"__BROWSER_CONFIG__" withString:JSON], 0, NO, nil);
            if (script) [requestScripts addObject:script];
        }
    }
    BrowserReplaceScriptComponent(controller, @"network-requests", requestScripts);
    self.adBlockIsolatedAvailable = NO;
    self.adBlockRuntimeAvailable = runtime != nil;
    if (enabled && runtime) {
        NSDictionary *configuration = @{@"enabled":@YES, @"topHost":BrowserAdBlockHost(URL), @"token":self.adBlockDocumentToken,
            @"debug":@NO};
        NSString *JSON = [[NSString alloc] initWithData:[NSJSONSerialization dataWithJSONObject:configuration options:0 error:nil] encoding:NSUTF8StringEncoding];
        Class scriptClass = NSClassFromString(kBrowserUserScriptClassName);
        Class worldClass = NSClassFromString(@"WKContentWorld");
        SEL worldSelector = NSSelectorFromString(@"worldWithName:");
        SEL isolatedInitializer = NSSelectorFromString(@"initWithSource:injectionTime:forMainFrameOnly:inContentWorld:");
        id isolatedWorld = nil;
        if ([worldClass respondsToSelector:worldSelector] && [scriptClass instancesRespondToSelector:isolatedInitializer])
            isolatedWorld = ((id (*)(id, SEL, id))objc_msgSend)((id)worldClass, worldSelector, @"BrowserUBlock");
        SEL handlerSelector = NSSelectorFromString(@"addScriptMessageHandler:contentWorld:name:");
        // The world handler is installed once for this controller.
        if (isolatedWorld && [controller respondsToSelector:handlerSelector] && !objc_getAssociatedObject(controller, @selector(replaceUBlockScripts:forURL:enabled:))) {
            ((void (*)(id, SEL, id, id, id))objc_msgSend)(controller, handlerSelector, self.uBlockHandler, isolatedWorld, @"browserUBlock");
            objc_setAssociatedObject(controller, @selector(replaceUBlockScripts:forURL:enabled:), @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        for (NSString *world in @[@"MAIN", @"ISOLATED"]) {
            BOOL isolated = [world isEqualToString:@"ISOLATED"];
            if (isolated && isolatedWorld == nil) { continue; }
            NSString *source = runtime[@"scripts"][world];
            if (source.length == 0) continue;
            NSString *artifact = [runtime[@"artifactIdentity"] isKindOfClass:NSString.class] ? runtime[@"artifactIdentity"] : nil;
            BOOL separateConfiguration = [runtime[@"format"] integerValue] == 4 &&
                [runtime[@"configurationMode"] isEqual:@"separate-v1"];
            NSString *worldName = isolated ? @"BrowserUBlock" : nil;
            id script;
            if (separateConfiguration) {
                NSString *configurationSource = [NSString stringWithFormat:
                    @"Object.defineProperty(globalThis,'__browserUBlockPendingConfiguration',{value:%@,configurable:true,writable:true});", JSON];
                id configurationScript = BrowserCreateUserScript(configurationSource, 0, NO, worldName);
                if (!configurationScript) continue;
                script = artifact.length ? BrowserCachedUBlockUserScript(source, worldName, artifact) :
                    BrowserCreateUserScript(source, 0, NO, worldName);
                if (script) [retained addObject:configurationScript];
            } else {
                source = [source stringByReplacingOccurrencesOfString:@"__BROWSER_CONFIG__" withString:JSON];
                script = BrowserCreateUserScript(source, 0, NO, worldName);
            }
            if (script) { [retained addObject:script]; if (isolated) self.adBlockIsolatedAvailable = YES; }
        }
    }
    BrowserReplaceScriptComponent(controller, @"ublock", retained);
    self.installedUBlockIdentity = identity;
    [self updateAdBlockPreparingBadge];
}

- (void)prepareAdBlockForURL:(NSURL *)URL completion:(void (^)(BOOL))completion {
    NSUInteger policy = ++self.adBlockPolicyGeneration;
    NSUInteger rulesGeneration = BrowserAdBlockService.generation;
    self.adBlockPolicyURL = URL;
    BOOL enabled = self.adBlockEnabled && BrowserAdBlockSiteEnabled(URL);
    NSString *dynamicPolicy = [BrowserAdBlockPolicy effectivePolicyForHost:BrowserAdBlockHost(URL)
        policies:[NSUserDefaults.standardUserDefaults dictionaryForKey:@"AdBlockDynamicSitePolicies"]];
    __block BOOL applied = NO;
    __block BOOL finished = NO, failed = NO, restarted = NO;
    __weak typeof(self) weakSelf = self;
    void (^complete)(BOOL) = ^(BOOL ready) {
        if (finished) return;
        finished = YES;
        if (completion) completion(ready);
    };
    void (^apply)(NSArray *, NSDictionary *) = ^(NSArray *ruleLists, NSDictionary *runtime) {
        BrowserWebView *owner = weakSelf;
        if (!owner || policy != owner.adBlockPolicyGeneration) { complete(NO); return; }
        if (rulesGeneration != BrowserAdBlockService.generation ||
            enabled != (owner.adBlockEnabled && BrowserAdBlockSiteEnabled(URL))) {
            restarted = YES;
            [owner prepareAdBlockForURL:URL completion:complete]; return;
        }
        if (![BrowserAdBlockService applyNativeRules:ruleLists toController:owner.userContentController replacing:owner.appliedAdBlockRuleLists]) {
            failed = YES;
            owner.adBlockStatus = @"installation-unavailable"; complete(NO); return;
        }
        owner.appliedAdBlockRuleLists = ruleLists;
        owner.installedAdBlockNativePolicy = enabled ? dynamicPolicy : nil;
        owner.installedAdBlockNativeSourceConfiguration = enabled ? BrowserAdBlockEnabledSourceConfiguration() : nil;
        owner.adBlockStatus = failed ? @"update-failed" :
            (enabled ? @"on" : (owner.adBlockEnabled ? @"site-off" : @"off"));
        [NSNotificationCenter.defaultCenter postNotificationName:BrowserAdBlockSourceStatusDidChangeNotification object:nil];
        applied = YES;
    };
    if (!enabled) {
        self.adBlockRuntimePreparing = NO;
        apply(@[], nil);
        [self replaceUBlockScripts:nil forURL:URL enabled:NO];
        if (applied) complete(YES);
        return;
    }
    self.adBlockRuntimePreparing = YES;
    self.adBlockStatus = @"loading";
    NSTimeInterval preparationStarted = NSProcessInfo.processInfo.systemUptime;
    __block BOOL nativeReady = NO, runtimeReady = NO;
    __block NSDictionary *preparedRuntime;
    void (^finishPreparation)(void) = ^{
        BrowserWebView *owner = weakSelf;
        if (finished || failed || restarted || !nativeReady || !runtimeReady || !owner || policy != owner.adBlockPolicyGeneration ||
            rulesGeneration != BrowserAdBlockService.generation || enabled != owner.adBlockEffectiveEnabled) return;
        owner.adBlockRuntimePreparing = NO;
        [BrowserAdBlockService recordCompletedPreparationSince:preparationStarted];
        if (owner.window && [owner.adBlockActiveDocumentToken isEqualToString:owner.adBlockDocumentToken])
            [BrowserAdBlockService recordFiltersAppliedToPage];
        [owner updateAdBlockPreparingBadge];
        complete(YES);
    };
    BrowserLoadAdBlockRuleList(dynamicPolicy, ^(NSArray *ruleLists, NSError *error) {
        if (restarted) return;
        if (!weakSelf || policy != weakSelf.adBlockPolicyGeneration) { complete(NO); return; }
        if (!ruleLists || error || BrowserAdBlockService.nativePreparationFailed) {
            failed = YES;
            // On a first preparation, any valid partial protection is useful,
            // but it must never be reported as a successful complete bake.
            if (ruleLists && weakSelf.appliedAdBlockRuleLists.count == 0) apply(ruleLists, nil);
            weakSelf.adBlockRuntimePreparing = NO;
            weakSelf.adBlockStatus = @"update-failed";
            [NSNotificationCenter.defaultCenter postNotificationName:BrowserAdBlockSourceStatusDidChangeNotification object:nil];
            complete(NO);
            return;
        }
        apply(ruleLists, nil);
        if (!applied) return;
        nativeReady = YES;
        finishPreparation();
    });
    // Start full-core and extended preparation without waiting for native
    // conversion/WebKit compilation. Completion still fires just once.
    BrowserLoadUBlockRuntime(^(NSDictionary *runtime) {
        if (restarted) return;
        BrowserWebView *owner = weakSelf;
        if (!owner || policy != owner.adBlockPolicyGeneration) { complete(NO); return; }
        if (rulesGeneration != BrowserAdBlockService.generation || enabled != owner.adBlockEffectiveEnabled) {
            restarted = YES;
            [owner prepareAdBlockForURL:URL completion:complete]; return;
        }
        NSDictionary *network = BrowserAdBlockService.networkSummary;
        runtimeReady = runtime != nil && BrowserAdBlockService.runtimeCurrent &&
            [network[@"available"] boolValue] && ![network[@"stale"] boolValue] &&
            [network[@"identity"] isEqual:BrowserAdBlockService.runtimeIdentifier];
        preparedRuntime = runtime;
        if (!runtimeReady) {
            failed = YES;
            owner.adBlockRuntimePreparing = NO;
            owner.adBlockStatus = @"update-failed";
            complete(NO);
            return;
        }
        // Register at document start as soon as the runtime is ready. Native
        // WebKit compilation must not hold already prepared page protection.
        [owner replaceUBlockScripts:preparedRuntime forURL:URL enabled:enabled];
        finishPreparation();
    });
}

// A page may start with the already installed protection while new lists compile.
// Once preparation changes the policy, reload that document exactly once.
- (void)reloadWithPreparedAdBlock {
    // Reload only the requested page, never its previous about:blank document.
    // Once WebKit has reached it, do not wait for every iframe/resource to finish.
    if (![self.currentURL isEqual:self.adBlockPolicyURL]) {
        self.adBlockRefreshAfterNavigation = YES;
        return;
    }
    self.adBlockRefreshAfterNavigation = NO;
    if ([BrowserAdBlockService explicitRebuildReadyToApply]) {
        // Rebuild Filters is an explicit user action, just like Reload. It
        // must complete the requested upgrade even with opaque ad/video frames.
        if (self.loading) { self.adBlockRefreshAfterNavigation = YES; return; }
        [self reloadRuntimeWebView];
        return;
    }
    self.adBlockReloadDeferred = YES;
    [self updateAdBlockPreparingBadge];
    if (self.adBlockReloadCheckPending || !self.window || self.pageFullscreenActive ||
        UIApplication.sharedApplication.applicationState != UIApplicationStateActive ||
        self.window.rootViewController.presentedViewController) return;
    self.adBlockReloadCheckPending = YES;
    NSUInteger policy = self.adBlockPolicyGeneration;
    __weak typeof(self) weakSelf = self;
    // Keep playback, edited fields and opaque cross-origin players undisturbed.
    // A deferred upgrade is already registered for the next navigation/reload.
    NSString *script = @"(function busy(w){try{var d=w.document,a=d.activeElement;if(w.__browserAdBlockInputDirty||(a&&(a.isContentEditable||/^(INPUT|TEXTAREA|SELECT)$/.test(a.tagName))))return 'true';for(var m of d.querySelectorAll('video,audio'))if(!m.paused&&!m.ended)return 'true';for(var i=0;i<w.frames.length;i++)if(busy(w.frames[i])==='true')return 'true';return 'false'}catch(e){return 'true'}})(window)";
    [self evaluateJavaScript:script completionHandler:^(NSString *busy, NSError *error) {
        BrowserWebView *owner = weakSelf;
        owner.adBlockReloadCheckPending = NO;
        if (!owner || error || policy != owner.adBlockPolicyGeneration || ![busy isEqual:@"false"] ||
            !owner.window || owner.pageFullscreenActive || owner.window.rootViewController.presentedViewController ||
            UIApplication.sharedApplication.applicationState != UIApplicationStateActive) return;
        [owner reloadRuntimeWebView];
    }];
}

- (void)prepareEarlyAdBlockForURL:(NSURL *)URL completion:(void (^)(BOOL))completion {
    NSUInteger policy = ++self.adBlockPolicyGeneration;
    NSUInteger rulesGeneration = BrowserAdBlockService.generation;
    NSUInteger document = self.documentGeneration;
    NSUInteger navigation = self.adBlockNavigationGeneration;
    self.adBlockPolicyURL = URL;
    if (!self.adBlockEnabled || !BrowserAdBlockSiteEnabled(URL)) {
        [self prepareAdBlockForURL:URL completion:completion];
        return;
    }
    self.adBlockRuntimePreparing = YES;
    self.adBlockStatus = @"loading";
    NSString *dynamicPolicy = [BrowserAdBlockPolicy effectivePolicyForHost:BrowserAdBlockHost(URL)
        policies:[NSUserDefaults.standardUserDefaults dictionaryForKey:@"AdBlockDynamicSitePolicies"]];
    __weak typeof(self) weakSelf = self;
    [BrowserAdBlockService prepareEarlyProtectionForPolicy:dynamicPolicy completion:
        ^(NSArray *native, NSDictionary *runtime, NSError *error) {
        BrowserWebView *owner = weakSelf;
        if (!owner || document != owner.documentGeneration || navigation != owner.adBlockNavigationGeneration) {
            if (completion) completion(NO); return;
        }
        if (rulesGeneration != BrowserAdBlockService.generation && [owner.adBlockPolicyURL isEqual:URL]) {
            [owner prepareEarlyAdBlockForURL:URL completion:completion];
            return;
        }
        if (policy != owner.adBlockPolicyGeneration) {
            if ([owner.adBlockPolicyURL isEqual:URL]) [owner prepareEarlyAdBlockForURL:URL completion:completion];
            else if (completion) completion(NO);
            return;
        }
        if (!owner.adBlockEnabled || !BrowserAdBlockSiteEnabled(URL)) {
            [owner prepareAdBlockForURL:URL completion:completion];
            return;
        }
        BOOL usable = !error && native != nil && runtime != nil &&
            [BrowserAdBlockService.networkSummary[@"available"] boolValue];
        if (usable) {
            // A matching installed full list remains useful during an update;
            // never downgrade it to the smaller early source merely to navigate.
            BOOL retainInstalled = owner.appliedAdBlockRuleLists.count > 0 &&
                [owner.installedAdBlockNativePolicy isEqualToString:dynamicPolicy] &&
                [owner.installedAdBlockNativeSourceConfiguration isEqualToString:BrowserAdBlockEnabledSourceConfiguration()];
            if (!retainInstalled) {
                usable = [BrowserAdBlockService applyNativeRules:native toController:owner.userContentController
                    replacing:owner.appliedAdBlockRuleLists];
                if (usable) {
                    owner.appliedAdBlockRuleLists = native;
                    owner.installedAdBlockNativePolicy = dynamicPolicy;
                    owner.installedAdBlockNativeSourceConfiguration = BrowserAdBlockEnabledSourceConfiguration();
                }
            }
            if (usable) [owner replaceUBlockScripts:runtime forURL:URL enabled:YES];
        }
        // Full preparation continues independently. Its completion must not
        // reload this document solely because native baseline rules changed.
        [owner prepareAdBlockForNavigationURL:URL];
        if (!usable) owner.adBlockStatus = @"update-failed";
        if (completion) completion(usable);
    }];
}

- (void)prepareAdBlockForNavigationURL:(NSURL *)URL {
    __block NSString *preparedIdentity = self.installedUBlockIdentity;
    __block BOOL returned = NO;
    __weak typeof(self) weakSelf = self;
    [self prepareAdBlockForURL:URL completion:^(BOOL ready) {
        BrowserWebView *owner = weakSelf;
        if (!ready || !owner || !returned) return;
        BOOL sameScripts = preparedIdentity == owner.installedUBlockIdentity ||
            [preparedIdentity isEqualToString:owner.installedUBlockIdentity];
        if (!sameScripts || [BrowserAdBlockService explicitRebuildReadyToApply]) [owner reloadWithPreparedAdBlock];
    }];
    // Cache hits may have installed the exact runtime synchronously before the
    // navigation was allowed. A later native-only completion needs no reload.
    preparedIdentity = self.installedUBlockIdentity;
    // Synchronous preparation finishes before WebKit starts this document.
    returned = YES;
}

- (void)setAdBlockEnabled:(BOOL)enabled {
    _adBlockEnabled = enabled;
    [self updateAdBlockPreparingBadge];
    if (enabled) BrowserCheckForAdBlockUpdateIfNeeded();
    [self refreshAdBlockWithExplicitReload:YES];
}

- (void)refreshAdBlockWithExplicitReload:(BOOL)explicitReload {
    NSURL *URL = self.loading ? self.lastRequest.URL : self.request.URL;
    if (![@[@"http", @"https"] containsObject:URL.scheme.lowercaseString]) return;
    NSString *previousIdentity = self.installedUBlockIdentity;
    __weak typeof(self) weakSelf = self;
    [self prepareAdBlockForURL:URL completion:^(BOOL ready) {
        if (ready) {
            if (explicitReload) [weakSelf reloadRuntimeWebView];
            else if (![previousIdentity isEqualToString:weakSelf.installedUBlockIdentity] ||
                     [BrowserAdBlockService explicitRebuildReadyToApply]) [weakSelf reloadWithPreparedAdBlock];
        }
    }];
}

- (void)reloadRuntimeWebView {
    [self applyWebsiteLanguage];
    [self applyUserAgentForURL:self.request.URL];
    self.adBlockRefreshAfterNavigation = NO;
    self.adBlockReloadDeferred = NO;
    self.loading = YES;
    self.documentGeneration += 1;
    SEL selector = NSSelectorFromString(@"reload");
    if ([self.runtimeWebView respondsToSelector:selector]) ((void (*)(id, SEL))objc_msgSend)(self.runtimeWebView, selector);
}

- (void)layoutSubviews {
    [super layoutSubviews];
    ((UIView *)self.runtimeWebView).frame = self.bounds;
    [self applyPageScalingIfNeeded];
    if (self.adBlockInitialIndicator) {
        self.adBlockInitialIndicator.center = CGPointMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds));
    }
    if (self.adBlockPreparingBadge) {
        CGSize size = [self.adBlockPreparingBadge sizeThatFits:CGSizeMake(300, 32)];
        CGFloat width = MIN(size.width + 24, MAX(0, self.bounds.size.width - 40));
        self.adBlockPreparingBadge.frame = CGRectMake(CGRectGetMaxX(self.bounds) - width - 20,
            CGRectGetMinY(self.bounds) + 20, width, 32);
        [self bringSubviewToFront:self.adBlockPreparingBadge];
    }
}

- (void)setUserInteractionEnabled:(BOOL)userInteractionEnabled {
    [super setUserInteractionEnabled:userInteractionEnabled];

    UIView *runtimeView = (UIView *)self.runtimeWebView;
    runtimeView.userInteractionEnabled = userInteractionEnabled;

    UIScrollView *scrollView = [self scrollView];
    scrollView.userInteractionEnabled = userInteractionEnabled;
}

- (UIScrollView *)scrollView {
    SEL selector = NSSelectorFromString(@"scrollView");
    if (self.runtimeWebView == nil || ![self.runtimeWebView respondsToSelector:selector]) {
        return nil;
    }
    return ((id (*)(id, SEL))objc_msgSend)(self.runtimeWebView, selector);
}

- (NSURL *)currentURL {
    SEL selector = NSSelectorFromString(@"URL");
    if (self.runtimeWebView == nil || ![self.runtimeWebView respondsToSelector:selector]) {
        return nil;
    }
    return ((id (*)(id, SEL))objc_msgSend)(self.runtimeWebView, selector);
}

- (NSURLRequest *)request {
    NSURL *currentURL = [self currentURL];
    if (currentURL != nil) {
        return [NSURLRequest requestWithURL:currentURL];
    }
    return self.lastRequest;
}

- (NSString *)title {
    SEL selector = NSSelectorFromString(@"title");
    if (self.runtimeWebView == nil || ![self.runtimeWebView respondsToSelector:selector]) {
        return self.lastTitle;
    }
    NSString *title = ((id (*)(id, SEL))objc_msgSend)(self.runtimeWebView, selector);
    return title ?: self.lastTitle;
}

- (void)dealloc {
    [BrowserAdBlockService applyNativeRules:@[] toController:self.userContentController replacing:self.appliedAdBlockRuleLists];
    [NSNotificationCenter.defaultCenter removeObserver:self name:BrowserAdBlockRulesDidUpdateNotification object:nil];
    [NSNotificationCenter.defaultCenter removeObserver:self name:BrowserDebugEnabledDidChangeNotification object:nil];
    [self.runtimeWebView removeObserver:self forKeyPath:@"URL" context:&kBrowserNavigationURLObservationContext];
    [self.runtimeWebView removeObserver:self forKeyPath:@"loading" context:&kBrowserNavigationURLObservationContext];
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object
                      change:(NSDictionary *)change context:(void *)context {
    if (context != &kBrowserNavigationURLObservationContext) {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
        return;
    }
    // Same-document history can leave and return to the same URL without a
    // provisional navigation. Invalidate before queued JS replies are delivered.
    if ([keyPath isEqualToString:@"URL"] && object == self.runtimeWebView) {
        // Generic DOM/UI replies still expire on every history change. Playback
        // is bound to the document/source, so a replaceState must not orphan VLC.
        _documentGeneration += 1;
    }
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        BrowserWebView *webView = weakSelf;
        SEL loadingSelector = NSSelectorFromString(@"isLoading");
        if (webView == nil || webView.loading ||
            ([webView.runtimeWebView respondsToSelector:loadingSelector] &&
             ((BOOL (*)(id, SEL))objc_msgSend)(webView.runtimeWebView, loadingSelector))) return;
        [webView applyDomainZoomForURL:[webView request].URL];
        if ([webView.delegate respondsToSelector:@selector(webViewDidChangeNavigationHistory:)]) {
            [webView.delegate webViewDidChangeNavigationHistory:webView];
        }
    });
}

- (NSDictionary *)navigationHistorySnapshot {
    SEL listSelector = NSSelectorFromString(@"backForwardList");
    if (![self.runtimeWebView respondsToSelector:listSelector]) return nil;
    id list = ((id (*)(id, SEL))objc_msgSend)(self.runtimeWebView, listSelector);
    SEL backSelector = NSSelectorFromString(@"backList");
    SEL currentSelector = NSSelectorFromString(@"currentItem");
    SEL forwardSelector = NSSelectorFromString(@"forwardList");
    if (![list respondsToSelector:backSelector] || ![list respondsToSelector:currentSelector] ||
        ![list respondsToSelector:forwardSelector]) return nil;
    id current = ((id (*)(id, SEL))objc_msgSend)(list, currentSelector);
    if (current == nil) return nil;
    NSMutableArray *items = [NSMutableArray arrayWithArray:((id (*)(id, SEL))objc_msgSend)(list, backSelector)];
    [items addObject:current];
    [items addObjectsFromArray:((id (*)(id, SEL))objc_msgSend)(list, forwardSelector)];
    NSMutableArray *URLs = [NSMutableArray array];
    NSInteger index = NSNotFound;
    for (id item in items) {
        SEL URLSelector = NSSelectorFromString(@"URL");
        if (![item respondsToSelector:URLSelector]) continue;
        NSURL *URL = ((id (*)(id, SEL))objc_msgSend)(item, URLSelector);
        if (URL.host.length == 0 || ![@[@"http", @"https"] containsObject:URL.scheme.lowercaseString]) continue;
        if (item == current) index = URLs.count;
        [URLs addObject:URL.absoluteString];
    }
    if (index == NSNotFound) return nil;
    return @{@"navigationURLs": URLs, @"navigationIndex": @(index)};
}

- (BOOL)canGoBack {
    SEL selector = NSSelectorFromString(@"canGoBack");
    return self.runtimeWebView != nil && [self.runtimeWebView respondsToSelector:selector] ? ((BOOL (*)(id, SEL))objc_msgSend)(self.runtimeWebView, selector) : NO;
}

- (BOOL)canGoForward {
    SEL selector = NSSelectorFromString(@"canGoForward");
    return self.runtimeWebView != nil && [self.runtimeWebView respondsToSelector:selector] ? ((BOOL (*)(id, SEL))objc_msgSend)(self.runtimeWebView, selector) : NO;
}

- (NSString *)URLStringForHistoryItemSelector:(SEL)itemSelector {
    SEL listSelector = NSSelectorFromString(@"backForwardList");
    if (self.runtimeWebView == nil || ![self.runtimeWebView respondsToSelector:listSelector]) return nil;
    id list = ((id (*)(id, SEL))objc_msgSend)(self.runtimeWebView, listSelector);
    if (![list respondsToSelector:itemSelector]) return nil;
    id item = ((id (*)(id, SEL))objc_msgSend)(list, itemSelector);
    SEL URLSelector = NSSelectorFromString(@"URL");
    if (![item respondsToSelector:URLSelector]) return nil;
    NSURL *URL = ((id (*)(id, SEL))objc_msgSend)(item, URLSelector);
    return URL.absoluteString;
}

- (NSString *)backURLString {
    return [self URLStringForHistoryItemSelector:NSSelectorFromString(@"backItem")];
}

- (NSString *)forwardURLString {
    return [self URLStringForHistoryItemSelector:NSSelectorFromString(@"forwardItem")];
}

- (void)loadRequest:(NSURLRequest *)request {
    if (!request || !self.runtimeWebView) return;
    NSString *scheme = request.URL.scheme.lowercaseString;
    if ([@[@"http", @"https"] containsObject:scheme]) {
        NSMutableURLRequest *configuredRequest = [request mutableCopy];
        BrowserPreferencesStore *preferences = [BrowserPreferencesStore new];
        [configuredRequest setValue:[preferences userAgentForURL:request.URL] forHTTPHeaderField:@"User-Agent"];
        NSString *language = preferences.effectiveWebsiteLanguage;
        [configuredRequest setValue:BrowserWebsiteAcceptLanguage(language) forHTTPHeaderField:@"Accept-Language"];
        request = configuredRequest;
    }
    self.adBlockReloadDeferred = NO;
    self.adBlockPolicyGeneration += 1;
    self.adBlockRefreshAfterNavigation = NO;
    self.documentGeneration += 1;
    self.lastRequest = request;
    self.loading = YES;
    [self applyDomainZoomForURL:request.URL];
    NSUInteger generation = self.documentGeneration;
    __weak typeof(self) weakSelf = self;
    void (^load)(void) = ^{
        BrowserWebView *owner = weakSelf;
        if (!owner || generation != owner.documentGeneration) return;
        [owner applyWebsiteLanguage];
        [owner applyUserAgentForURL:request.URL];
        SEL selector = NSSelectorFromString(@"loadRequest:");
        if ([owner.runtimeWebView respondsToSelector:selector]) ((id (*)(id, SEL, id))objc_msgSend)(owner.runtimeWebView, selector, request);
    };
    if (BrowserCookieRestoreGroup && dispatch_group_wait(BrowserCookieRestoreGroup, DISPATCH_TIME_NOW) != 0)
        dispatch_group_notify(BrowserCookieRestoreGroup, dispatch_get_main_queue(), load);
    else load();
}

- (void)loadHTMLString:(NSString *)HTMLString {
    self.pageFullscreenActive = NO;
    self.adBlockPolicyGeneration += 1;
    self.adBlockRefreshAfterNavigation = NO;
    self.documentGeneration += 1;
    if (self.runtimeWebView == nil || HTMLString.length == 0) {
        return;
    }
    SEL selector = NSSelectorFromString(@"loadHTMLString:baseURL:");
    if ([self.runtimeWebView respondsToSelector:selector]) {
        self.lastRequest = [NSURLRequest requestWithURL:[NSURL URLWithString:@"about:blank"]];
        [self replaceUBlockScripts:nil forURL:self.lastRequest.URL enabled:NO];
        ((id (*)(id, SEL, id, id))objc_msgSend)(self.runtimeWebView, selector, HTMLString, nil);
    }
}

- (void)reload {
    [self reloadRuntimeWebView];
}

- (void)stopLoading {
    self.adBlockRefreshAfterNavigation = NO;
    self.adBlockPolicyGeneration += 1;
    self.documentGeneration += 1;
    SEL selector = NSSelectorFromString(@"stopLoading");
    if (self.runtimeWebView != nil && [self.runtimeWebView respondsToSelector:selector]) {
        ((void (*)(id, SEL))objc_msgSend)(self.runtimeWebView, selector);
    }
    self.loading = NO;
    [self updateAdBlockPreparingBadge];
}

- (void)goBack {
    [self applyUserAgentForURL:[NSURL URLWithString:self.backURLString ?: @""]];
    self.adBlockPolicyGeneration += 1;
    self.documentGeneration += 1;
    SEL selector = NSSelectorFromString(@"goBack");
    if (self.runtimeWebView != nil && [self.runtimeWebView respondsToSelector:selector]) {
        ((id (*)(id, SEL))objc_msgSend)(self.runtimeWebView, selector);
    }
}

- (void)goForward {
    [self applyUserAgentForURL:[NSURL URLWithString:self.forwardURLString ?: @""]];
    self.adBlockPolicyGeneration += 1;
    self.documentGeneration += 1;
    SEL selector = NSSelectorFromString(@"goForward");
    if (self.runtimeWebView != nil && [self.runtimeWebView respondsToSelector:selector]) {
        ((id (*)(id, SEL))objc_msgSend)(self.runtimeWebView, selector);
    }
}

- (void)evaluateJavaScript:(NSString *)script completion:(void (^)(NSString *result))completion {
    [self evaluateJavaScript:script completionHandler:^(NSString *result, NSError *error) {
        if (completion) completion(error ? nil : result);
    }];
}

- (void)invalidatePendingJavaScript {
    // Tab changes invalidate UI replies without canceling page network requests.
    self.javaScriptGeneration += 1;
    [self resetFramePointer];
}

- (void)resetFramePointer {
    [self evaluateJavaScript:@"window.__browserTVResetFramePointer && window.__browserTVResetFramePointer()" completionHandler:nil];
}

- (void)evaluateJavaScript:(NSString *)script
        completionHandler:(void (^)(NSString *result, NSError *error))completion {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self evaluateJavaScript:script completionHandler:completion];
        });
        return;
    }
    id runtime = self.runtimeWebView;
    NSUInteger generation = self.documentGeneration;
    NSUInteger javaScriptGeneration = self.javaScriptGeneration;
    NSURL *URL = [self request].URL;
    __weak typeof(self) weakSelf = self;
    __block BOOL finished = NO;
    __block void (^callback)(NSString *, NSError *) = [completion copy];
    void (^finish)(id, NSError *) = ^(id result, NSError *error) {
        if (finished) { return; }
        finished = YES;
        BrowserWebView *webView = weakSelf;
        NSURL *currentURL = [webView request].URL;
        BOOL sameURL = URL == currentURL || [URL isEqual:currentURL];
        if (webView == nil || webView.runtimeWebView != runtime ||
            webView.documentGeneration != generation || webView.javaScriptGeneration != javaScriptGeneration || !sameURL) {
            error = [NSError errorWithDomain:NSURLErrorDomain code:NSURLErrorCancelled userInfo:nil];
        }
        void (^reply)(NSString *, NSError *) = callback;
        callback = nil;
        if (reply != nil) { reply(error == nil ? BrowserStringFromJavaScriptResult(result) : nil, error); }
    };
    SEL selector = NSSelectorFromString(@"evaluateJavaScript:completionHandler:");
    if (script.length == 0 || runtime == nil || ![runtime respondsToSelector:selector]) {
        finish(nil, [NSError errorWithDomain:@"BrowserJavaScript" code:1 userInfo:nil]);
        return;
    }
    ((void (*)(id, SEL, id, id))objc_msgSend)(runtime, selector, script, ^(id result, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{ finish(result, error); });
    });
    // Bound the reply without pumping a nested run loop or blocking the caller.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        finish(nil, [NSError errorWithDomain:NSURLErrorDomain code:NSURLErrorTimedOut userInfo:nil]);
    });
}

- (void)evaluateVideoJavaScript:(NSString *)script frame:(id)frame
    completionHandler:(void (^)(NSString *, NSError *))completion {
    id runtime = self.runtimeWebView;
    SEL selector = NSSelectorFromString(frame ? @"evaluateJavaScript:inFrame:inContentWorld:completionHandler:" : @"evaluateJavaScript:completionHandler:");
    Class worldClass = NSClassFromString(@"WKContentWorld");
    id world = [worldClass respondsToSelector:NSSelectorFromString(@"pageWorld")]
        ? ((id (*)(id, SEL))objc_msgSend)(worldClass, NSSelectorFromString(@"pageWorld")) : nil;
    if ((frame && !world) || ![runtime respondsToSelector:selector]) {
        completion(nil, [NSError errorWithDomain:@"BrowserVideoFrame" code:1 userInfo:nil]); return;
    }
    NSUInteger generation = self.playbackDocumentGeneration, javaScriptGeneration = self.javaScriptGeneration;
    __weak typeof(self) weakSelf = self;
    __block BOOL finished = NO;
    void (^finish)(id, NSError *) = ^(id result, NSError *error) {
        if (finished) return;
        finished = YES;
        BrowserWebView *view = weakSelf;
        if (!view || view.runtimeWebView != runtime || view.playbackDocumentGeneration != generation ||
            view.javaScriptGeneration != javaScriptGeneration)
            error = [NSError errorWithDomain:NSURLErrorDomain code:NSURLErrorCancelled userInfo:nil];
        completion(error ? nil : BrowserStringFromJavaScriptResult(result), error);
    };
    void (^reply)(id, NSError *) = ^(id result, NSError *error) { dispatch_async(dispatch_get_main_queue(), ^{ finish(result, error); }); };
    if (frame) ((void (*)(id, SEL, id, id, id, id))objc_msgSend)(runtime, selector, script, frame, world, reply);
    else ((void (*)(id, SEL, id, id))objc_msgSend)(runtime, selector, script, reply);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        finish(nil, [NSError errorWithDomain:NSURLErrorDomain code:NSURLErrorTimedOut userInfo:nil]);
    });
}

- (void)pauseAllMediaPlayback {
    if (self.runtimeWebView == nil) {
        return;
    }

    // Prefer WebKit's internal media pause APIs when available.
    SEL pauseWithCompletionHandlerSelector = NSSelectorFromString(@"pauseAllMediaPlaybackWithCompletionHandler:");
    if ([self.runtimeWebView respondsToSelector:pauseWithCompletionHandlerSelector]) {
        ((void (*)(id, SEL, id))objc_msgSend)(self.runtimeWebView, pauseWithCompletionHandlerSelector, nil);
    } else {
        SEL pauseSelector = NSSelectorFromString(@"pauseAllMediaPlayback:");
        if ([self.runtimeWebView respondsToSelector:pauseSelector]) {
            ((void (*)(id, SEL, id))objc_msgSend)(self.runtimeWebView, pauseSelector, nil);
        } else {
            SEL privatePauseSelector = NSSelectorFromString(@"_pauseAllMediaPlayback");
            if ([self.runtimeWebView respondsToSelector:privatePauseSelector]) {
                ((void (*)(id, SEL))objc_msgSend)(self.runtimeWebView, privatePauseSelector);
            }
        }
    }

    // JS fallback for page media elements and common iframe-based players.
    NSString *pauseScript =
        @"(function(){"
            "function safe(fn){ try { fn(); } catch (error) {} }"
            "var media = document.querySelectorAll('video,audio');"
            "for (var i = 0; i < media.length; i++) {"
                "var element = media[i];"
                "safe(function(){ element.pause(); });"
                "safe(function(){ element.autoplay = false; });"
                "safe(function(){ element.removeAttribute('autoplay'); });"
            "}"
            "var iframePlayers = document.querySelectorAll('iframe');"
            "for (var j = 0; j < iframePlayers.length; j++) {"
                "var frame = iframePlayers[j];"
                "var src = String(frame.src || '').toLowerCase();"
                "if (!src) { continue; }"
                "safe(function(){"
                    "if (src.indexOf('youtube.com') !== -1 || src.indexOf('youtube-nocookie.com') !== -1) {"
                        "frame.contentWindow.postMessage(JSON.stringify({event:'command',func:'pauseVideo',args:''}), '*');"
                    "}"
                "});"
                "safe(function(){"
                    "if (src.indexOf('vimeo.com') !== -1) {"
                        "frame.contentWindow.postMessage(JSON.stringify({method:'pause'}), '*');"
                    "}"
                "});"
            "}"
        "})();";
    [self evaluateJavaScript:pauseScript completionHandler:^(__unused NSString *result, __unused NSError *error) {}];
}

- (void)setUserAgent:(NSString *)userAgent {
    _userAgent = [userAgent copy];
    SEL selector = NSSelectorFromString(@"setCustomUserAgent:");
    if (self.runtimeWebView != nil && [self.runtimeWebView respondsToSelector:selector]) {
        ((void (*)(id, SEL, id))objc_msgSend)(self.runtimeWebView, selector, _userAgent);
    }
}

- (void)applyUserAgentForURL:(NSURL *)URL {
    NSString *userAgent = [[BrowserPreferencesStore new] userAgentForURL:URL];
    if (![self.userAgent isEqualToString:userAgent]) [self setUserAgent:userAgent];
}

+ (void)applyNativeWebsiteLanguage {
    static NSString *appliedLanguage;
    NSString *language = [[BrowserPreferencesStore new] effectiveWebsiteLanguage];
    if ([appliedLanguage isEqualToString:language]) return;
    BrowserEnsureWebKitRuntimeLoaded();
    BrowserSetWebKitPreferredLanguage(language);
    appliedLanguage = [language copy];
}

- (BOOL)restartWebsiteLanguageProcesses {
    id configuration = BrowserObjectResultForGetter(self.runtimeWebView, @"configuration");
    return BrowserRestartWebKitLanguageProcesses(BrowserObjectResultForGetter(configuration, @"processPool"),
                                                BrowserObjectResultForGetter(configuration, @"websiteDataStore"));
}

- (void)applyWebsiteLanguage {
    NSString *language = [[BrowserPreferencesStore new] effectiveWebsiteLanguage];
    if ([self.websiteLanguage isEqualToString:language]) return;
    self.websiteLanguage = language;
    [BrowserWebView applyNativeWebsiteLanguage];
    NSString *source = BrowserWebsiteLanguageScript(language);
    id script = source ? BrowserCreateUserScript(source, 0, NO, nil) : nil;
    BrowserReplaceScriptComponent(self.userContentController, @"website-language", script ? @[script] : @[]);
}

- (void)applyDomainZoomForURL:(NSURL *)URL {
    self.pageZoomFactor = [[BrowserPreferencesStore new] pageZoomPercentForURL:URL] / 100.0;
}

- (void)resetSitePlaybackPreferences {
    self.pageZoomFactor = 1.0;
    [self evaluateJavaScript:@"window.__browserTVResetMediaVolume && window.__browserTVResetMediaVolume()"
          completionHandler:^(__unused NSString *result, __unused NSError *error) {}];
}

- (void)setPageZoomFactor:(CGFloat)pageZoomFactor {
    CGFloat nextFactor = MIN(2.0, MAX(0.5, pageZoomFactor));
    if (fabs(_pageZoomFactor - nextFactor) < 0.001) {
        return;
    }
    _pageZoomFactor = nextFactor;
    [self applyPageScalingIfNeeded];
}

- (void)setTextZoomFactor:(CGFloat)textZoomFactor {
    CGFloat nextFactor = MIN(2.0, MAX(0.5, textZoomFactor));
    if (fabs(_textZoomFactor - nextFactor) < 0.001) {
        return;
    }
    _textZoomFactor = nextFactor;
    [self applyTextZoomIfNeeded];
}

- (void)applyTextZoomIfNeeded {
    if (self.runtimeWebView == nil || fabs(self.lastAppliedTextZoom - self.textZoomFactor) < 0.001) {
        return;
    }
    SEL setter = NSSelectorFromString(@"_setTextZoomFactor:");
    SEL supportQuery = NSSelectorFromString(@"_supportsTextZoom");
    BOOL hasSetter = [self.runtimeWebView respondsToSelector:setter];
    BOOL supportsTextZoom = ![self.runtimeWebView respondsToSelector:supportQuery] ||
        ((BOOL (*)(id, SEL))objc_msgSend)(self.runtimeWebView, supportQuery);
    if (!hasSetter || !supportsTextZoom) {
        return;
    }
    self.lastAppliedTextZoom = self.textZoomFactor;
    ((void (*)(id, SEL, double))objc_msgSend)(self.runtimeWebView, setter, self.textZoomFactor);
}

- (void)applyPageScalingIfNeeded {
    if (self.runtimeWebView == nil) {
        return;
    }

    UIScrollView *scrollView = [self scrollView];
    if (scrollView == nil || CGRectIsEmpty(scrollView.bounds)) {
        return;
    }

    CGFloat zoomValue = self.pageZoomFactor;

    if (fabs(self.lastAppliedPageZoom - zoomValue) < 0.001) {
        return;
    }
    SEL pageZoomSelector = NSSelectorFromString(@"setPageZoom:");
    BOOL supportsPageZoom = [self.runtimeWebView respondsToSelector:pageZoomSelector];
    BOOL appliedViewScale = NO;
    @try {
        // Firefox iOS uses WebKit's viewScale. On tvOS, pageZoom changes the
        // viewport but compensates font sizes, so it does not enlarge text.
        if (supportsPageZoom) {
            ((void (*)(id, SEL, double))objc_msgSend)(self.runtimeWebView, pageZoomSelector, 1.0);
        }
        [self.runtimeWebView setValue:@(zoomValue) forKey:@"viewScale"];
        appliedViewScale = YES;
    } @catch (__unused NSException *exception) {
        // Older WebKit runtimes may not expose the KVC key.
    }

    if (appliedViewScale) {
        self.textZoomFactor = 1.0;
        self.lastAppliedPageZoom = zoomValue;
    } else if (supportsPageZoom) {
        ((void (*)(id, SEL, double))objc_msgSend)(self.runtimeWebView, pageZoomSelector, zoomValue);
        self.textZoomFactor = zoomValue;
        self.lastAppliedPageZoom = zoomValue;
    }
}

- (void)captureSnapshotWithCompletion:(void (^)(UIImage *snapshot))completion {
    SEL selector = NSSelectorFromString(@"takeSnapshotWithConfiguration:completionHandler:");
    if (self.runtimeWebView == nil || ![self.runtimeWebView respondsToSelector:selector]) {
        if (completion != nil) {
            completion(nil);
        }
        return;
    }
    ((void (*)(id, SEL, id, id))objc_msgSend)(self.runtimeWebView, selector, nil, ^(UIImage *snapshot, NSError *error) {
        if (completion != nil) {
            completion(error == nil ? snapshot : nil);
        }
    });
}

- (void)captureSnapshotInRect:(CGRect)rect
                       width:(CGFloat)width
                  completion:(void (^)(UIImage *snapshot))completion {
    SEL snapshotSelector = NSSelectorFromString(@"takeSnapshotWithConfiguration:completionHandler:");
    Class configurationClass = NSClassFromString(@"WKSnapshotConfiguration");
    if (self.runtimeWebView == nil || configurationClass == Nil ||
        ![self.runtimeWebView respondsToSelector:snapshotSelector]) {
        if (completion != nil) { completion(nil); }
        return;
    }
    id configuration = ((id (*)(id, SEL))objc_msgSend)((id)configurationClass, @selector(new));
    SEL rectSelector = NSSelectorFromString(@"setRect:");
    SEL widthSelector = NSSelectorFromString(@"setSnapshotWidth:");
    if (![configuration respondsToSelector:rectSelector] || ![configuration respondsToSelector:widthSelector]) {
        if (completion != nil) { completion(nil); }
        return;
    }
    ((void (*)(id, SEL, CGRect))objc_msgSend)(configuration, rectSelector, rect);
    ((void (*)(id, SEL, id))objc_msgSend)(configuration, widthSelector, @(width));
    ((id (*)(id, SEL, id, id))objc_msgSend)(self.runtimeWebView, snapshotSelector, configuration,
        ^(UIImage *snapshot, NSError *error) {
            if (completion != nil) {
                completion(error == nil ? snapshot : nil);
            }
        });
}

- (void)webView:(id)webView didStartProvisionalNavigation:(id)navigation {
    self.pageFullscreenActive = NO;
    self.adBlockReloadDeferred = NO;
    self.documentGeneration += 1;
    self.loading = YES;
    if ([self.delegate respondsToSelector:@selector(webViewDidStartLoad:)]) {
        [self.delegate webViewDidStartLoad:self];
    }
}

- (void)webView:(id)webView didCommitNavigation:(id)navigation {
    if (self.waitingForInitialWebsitePaint) {
        NSString *scheme = self.currentURL.scheme.lowercaseString;
        self.initialWebsiteCommitted = [scheme isEqualToString:@"https"] || [scheme isEqualToString:@"http"];
    }
    self.documentGeneration += 1;
    self.adBlockActiveDocumentToken = self.adBlockDocumentToken;
    [self updateAdBlockPreparingBadge];
    [self applyDomainZoomForURL:[self request].URL];
    if (self.adBlockRefreshAfterNavigation) [self reloadWithPreparedAdBlock];
}

- (void)webView:(id)webView didFinishNavigation:(id)navigation {
    // On builds without the rendering milestone, restore the default canvas
    // at load completion so background-less pages keep their normal contrast.
    if (self.initialWebsiteCommitted) [self setInitialPageBackdropVisible:NO];
    self.loading = NO;
    if (self.adBlockRefreshAfterNavigation && [BrowserAdBlockService explicitRebuildReadyToApply])
        [self reloadWithPreparedAdBlock];
    if (self.adBlockEnabled && [self.adBlockStatus isEqualToString:@"on"]) {
        BrowserCheckForAdBlockUpdateIfNeeded();
    }
    self.lastTitle = [self title];
    self.lastRequest = [self request];
    [self applyDomainZoomForURL:self.lastRequest.URL];
    self.lastAppliedPageZoom = 0.0;
    self.lastAppliedTextZoom = 0.0;
    [self applyPageScalingIfNeeded];
    [self applyTextZoomIfNeeded];
    if ([self.delegate respondsToSelector:@selector(webViewDidFinishLoad:)]) {
        [self.delegate webViewDidFinishLoad:self];
    }
    if (self.adBlockRefreshAfterNavigation) [self reloadWithPreparedAdBlock];
}

- (void)webView:(id)webView didFailNavigation:(id)navigation withError:(NSError *)error {
    if (self.initialWebsiteCommitted) [self setInitialPageBackdropVisible:NO];
    self.loading = NO;
    [self updateAdBlockPreparingBadge];
    self.adBlockRefreshAfterNavigation = NO;
    if ([self.delegate respondsToSelector:@selector(webView:didFailLoadWithError:)]) {
        [self.delegate webView:self didFailLoadWithError:error];
    }
}

- (void)webView:(id)webView didFailProvisionalNavigation:(id)navigation withError:(NSError *)error {
    self.loading = NO;
    [self updateAdBlockPreparingBadge];
    self.adBlockRefreshAfterNavigation = NO;
    if ([self.delegate respondsToSelector:@selector(webView:didFailLoadWithError:)]) {
        [self.delegate webView:self didFailLoadWithError:error];
    }
}

- (void)webViewWebContentProcessDidTerminate:(id)webView {
    self.loading = NO;
    [self setInitialPageBackdropVisible:YES];
    self.documentGeneration += 1;
    if ([self.delegate respondsToSelector:@selector(webViewWebContentProcessDidTerminate:)]) {
        [self.delegate webViewWebContentProcessDidTerminate:self];
    }
}

- (NSURLRequest *)requestFromNavigationAction:(id)navigationAction {
    if (navigationAction == nil) {
        return nil;
    }
    SEL requestSelector = NSSelectorFromString(@"request");
    if (![navigationAction respondsToSelector:requestSelector]) {
        return nil;
    }
    return ((id (*)(id, SEL))objc_msgSend)(navigationAction, requestSelector);
}

- (NSInteger)navigationTypeFromNavigationAction:(id)navigationAction {
    if (navigationAction == nil) {
        return 0;
    }
    SEL navigationTypeSelector = NSSelectorFromString(@"navigationType");
    if (![navigationAction respondsToSelector:navigationTypeSelector]) {
        return 0;
    }
    return ((NSInteger (*)(id, SEL))objc_msgSend)(navigationAction, navigationTypeSelector);
}

- (void)webView:(id)webView decidePolicyForNavigationAction:(id)navigationAction decisionHandler:(void (^)(NSInteger))decisionHandler {
    NSURLRequest *request = [self requestFromNavigationAction:navigationAction];
    id targetFrame = BrowserObjectResultForGetter(navigationAction, @"targetFrame");
    SEL mainSelector = NSSelectorFromString(@"isMainFrame");
    BOOL knownFrame = !targetFrame || [targetFrame respondsToSelector:mainSelector];
    BOOL mainFrame = !targetFrame || (knownFrame && ((BOOL (*)(id, SEL))objc_msgSend)(targetFrame, mainSelector));
    NSUInteger navigation = mainFrame ? ++self.adBlockNavigationGeneration : self.adBlockNavigationGeneration;
    __block BOOL decisionFinished = NO;
    void (^decide)(NSInteger) = ^(NSInteger policy) {
        if (decisionFinished) return;
        decisionFinished = YES;
        if (decisionHandler) decisionHandler(policy);
    };
    if (!self.adBlockEnabled || ![@[@"http", @"https"] containsObject:request.URL.scheme.lowercaseString]) {
        [self webView:webView finishNavigationAction:navigationAction adBlockPrepared:NO decisionHandler:decide];
        return;
    }
    if (!knownFrame) {
        [self webView:webView finishNavigationAction:navigationAction adBlockPrepared:NO decisionHandler:decide]; return;
    }
    if (!BrowserAdBlockSiteEnabled(mainFrame ? request.URL : self.request.URL)) {
        [self webView:webView finishNavigationAction:navigationAction adBlockPrepared:NO decisionHandler:decide]; return;
    }
    if (!mainFrame) {
        [self matchAdBlockNavigationAction:navigationAction webView:webView mainFrame:NO
            adBlockPrepared:NO decisionHandler:decide];
        return;
    }
    NSUInteger document = self.documentGeneration;
    __weak typeof(self) weakSelf = self;
    // Complete local preparation before the first network decision and before
    // allowing the document's own JavaScript to run. No late MAIN injection.
    [self prepareEarlyAdBlockForURL:request.URL completion:^(BOOL ready) {
        BrowserWebView *owner = weakSelf;
        if (!owner || owner.documentGeneration != document || owner.adBlockNavigationGeneration != navigation) {
            decide(0); return;
        }
        if (![owner.adBlockPolicyURL isEqual:request.URL]) { decide(0); return; }
        if (!owner.adBlockEnabled || !BrowserAdBlockSiteEnabled(request.URL)) {
            [owner webView:webView finishNavigationAction:navigationAction adBlockPrepared:NO decisionHandler:decide];
            return;
        }

        [owner matchAdBlockNavigationAction:navigationAction webView:webView mainFrame:YES
            adBlockPrepared:YES decisionHandler:decide];
    }];
}

- (void)matchAdBlockNavigationAction:(id)navigationAction webView:(id)webView mainFrame:(BOOL)mainFrame
                 adBlockPrepared:(BOOL)prepared decisionHandler:(void (^)(NSInteger))decisionHandler {
    NSURLRequest *request = [self requestFromNavigationAction:navigationAction];
    id sourceFrame = BrowserObjectResultForGetter(navigationAction, @"sourceFrame");
    NSURLRequest *origin = BrowserObjectResultForGetter(sourceFrame, @"request");
    NSString *topURL = mainFrame ? request.URL.absoluteString : self.request.URL.absoluteString;
    NSDictionary *details = @{@"url":request.URL.absoluteString ?: @"", @"originURL":origin.URL.absoluteString ?: topURL ?: @"",
        @"topURL":topURL ?: @"", @"type":mainFrame ? @"main_frame" : @"sub_frame", @"method":request.HTTPMethod ?: @"GET"};
    NSUInteger generation = self.documentGeneration;
    NSUInteger policyGeneration = self.adBlockPolicyGeneration;
    __block BOOL finished = NO;
    __weak typeof(self) weakSelf = self;
    void (^finish)(NSDictionary *) = ^(NSDictionary *result) {
        if (finished) return;
        finished = YES;
        BrowserWebView *owner = weakSelf;
        if (!owner || owner.documentGeneration != generation || owner.adBlockPolicyGeneration != policyGeneration) { decisionHandler(0); return; }
        BOOL blocked = [result[@"action"] integerValue] == 1 && owner.adBlockEnabled && BrowserAdBlockSiteEnabled(mainFrame ? request.URL : owner.request.URL);

        if (blocked) {
            decisionHandler(0);
            if (mainFrame) {
                owner.loading = NO;
                if ([owner.delegate respondsToSelector:@selector(webView:didBlockNavigationToURL:rule:)]) {
                    NSString *rule = [result[@"rule"] isKindOfClass:NSString.class] ? result[@"rule"] : nil;
                    [owner.delegate webView:owner didBlockNavigationToURL:request.URL rule:rule];
                }
            }
            return;
        }
        [owner webView:webView finishNavigationAction:navigationAction adBlockPrepared:prepared decisionHandler:decisionHandler];
    };
    [BrowserAdBlockService matchRequest:details completion:finish];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 4), dispatch_get_main_queue(), ^{ finish(@{}); });
}

- (void)webView:(id)webView finishNavigationAction:(id)navigationAction
    adBlockPrepared:(BOOL)prepared decisionHandler:(void (^)(NSInteger policy))decisionHandler {
    NSURLRequest *request = [self requestFromNavigationAction:navigationAction];
    NSInteger navigationType = [self navigationTypeFromNavigationAction:navigationAction];
    BOOL isMainFrameRequest = YES;

    SEL targetFrameSelector = NSSelectorFromString(@"targetFrame");
    if ([navigationAction respondsToSelector:targetFrameSelector]) {
        id targetFrame = ((id (*)(id, SEL))objc_msgSend)(navigationAction, targetFrameSelector);
        SEL mainFrameSelector = NSSelectorFromString(@"isMainFrame");
        if (targetFrame != nil && [targetFrame respondsToSelector:mainFrameSelector]) {
            isMainFrameRequest = ((BOOL (*)(id, SEL))objc_msgSend)(targetFrame, mainFrameSelector);
        }
    }

    BOOL shouldAllow = YES;
    if ([self.delegate respondsToSelector:@selector(webView:shouldStartLoadWithRequest:navigationType:)]) {
        shouldAllow = [self.delegate webView:self shouldStartLoadWithRequest:request navigationType:navigationType];
    }

    if (shouldAllow && isMainFrameRequest && request != nil) {
        [self applyWebsiteLanguage];
        [self applyUserAgentForURL:request.URL];
        self.lastRequest = request;
    }

    if (shouldAllow && isMainFrameRequest && request) {
        self.adBlockRefreshAfterNavigation = NO;
        self.loading = YES;
        if (!prepared) [self prepareAdBlockForNavigationURL:request.URL];
    }
    if (decisionHandler) decisionHandler(shouldAllow ? 1 : 0);
}

- (void)webView:(id)webView decidePolicyForNavigationResponse:(id)navigationResponse decisionHandler:(void (^)(NSInteger policy))decisionHandler {
    (void)webView;
    BOOL isMainFrame = NO;
    SEL mainFrameSelector = NSSelectorFromString(@"isForMainFrame");
    if ([navigationResponse respondsToSelector:mainFrameSelector]) {
        isMainFrame = ((BOOL (*)(id, SEL))objc_msgSend)(navigationResponse, mainFrameSelector);
    }
    NSURLResponse *response = nil;
    SEL responseSelector = NSSelectorFromString(@"response");
    if ([navigationResponse respondsToSelector:responseSelector]) {
        response = ((id (*)(id, SEL))objc_msgSend)(navigationResponse, responseSelector);
    }
    BOOL imported = NO;
    if (isMainFrame && response != nil &&
        [self.delegate respondsToSelector:@selector(webView:shouldImportTorrentResponse:request:)]) {
        imported = [self.delegate webView:self shouldImportTorrentResponse:response request:self.lastRequest];
    }
    if (!imported && isMainFrame && response.URL && ![response.URL isEqual:self.adBlockPolicyURL]) {
        // A redirect can change site policy. Register the destination's scripts
        // before its document begins, using the same early barrier as actions.
        self.lastRequest = [NSURLRequest requestWithURL:response.URL];
        NSUInteger document = self.documentGeneration, navigation = self.adBlockNavigationGeneration;
        __weak typeof(self) weakSelf = self;
        [self prepareEarlyAdBlockForURL:response.URL completion:^(BOOL ready) {
            BrowserWebView *owner = weakSelf;
            BOOL current = owner && owner.documentGeneration == document && owner.adBlockNavigationGeneration == navigation;
            if (decisionHandler) decisionHandler(current ? 1 : 0);
        }];
        return;
    }
    decisionHandler(imported ? 0 : 1);
}

- (id)webView:(id)webView
createWebViewWithConfiguration:(id)configuration
forNavigationAction:(id)navigationAction
windowFeatures:(id)windowFeatures {
    (void)webView;
    (void)configuration;
    (void)windowFeatures;

    NSURLRequest *request = [self requestFromNavigationAction:navigationAction];
    NSInteger navigationType = [self navigationTypeFromNavigationAction:navigationAction];

    // Script-created external windows are a common popunder path. Keep same-host
    // windows and ordinary links available for sites that use them legitimately.
    NSString *currentHost = self.currentURL.host;
    NSString *destinationHost = request.URL.host;
    if (self.adBlockEffectiveEnabled && navigationType == -1 && currentHost.length > 0 &&
        destinationHost.length > 0 &&
        [currentHost caseInsensitiveCompare:destinationHost] != NSOrderedSame) {
        return nil;
    }

    BOOL delegateHandlesNewTabRequests = [self.delegate respondsToSelector:@selector(webView:shouldCreateNewTabWithRequest:navigationType:)];
    BOOL handledInTab = NO;
    if (delegateHandlesNewTabRequests) {
        handledInTab = [self.delegate webView:self shouldCreateNewTabWithRequest:request navigationType:navigationType];
    }

    if (!delegateHandlesNewTabRequests && !handledInTab && request != nil) {
        BOOL shouldAllow = YES;
        if ([self.delegate respondsToSelector:@selector(webView:shouldStartLoadWithRequest:navigationType:)]) {
            shouldAllow = [self.delegate webView:self shouldStartLoadWithRequest:request navigationType:navigationType];
        }
        if (shouldAllow) {
            [self loadRequest:request];
        }
    }

    return nil;
}

+ (id)defaultWebsiteDataStore {
    return BrowserPersistentWebsiteDataStore();
}

+ (id)defaultCookieStore {
    id dataStore = [self defaultWebsiteDataStore];
    SEL selector = NSSelectorFromString(@"httpCookieStore");
    if (dataStore == nil || ![dataStore respondsToSelector:selector]) {
        return nil;
    }
    return ((id (*)(id, SEL))objc_msgSend)(dataStore, selector);
}

// Async access includes HttpOnly cookies without exposing them to page JavaScript.
+ (void)fetchCookiesWithResult:(void (^)(NSArray<NSHTTPCookie *> * _Nullable, NSError * _Nullable))completion {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self fetchCookiesWithResult:completion]; });
        return;
    }
    id store = [self defaultCookieStore];
    SEL selector = NSSelectorFromString(@"getAllCookies:");
    __block BOOL finished = NO;
    void (^deliver)(NSArray *, NSError *) = ^(NSArray *cookies, NSError *error) {
        if (finished) return;
        finished = YES;
        if (completion) completion(cookies, error);
    };
    if (store && [store respondsToSelector:selector]) {
        ((void (*)(id, SEL, id))objc_msgSend)(store, selector, ^(NSArray *cookies) {
            dispatch_async(dispatch_get_main_queue(), ^{ deliver(cookies ?: @[], nil); });
        });
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            deliver(nil, [NSError errorWithDomain:NSURLErrorDomain code:NSURLErrorTimedOut userInfo:nil]);
        });
    } else deliver(NSHTTPCookieStorage.sharedHTTPCookieStorage.cookies ?: @[], nil);
}

+ (void)cookieDataRepresentationWithCompletion:(void (^)(NSData *))completion {
    [self fetchCookiesWithResult:^(NSArray *cookies, NSError *fetchError) {
        if (fetchError) { completion(nil); return; }
        NSError *error = nil;
        NSData *data = [NSKeyedArchiver archivedDataWithRootObject:cookies requiringSecureCoding:NO error:&error];
        completion(error ? nil : data);
    }];
}

+ (void)restoreCookiesFromData:(NSData *)cookieData completion:(void (^)(void))completion {
    NSError *error = nil;
    NSSet *classes = [NSSet setWithObjects:NSArray.class, NSHTTPCookie.class, nil];
    NSArray *cookies = nil;
    if (cookieData.length) {
        @try {
            // This app-owned archive uses NSCoding: NSHTTPCookie does not adopt
            // NSSecureCoding, so the secure convenience decoder rejects it.
            NSKeyedUnarchiver *decoder = [[NSKeyedUnarchiver alloc] initForReadingFromData:cookieData error:&error];
            decoder.requiresSecureCoding = NO;
            cookies = [decoder decodeObjectOfClasses:classes forKey:NSKeyedArchiveRootObjectKey];
            [decoder finishDecoding];
            error = error ?: decoder.error;
        } @catch (__unused NSException *exception) {
            cookies = nil;
        }
    }
    BOOL valid = !error && [cookies isKindOfClass:NSArray.class];
    for (id cookie in valid ? cookies : @[]) {
        if (![cookie isKindOfClass:NSHTTPCookie.class]) { valid = NO; break; }
    }
    if (!valid) { if (completion) completion(); return; }
    if (!BrowserCookieRestoreGroup) BrowserCookieRestoreGroup = dispatch_group_create();
    dispatch_group_t batch = dispatch_group_create();
    dispatch_group_enter(BrowserCookieRestoreGroup);
    id store = [self defaultCookieStore];
    SEL selector = NSSelectorFromString(@"setCookie:completionHandler:");
    for (NSHTTPCookie *cookie in cookies) {
        if (store && [store respondsToSelector:selector]) {
            dispatch_group_enter(batch);
            ((void (*)(id, SEL, id, id))objc_msgSend)(store, selector, cookie, ^{ dispatch_group_leave(batch); });
        } else [NSHTTPCookieStorage.sharedHTTPCookieStorage setCookie:cookie];
    }
    __block BOOL delivered = NO;
    void (^finish)(void) = ^{
        if (delivered) return;
        delivered = YES;
        dispatch_group_leave(BrowserCookieRestoreGroup);
        if (completion) completion();
    };
    dispatch_group_notify(batch, dispatch_get_main_queue(), finish);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{

        finish();
    });
}

+ (NSSet<NSString *> *)allWebsiteDataTypes {
    Class dataStoreClass = NSClassFromString(kBrowserWebsiteDataStoreClassName);
    SEL selector = NSSelectorFromString(@"allWebsiteDataTypes");
    if (dataStoreClass == Nil || ![dataStoreClass respondsToSelector:selector]) {
        return [NSSet set];
    }
    return ((id (*)(id, SEL))objc_msgSend)((id)dataStoreClass, selector);
}

+ (void)removeWebsiteDataTypes:(NSSet<NSString *> *)websiteDataTypes completion:(void (^)(void))completion {
    id dataStore = [self defaultWebsiteDataStore];
    SEL selector = NSSelectorFromString(@"removeDataOfTypes:modifiedSince:completionHandler:");
    if (dataStore == nil || ![dataStore respondsToSelector:selector]) {
        if (completion != nil) {
            completion();
        }
        return;
    }

    NSDate *beginningOfTime = [NSDate dateWithTimeIntervalSince1970:0];
    ((void (*)(id, SEL, id, id, id))objc_msgSend)(dataStore, selector, websiteDataTypes, beginningOfTime, ^{
        if (completion != nil) {
            dispatch_async(dispatch_get_main_queue(), ^{
                completion();
            });
        }
    });
}

+ (void)clearCachedDataWithCompletion:(void (^)(void))completion {
    [self clearCachedDataForURL:nil completion:completion];
}

+ (NSString *)siteHostForURL:(NSURL *)URL {
    if (![@[@"http", @"https"] containsObject:URL.scheme.lowercaseString]) return nil;
    NSString *host = URL.host.lowercaseString;
    while ([host hasSuffix:@"."]) host = [host substringToIndex:host.length - 1];
    return host.length ? host : nil;
}

+ (BOOL)siteHost:(NSString *)host matchesDomain:(NSString *)domain {
    domain = domain.lowercaseString;
    while ([domain hasPrefix:@"."]) domain = [domain substringFromIndex:1];
    while ([domain hasSuffix:@"."]) domain = [domain substringToIndex:domain.length - 1];
    if (!host.length || !domain.length) return NO;
    return [host isEqualToString:domain] ||
        [host hasSuffix:[@"." stringByAppendingString:domain]] ||
        [domain hasSuffix:[@"." stringByAppendingString:host]];
}

+ (void)clearCachedDataForURL:(NSURL *)URL completion:(void (^)(void))completion {
    NSString *host = URL ? [self siteHostForURL:URL] : nil;
    if (URL && !host) { if (completion) completion(); return; }
    if (!URL) [[NSURLCache sharedURLCache] removeAllCachedResponses];
    else [[NSURLCache sharedURLCache] removeCachedResponseForRequest:[NSURLRequest requestWithURL:URL]];

    NSMutableSet<NSString *> *websiteDataTypes = [NSMutableSet set];
    for (NSString *dataType in [self allWebsiteDataTypes]) {
        if ([dataType.lowercaseString containsString:@"cache"]) {
            [websiteDataTypes addObject:dataType];
        }
    }

    if (!URL) { [self removeWebsiteDataTypes:websiteDataTypes completion:completion]; return; }
    id dataStore = [self defaultWebsiteDataStore];
    SEL fetch = NSSelectorFromString(@"fetchDataRecordsOfTypes:completionHandler:");
    SEL remove = NSSelectorFromString(@"removeDataOfTypes:forDataRecords:completionHandler:");
    // Never fall back to clearing every site when scoped deletion is unavailable.
    if (![dataStore respondsToSelector:fetch] || ![dataStore respondsToSelector:remove]) {
        if (completion) completion();
        return;
    }
    ((void (*)(id, SEL, id, id))objc_msgSend)(dataStore, fetch, websiteDataTypes, ^(NSArray *records) {
        NSMutableArray *matching = [NSMutableArray array];
        for (id record in records) {
            if ([self siteHost:host matchesDomain:[record valueForKey:@"displayName"]]) [matching addObject:record];
        }
        if (!matching.count) {
            if (completion) dispatch_async(dispatch_get_main_queue(), completion);
            return;
        }
        ((void (*)(id, SEL, id, id, id))objc_msgSend)(dataStore, remove, websiteDataTypes, matching, ^{
            if (completion) dispatch_async(dispatch_get_main_queue(), completion);
        });
    });
}

+ (void)clearCookiesWithCompletion:(void (^)(void))completion {
    [self clearCookiesForURL:nil completion:completion];
}

+ (void)clearCookiesForURL:(NSURL *)URL completion:(void (^)(void))completion {
    NSString *host = URL ? [self siteHostForURL:URL] : nil;
    if (URL && !host) { if (completion) completion(); return; }
    id cookieStore = [self defaultCookieStore];
    SEL getAllCookiesSelector = NSSelectorFromString(@"getAllCookies:");
    SEL deleteCookieSelector = NSSelectorFromString(@"deleteCookie:completionHandler:");
    if (cookieStore == nil || ![cookieStore respondsToSelector:getAllCookiesSelector] || ![cookieStore respondsToSelector:deleteCookieSelector]) {
        NSHTTPCookieStorage *storage = NSHTTPCookieStorage.sharedHTTPCookieStorage;
        for (NSHTTPCookie *cookie in storage.cookies) {
            if (!URL || [self siteHost:host matchesDomain:cookie.domain]) [storage deleteCookie:cookie];
        }
        if (completion != nil) {
            completion();
        }
        return;
    }

    ((void (*)(id, SEL, id))objc_msgSend)(cookieStore, getAllCookiesSelector, ^(NSArray<NSHTTPCookie *> *cookies) {
        if (URL) {
            cookies = [cookies filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(NSHTTPCookie *cookie, NSDictionary *bindings) {
                return [self siteHost:host matchesDomain:cookie.domain];
            }]];
        }
        if (cookies.count == 0) {
            if (completion != nil) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    completion();
                });
            }
            return;
        }

        __block NSInteger remainingCount = cookies.count;
        for (NSHTTPCookie *cookie in cookies) {
            ((void (*)(id, SEL, id, id))objc_msgSend)(cookieStore, deleteCookieSelector, cookie, ^{
                remainingCount -= 1;
                if (remainingCount == 0 && completion != nil) {
                    dispatch_async(dispatch_get_main_queue(), ^{
                        completion();
                    });
                }
            });
        }
    });
}

+ (void)resetWebsiteDataWithCompletion:(void (^)(void))completion {
    [[NSURLCache sharedURLCache] removeAllCachedResponses];
    [self removeWebsiteDataTypes:[self allWebsiteDataTypes] completion:completion];
}

@end
