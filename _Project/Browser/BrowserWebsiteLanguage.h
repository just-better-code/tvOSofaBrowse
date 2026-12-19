#import <Foundation/Foundation.h>
#import <NaturalLanguage/NaturalLanguage.h>
#import <dlfcn.h>
#import <objc/message.h>

// W3Techs web-content ranking, 2026-12-19, top twenty excluding Russian.
static inline NSArray<NSArray<NSString *> *> *BrowserWebsiteLanguageChoices(void) {
    return @[@[@"en", @"English"], @[@"es", @"Español"], @[@"de", @"Deutsch"], @[@"ja", @"日本語"],
             @[@"fr", @"Français"], @[@"pt", @"Português"], @[@"it", @"Italiano"], @[@"nl", @"Nederlands"],
             @[@"pl", @"Polski"], @[@"tr", @"Türkçe"], @[@"id", @"Bahasa Indonesia"], @[@"zh", @"中文"],
             @[@"fa", @"فارسی"], @[@"cs", @"Čeština"], @[@"vi", @"Tiếng Việt"], @[@"ko", @"한국어"],
             @[@"ar", @"العربية"], @[@"uk", @"Українська"], @[@"hu", @"Magyar"], @[@"sv", @"Svenska"]];
}

static inline NSArray<NSString *> *BrowserPreferredWebsiteLanguages(NSString *language) {
    if (!language.length) return @[@"en"];
    NSString *primary = [language componentsSeparatedByString:@"-"].firstObject.lowercaseString;
    return [primary isEqualToString:@"en"] ? @[language] : @[language, @"en"];
}

static inline NSString *BrowserWebsiteAcceptLanguage(NSString *language) {
    NSArray<NSString *> *languages = BrowserPreferredWebsiteLanguages(language);
    return languages.count == 1 ? languages.firstObject : [NSString stringWithFormat:@"%@,en;q=0.9", languages.firstObject];
}

static inline NSString *BrowserGoogleLanguage(NSString *language) {
    NSString *primary = [language componentsSeparatedByString:@"-"].firstObject.lowercaseString;
    if ([primary isEqualToString:@"zh"]) {
        NSString *lowercase = language.lowercaseString;
        return ([lowercase containsString:@"hant"] || [lowercase containsString:@"-tw"] || [lowercase containsString:@"-hk"]) ? @"zh-TW" : @"zh-CN";
    }
    for (NSArray<NSString *> *choice in BrowserWebsiteLanguageChoices()) {
        if ([choice.firstObject isEqualToString:primary]) return primary;
    }
    return language;
}

static inline NSString *BrowserGoogleLanguageFilter(NSString *language) {
    NSString *primary = [language componentsSeparatedByString:@"-"].firstObject.lowercaseString;
    if ([primary isEqualToString:@"zh"]) return @"lang_zh-CN|lang_zh-TW|lang_en";
    for (NSArray<NSString *> *choice in BrowserWebsiteLanguageChoices()) {
        if ([choice.firstObject isEqualToString:primary])
            return [primary isEqualToString:@"en"] ? @"lang_en" : [NSString stringWithFormat:@"lang_%@|lang_en", primary];
    }
    return nil;
}

// Suggestions are optional generated text. Keep ambiguous titles and isolated
// words, and discard only multiword phrases confidently identified in another
// language. The user's actual query is never passed through this filter.
static inline BOOL BrowserSuggestionMatchesPreferredLanguages(NSString *suggestion, NSString *language) {
    if (suggestion.length < 10) return YES;
    NSUInteger words = 0;
    for (NSString *word in [suggestion componentsSeparatedByCharactersInSet:NSCharacterSet.letterCharacterSet.invertedSet]) {
        if (word.length >= 2) words++;
    }
    if (words < 2) return YES;
    NLLanguageRecognizer *recognizer = [NLLanguageRecognizer new];
    [recognizer processString:suggestion];
    NSString *detected = recognizer.dominantLanguage;
    if (!detected || [detected isEqualToString:NLLanguageUndetermined]) return YES;
    NSString *primary = [language componentsSeparatedByString:@"-"].firstObject.lowercaseString;
    if ([detected isEqualToString:primary] || [detected isEqualToString:NLLanguageEnglish]) return YES;
    NSDictionary<NLLanguage, NSNumber *> *hypotheses = [recognizer languageHypothesesWithMaximum:3];
    return [hypotheses[detected] doubleValue] < 0.90;
}

// WebKit's C language override is process-wide and may be absent on tvOS.
// Resolve it dynamically before creating any web content processes.
static inline BOOL BrowserSetWebKitPreferredLanguage(NSString *language) {
    const void *(*createConfiguration)(void) = dlsym(RTLD_DEFAULT, "WKContextConfigurationCreate");
    const void *(*createString)(const char *) = dlsym(RTLD_DEFAULT, "WKStringCreateWithUTF8CString");
    const void *(*createArray)(const void **, size_t) = dlsym(RTLD_DEFAULT, "WKArrayCreate");
    void (*setLanguages)(const void *, const void *) = dlsym(RTLD_DEFAULT, "WKContextConfigurationSetOverrideLanguages");
    void (*releaseObject)(const void *) = dlsym(RTLD_DEFAULT, "WKRelease");
    if (!createConfiguration || !createString || !createArray || !setLanguages || !releaseObject) return NO;

    const void *configuration = createConfiguration();
    NSArray<NSString *> *preferred = BrowserPreferredWebsiteLanguages(language);
    const void *tags[2] = {NULL, NULL};
    NSUInteger count = preferred.count;
    BOOL valid = YES;
    for (NSUInteger index = 0; index < count; index++) {
        tags[index] = createString(preferred[index].UTF8String);
        if (!tags[index]) valid = NO;
    }
    const void *languages = valid ? createArray(tags, count) : NULL;
    BOOL applied = configuration && languages;
    if (applied) setLanguages(configuration, languages);
    if (languages) releaseObject(languages);
    for (NSUInteger index = 0; index < count; index++) if (tags[index]) releaseObject(tags[index]);
    if (configuration) releaseObject(configuration);
    return applied;
}

// The native override is read when a WebContent process starts. Reusing an
// already-running process can retain its old Accept-Language and worker locale.
static inline BOOL BrowserRestartWebKitLanguageProcesses(id processPool, id dataStore) {
    SEL terminate = NSSelectorFromString(@"_terminateAllWebContentProcesses");
    SEL terminateNetwork = NSSelectorFromString(@"_terminateNetworkProcess");
    BOOL content = [processPool respondsToSelector:terminate];
    BOOL network = [dataStore respondsToSelector:terminateNetwork];
    if (!content || !network) return NO;
    ((void (*)(id, SEL))objc_msgSend)(processPool, terminate);
    ((void (*)(id, SEL))objc_msgSend)(dataStore, terminateNetwork);
    return YES;
}

// A native WebKit override can apply to newly created web/worker processes;
// document-start script keeps an existing WebKit process consistent as well.
static inline NSString *BrowserWebsiteLanguageScript(NSString *language) {
    NSData *data = [NSJSONSerialization dataWithJSONObject:BrowserPreferredWebsiteLanguages(language) options:0 error:nil];
    NSString *json = data ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : nil;
    if (!json.length) return nil;
    return [NSString stringWithFormat:@"(function(){const languages=Object.freeze(%@);"
        "for(const [key,value] of [['language',languages[0]],['languages',languages]]){"
        "try{const descriptor=Object.getOwnPropertyDescriptor(Navigator.prototype,key);"
        "Object.defineProperty(Navigator.prototype,key,{get:()=>value,configurable:true,enumerable:descriptor?.enumerable??true});}catch(e){}}})();", json];
}
