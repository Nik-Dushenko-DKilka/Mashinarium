#import <AppKit/AppKit.h>

/// The same entry point as Sources/UI/Entry.swift, returning a view the tests can recognize.
void *makeRootView(void) {
    NSView *view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 100, 100)];
    view.identifier = @"fake-ui";
    return (void *)CFBridgingRetain(view);
}
