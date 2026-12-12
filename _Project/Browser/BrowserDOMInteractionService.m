#import "BrowserDOMInteractionService.h"

#import "BrowserWebView.h"

static NSString * const kInteractiveElementSelector = @"a, button, input, textarea, select, option, label, summary, [role='button'], [onclick], [tabindex]";
static NSString * const kEditableElementSelector = @"input, textarea, select, [contenteditable='true'], [contenteditable=''], [contenteditable]";

@implementation BrowserDOMInteractionService

- (CGPoint)DOMPointForCursorOrigin:(CGPoint)cursorOrigin
                            inView:(UIView *)containerView
                           webView:(BrowserWebView *)webView {
    CGPoint point = [containerView convertPoint:cursorOrigin toView:webView];
    if (point.y < 0.0) {
        return point;
    }

    return point;
}

- (NSString *)resolvedElementJavaScriptAtPoint:(CGPoint)point
                                viewportWidth:(CGFloat)viewportWidth
                                         body:(NSString *)body {
    NSString *coordinates = viewportWidth > 0.0
        ? [NSString stringWithFormat:@"var scale=window.innerWidth/%.6f;var x=%.6f*scale;var y=%.6f*scale;",
           viewportWidth, point.x, point.y]
        : [NSString stringWithFormat:@"var x=%ld;var y=%ld;",
           (long)llround(point.x), (long)llround(point.y)];
    NSString *script = [NSString stringWithFormat:
                        @"(function(){"
                        "%@"
                        "var interactiveSelector=\"%@\";"
                        "var editableSelector=\"%@\";"
                        "function resolveElement(root, px, py) {"
                            "if (!root || typeof root.elementFromPoint !== 'function') { return null; }"
                            "var element = root.elementFromPoint(px, py);"
                            "while (element) {"
                                "if (element.shadowRoot && typeof element.shadowRoot.elementFromPoint === 'function') {"
                                    "var shadowRect = element.getBoundingClientRect();"
                                    "var shadowElement = resolveElement(element.shadowRoot, px - shadowRect.left, py - shadowRect.top);"
                                    "if (shadowElement && shadowElement !== element) {"
                                        "element = shadowElement;"
                                        "continue;"
                                    "}"
                                "}"
                                "if (element.tagName === 'IFRAME') {"
                                    "try {"
                                        "var frameRect = element.getBoundingClientRect();"
                                        "var frameDocument = element.contentDocument;"
                                        "var frameElement = resolveElement(frameDocument, px - frameRect.left, py - frameRect.top);"
                                        "if (frameElement) {"
                                            "element = frameElement;"
                                            "continue;"
                                        "}"
                                    "} catch (error) {}"
                                "}"
                                "return element;"
                            "}"
                            "return null;"
                        "}"
                        "function closestMatch(element, selector) {"
                            "while (element) {"
                                "if (element.matches && element.matches(selector)) { return element; }"
                                "element = element.parentElement;"
                            "}"
                            "return null;"
                        "}"
                        "var resolvedElement = resolveElement(document, x, y);"
                        "var interactiveElement = closestMatch(resolvedElement, interactiveSelector);"
                        "var editableElement = closestMatch(resolvedElement, editableSelector);"
                        "%@"
                        "})()",
                        coordinates,
                        kInteractiveElementSelector,
                        kEditableElementSelector,
                        body];
    return script;
}

- (void)evaluateResolvedElementJavaScriptAtPoint:(CGPoint)point
                                                webView:(BrowserWebView *)webView
                                                   body:(NSString *)body
                                              completion:(void (^)(NSString *, NSError *))completion {
    if (webView == nil) {
        if (completion) completion(nil, [NSError errorWithDomain:NSURLErrorDomain code:NSURLErrorCancelled userInfo:nil]);
        return;
    }

    NSString *script = [self resolvedElementJavaScriptAtPoint:point viewportWidth:CGRectGetWidth(webView.bounds) body:body];
    [webView evaluateJavaScript:script completionHandler:completion];
}

- (void)evaluateEditableElementJavaScriptAtPoint:(CGPoint)point
                                                webView:(BrowserWebView *)webView
                                                   body:(NSString *)body
                                              completion:(void (^)(NSString *, NSError *))completion {
    NSString *wrappedBody = [NSString stringWithFormat:
                             @"function browserIsEditableCandidate(element) {"
                                 "if (!element) { return false; }"
                                 "var tagName = element.tagName ? element.tagName.toLowerCase() : '';"
                                 "if (element.matches && element.matches(editableSelector)) { return true; }"
                                 "if (tagName === 'textarea' || tagName === 'select') { return true; }"
                                 "if (element.isContentEditable) { return true; }"
                                 "return false;"
                             "}"
                             "function browserEditableTarget() {"
                                 "var stored = window.__browserLastEditableElement;"
                                 "if (stored && stored.isConnected && browserIsEditableCandidate(stored)) { return stored; }"
                                 "var active = document.activeElement;"
                                 "if (active && browserIsEditableCandidate(active)) {"
                                     "window.__browserLastEditableElement = active;"
                                     "return active;"
                                 "}"
                                 "var candidate = editableElement || interactiveElement || resolvedElement;"
                                 "if (candidate && browserIsEditableCandidate(candidate)) {"
                                     "window.__browserLastEditableElement = candidate;"
                                     "return candidate;"
                                 "}"
                                 "if (candidate && candidate.closest) {"
                                     "var fallback = candidate.closest(editableSelector) || candidate.closest('textarea, select');"
                                     "if (fallback && browserIsEditableCandidate(fallback)) {"
                                         "window.__browserLastEditableElement = fallback;"
                                         "return fallback;"
                                     "}"
                                 "}"
                                 "return null;"
                             "}"
                             "%@",
                             body];
    [self evaluateResolvedElementJavaScriptAtPoint:point webView:webView body:wrappedBody completion:completion];
}

- (void)evaluateHoverStateAtCursorPoint:(CGPoint)point
                                 inView:(UIView *)containerView
                                webView:(BrowserWebView *)webView
                             completion:(void (^)(BOOL))completion {
    if (webView == nil || containerView == nil || CGRectGetWidth(webView.bounds) <= 0.0) {
        completion(NO);
        return;
    }

    CGPoint viewPoint = [containerView convertPoint:point toView:webView];
    if (viewPoint.y < 0.0) {
        completion(NO);
        return;
    }

    NSString *script = [self resolvedElementJavaScriptAtPoint:viewPoint
                                               viewportWidth:CGRectGetWidth(webView.bounds)
                                                        body:@"var candidate = interactiveElement || resolvedElement;"
                                                             "while (candidate) {"
                                                                 "if (candidate.matches && candidate.matches(interactiveSelector)) { return 'true'; }"
                                                                 "candidate = candidate.parentElement;"
                                                             "}"
                                                             "return 'false';"];
    [webView evaluateJavaScript:script completion:^(NSString *result) {
        completion([result isEqualToString:@"true"]);
    }];
}

- (void)scrollVerticallyBy:(CGFloat)delta
                atDOMPoint:(CGPoint)point
                   webView:(BrowserWebView *)webView
                completion:(void (^)(BOOL applied))completion {
    NSString *body = [NSString stringWithFormat:
        @"const deltaY = %.6f * scale;"
        "const target = resolvedElement || document.scrollingElement;"
        "if (!target || !deltaY) return 'false';"
        "const view = target.ownerDocument.defaultView;"
        "let clientX = x, clientY = y;"
        "for (let frame = view.frameElement; frame; frame = frame.ownerDocument.defaultView.frameElement) {"
            "const rect = frame.getBoundingClientRect();"
            "clientX -= rect.left + frame.clientLeft;"
            "clientY -= rect.top + frame.clientTop;"
        "}"
        "const wheel = new view.WheelEvent('wheel', {"
            "deltaY, clientX, clientY, bubbles: true, cancelable: true, composed: true"
        "});"
        "if (!target.dispatchEvent(wheel)) return 'true';"
        // Programmatic WheelEvents run listeners but do not perform WebKit's default scroll.
        "for (let node = target; node;) {"
            "const doc = node.ownerDocument;"
            "const isRoot = node === doc.scrollingElement;"
            "const style = doc.defaultView.getComputedStyle(node);"
            "if (node.scrollHeight > node.clientHeight &&"
                " (isRoot ? !/^(hidden|clip)$/.test(style.overflowY) : /^(auto|scroll|overlay)$/.test(style.overflowY))) {"
                "const before = node.scrollTop;"
                "node.scrollBy({ top: deltaY, behavior: 'instant' });"
                "if (node.scrollTop !== before) return 'true';"
                "if (/^(contain|none)$/.test(style.overscrollBehaviorY)) return 'false';"
            "}"
            "node = isRoot ? doc.defaultView.frameElement :"
                " (node.parentElement || node.getRootNode().host || doc.scrollingElement);"
        "}"
        "return 'false';", delta];
    [self evaluateResolvedElementJavaScriptAtPoint:point webView:webView body:body completion:^(NSString *result, NSError *error) {
        completion(error == nil && [result isEqualToString:@"true"]);
    }];
}

- (NSString *)javaScriptEscapedString:(NSString *)string {
    NSString *escapedString = string ?: @"";
    escapedString = [escapedString stringByReplacingOccurrencesOfString:@"\\" withString:@"\\\\"];
    escapedString = [escapedString stringByReplacingOccurrencesOfString:@"'" withString:@"\\'"];
    escapedString = [escapedString stringByReplacingOccurrencesOfString:@"\n" withString:@"\\n"];
    escapedString = [escapedString stringByReplacingOccurrencesOfString:@"\r" withString:@"\\r"];
    escapedString = [escapedString stringByReplacingOccurrencesOfString:@"\u2028" withString:@"\\u2028"];
    escapedString = [escapedString stringByReplacingOccurrencesOfString:@"\u2029" withString:@"\\u2029"];
    return escapedString;
}

- (void)linkInfoAtDOMPoint:(CGPoint)point
                              webView:(BrowserWebView *)webView
                   completion:(void (^)(NSDictionary *, NSError *))completion {
     [self evaluateResolvedElementJavaScriptAtPoint:point
                                                               webView:webView
                                                                  body:@"function browserAbsoluteURL(url) {"
                                                                       "if (!url) { return ''; }"
                                                                       "try { return String(new URL(url, document.baseURI).toString()); } catch (error) { return String(url); }"
                                                                       "}"
                                                                       "var element = interactiveElement || resolvedElement;"
                                                                       "if (!element) { return ''; }"
                                                                       "var link = null;"
                                                                       "if (element.closest) {"
                                                                           "link = element.closest('a[href]');"
                                                                       "}"
                                                                       "if (!link && element.tagName && element.tagName.toLowerCase() === 'a') {"
                                                                           "link = element;"
                                                                       "}"
                                                                       "if (!link) { return ''; }"
                                                                       "var href = link.href || (link.getAttribute ? (link.getAttribute('href') || '') : '');"
                                                                       "if (!href) { return ''; }"
                                                                       "var target = link.getAttribute ? (link.getAttribute('target') || '') : '';"
                                                                       "return JSON.stringify({"
                                                                           "href: browserAbsoluteURL(href),"
                                                                           "target: String(target || '').toLowerCase()"
                                                                       "});" completion:^(NSString *result, NSError *error) {
        completion([self JSONObjectFromJavaScriptString:result], error);
    }];
}

- (NSDictionary *)JSONObjectFromJavaScriptString:(NSString *)string {
    if (string.length == 0) {
        return nil;
    }

    NSData *data = [string dataUsingEncoding:NSUTF8StringEncoding];
    if (data == nil) {
        return nil;
    }

    id object = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    if (![object isKindOfClass:[NSDictionary class]]) {
        return nil;
    }

    return object;
}

@end
