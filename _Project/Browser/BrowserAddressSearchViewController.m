#import "BrowserAddressSearchViewController.h"
#import "BrowserTVAppearance.h"
#import "BrowserPreferencesStore.h"
#import "BrowserWebsiteLanguage.h"

API_AVAILABLE(tvos(14.0))
@interface BrowserAddressSuggestionCell : UITableViewCell
- (void)refreshFocusColors;
@end

@implementation BrowserAddressSuggestionCell
- (void)refreshFocusColors {
    UIColor *color = self.isFocused ? BrowserTVFocusedTextColor() : UIColor.whiteColor;
    self.textLabel.textColor = color;
    self.imageView.tintColor = color;
}
- (void)didUpdateFocusInContext:(UIFocusUpdateContext *)context withAnimationCoordinator:(UIFocusAnimationCoordinator *)coordinator {
    [super didUpdateFocusInContext:context withAnimationCoordinator:coordinator];
    [coordinator addCoordinatedAnimations:^{ [self refreshFocusColors]; } completion:nil];
}
@end

API_AVAILABLE(tvos(14.0))
@interface BrowserAddressSearchResultsController : UITableViewController
@property (nonatomic, copy) NSArray<NSString *> *items;
@property (nonatomic, copy) void (^activate)(NSString *text);
@end

@implementation BrowserAddressSearchResultsController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.tableView.backgroundColor = UIColor.clearColor;
    self.tableView.rowHeight = 64;
    self.tableView.remembersLastFocusedIndexPath = YES;
}

- (void)setItems:(NSArray<NSString *> *)items {
    if ([_items isEqualToArray:items]) return;
    _items = [items copy];
    if (self.isViewLoaded) [self.tableView reloadData];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.items.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)path {
    BrowserAddressSuggestionCell *cell = [tableView dequeueReusableCellWithIdentifier:@"SearchSuggestion"];
    if (!cell) {
        cell = [[BrowserAddressSuggestionCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"SearchSuggestion"];
        cell.backgroundColor = UIColor.clearColor;
        cell.textLabel.font = [UIFont systemFontOfSize:26 weight:UIFontWeightMedium];
    }
    cell.textLabel.text = self.items[path.row];
    cell.imageView.image = [UIImage systemImageNamed:path.row == 0 ? @"arrow.right.circle" : @"magnifyingglass"];
    [cell refreshFocusColors];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)path {
    if (path.row < self.items.count && self.activate) self.activate(self.items[path.row]);
}

@end

@interface BrowserAddressSearchViewController () <UISearchResultsUpdating, UISearchBarDelegate>
@property (nonatomic, copy) void (^submit)(NSString *text);
@property (nonatomic) NSURLSession *suggestionSession;
@property (nonatomic) NSURLSessionDataTask *suggestionTask;
@property (nonatomic) NSUInteger suggestionGeneration;
@property (nonatomic, copy) NSString *lastQuery;
@property (nonatomic) BrowserAddressSearchResultsController *results;
@end

@implementation BrowserAddressSearchViewController

- (instancetype)initWithInitialText:(NSString *)text submit:(void (^)(NSString *))submit {
    BrowserAddressSearchResultsController *results = [[BrowserAddressSearchResultsController alloc] initWithStyle:UITableViewStylePlain];
    UISearchController *search = [[UISearchController alloc] initWithSearchResultsController:results];
    self = [super initWithSearchController:search];
    if (!self) return nil;
    self.modalPresentationStyle = UIModalPresentationFullScreen;
    self.results = results;
    __weak typeof(self) weakSelf = self;
    results.activate = ^(NSString *value) { [weakSelf submitText:value]; };
    self.submit = submit;
    search.searchResultsUpdater = self;
    search.searchBar.delegate = self;
    search.searchBar.placeholder = @"Search or enter an address";
    search.searchBar.keyboardType = UIKeyboardTypeWebSearch;
    search.searchBar.returnKeyType = UIReturnKeySearch;
    search.searchBar.text = text ?: @"";
    NSURLSessionConfiguration *configuration = NSURLSessionConfiguration.ephemeralSessionConfiguration;
    configuration.timeoutIntervalForRequest = 5;
    configuration.HTTPShouldSetCookies = NO;
    configuration.URLCache = nil;
    self.suggestionSession = [NSURLSession sessionWithConfiguration:configuration];
    return self;
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [self.searchController.searchBar becomeFirstResponder];
    [self updateSearchResultsForSearchController:self.searchController];
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    self.suggestionGeneration++;
    [self.suggestionTask cancel];
    self.lastQuery = nil;
}

- (void)dealloc {
    [self.suggestionSession invalidateAndCancel];
}

- (BOOL)canRequestSuggestionsForText:(NSString *)text {
    if (text.length < 2 || text.length > 120) return NO;
    NSString *lowercase = text.lowercaseString;
    if ([lowercase hasPrefix:@"http"] || [lowercase hasPrefix:@"www"] || [lowercase hasPrefix:@"localhost"]) return NO;
    if ([text rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@"/:@?=#"]].location != NSNotFound) return NO;
    if ([text containsString:@"."] && [text rangeOfCharacterFromSet:NSCharacterSet.whitespaceCharacterSet].location == NSNotFound) return NO;
    return YES;
}

- (void)updateSearchResultsForSearchController:(UISearchController *)searchController {
    NSString *query = [searchController.searchBar.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet] ?: @"";
    if ([query isEqualToString:self.lastQuery] || !self.submit) return;
    self.lastQuery = query;
    NSUInteger generation = ++self.suggestionGeneration;
    [self.suggestionTask cancel];
    self.suggestionTask = nil;
    if (!query.length) {
        self.results.items = @[];
        return;
    }
    // Keep an immediate action for the typed input, even if suggestions fail.
    self.results.items = @[query];
    if (![self canRequestSuggestionsForText:query]) return;

    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        typeof(self) owner = weakSelf;
        if (!owner || owner.suggestionGeneration != generation || !owner.submit) return;
        NSURLComponents *components = [NSURLComponents componentsWithString:@"https://suggestqueries.google.com/complete/search"];
        BrowserPreferencesStore *preferences = [BrowserPreferencesStore new];
        NSString *language = preferences.effectiveWebsiteLanguage;
        BOOL strict = preferences.strictWebsiteLanguageEnabled;
        NSMutableArray *queryItems = [NSMutableArray arrayWithArray:@[[NSURLQueryItem queryItemWithName:@"client" value:@"firefox"],
                                  [NSURLQueryItem queryItemWithName:@"q" value:query]]];
        if (language.length) [queryItems addObject:[NSURLQueryItem queryItemWithName:@"hl" value:BrowserGoogleLanguage(language)]];
        components.queryItems = queryItems;
        components.percentEncodedQuery = [components.percentEncodedQuery stringByReplacingOccurrencesOfString:@"+" withString:@"%2B"];
        NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:components.URL];
        [request setValue:BrowserWebsiteAcceptLanguage(language) forHTTPHeaderField:@"Accept-Language"];
        owner.suggestionTask = [owner.suggestionSession dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            if (error || !data || data.length > 65536 || [(NSHTTPURLResponse *)response statusCode] != 200) return;
            id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
            if (![json isKindOfClass:NSArray.class] || [json count] < 2 || ![json[1] isKindOfClass:NSArray.class]) return;
            NSMutableArray *items = [NSMutableArray arrayWithObject:query];
            NSMutableSet *seen = [NSMutableSet setWithObject:query.lowercaseString];
            for (id value in json[1]) {
                if (![value isKindOfClass:NSString.class] || ![value length] || [value length] > 200) continue;
                NSString *key = [value lowercaseString];
                if ([seen containsObject:key] || (strict && !BrowserSuggestionMatchesPreferredLanguages(value, language))) continue;
                [seen addObject:key];
                [items addObject:value];
                if (items.count >= 7) break;
            }
            dispatch_async(dispatch_get_main_queue(), ^{
                typeof(self) current = weakSelf;
                if (!current || current.suggestionGeneration != generation || !current.submit) return;
                current.results.items = items;
            });
        }];
        [owner.suggestionTask resume];
    });
}

- (void)submitText:(NSString *)text {
    NSString *input = [text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (!input.length || !self.submit) return;
    void (^submit)(NSString *) = self.submit;
    self.submit = nil;
    self.suggestionGeneration++;
    [self.suggestionTask cancel];
    [self dismissViewControllerAnimated:YES completion:^{ submit(input); }];
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
    [self submitText:searchBar.text];
}

@end
