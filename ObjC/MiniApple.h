#ifndef MINI_APPLE_H
#define MINI_APPLE_H

#include <stddef.h>
#include <stdint.h>
#include <stdbool.h>

typedef bool BOOL;
#define YES ((BOOL)1)
#define NO  ((BOOL)0)

typedef long NSInteger;
typedef unsigned long NSUInteger;
typedef double CGFloat;

typedef struct CGPoint {
    CGFloat x;
    CGFloat y;
} CGPoint;

typedef struct CGSize {
    CGFloat width;
    CGFloat height;
} CGSize;

typedef struct CGRect {
    CGPoint origin;
    CGSize size;
} CGRect;

static inline CGRect CGRectMake(CGFloat x, CGFloat y, CGFloat w, CGFloat h) {
    CGRect r;
    r.origin.x = x;
    r.origin.y = y;
    r.size.width = w;
    r.size.height = h;
    return r;
}

static inline CGSize CGSizeMake(CGFloat w, CGFloat h) {
    CGSize s;
    s.width = w;
    s.height = h;
    return s;
}

typedef const void *CFTypeRef;
typedef const struct __CFAllocator *CFAllocatorRef;
typedef const struct __CFData *CFDataRef;
typedef struct __CFData *CFMutableDataRef;
typedef const struct __CFString *CFStringRef;
typedef const struct __CFDictionary *CFDictionaryRef;
typedef const struct __CFNumber *CFNumberRef;
typedef long CFIndex;

extern const CFAllocatorRef kCFAllocatorDefault;
extern CFDataRef CFDataCreate(CFAllocatorRef allocator, const uint8_t *bytes, CFIndex length);
extern CFMutableDataRef CFDataCreateMutable(CFAllocatorRef allocator, CFIndex capacity);
extern const uint8_t *CFDataGetBytePtr(CFDataRef theData);
extern CFIndex CFDataGetLength(CFDataRef theData);
extern CFNumberRef CFNumberCreate(CFAllocatorRef allocator, CFIndex theType, const void *valuePtr);
extern CFDictionaryRef CFDictionaryCreate(CFAllocatorRef allocator, const void **keys, const void **values, CFIndex numValues, const void *keyCallBacks, const void *valueCallBacks);
extern const char kCFTypeDictionaryKeyCallBacks[];
extern const char kCFTypeDictionaryValueCallBacks[];
extern void CFRelease(CFTypeRef cf);

typedef struct CGColorSpace *CGColorSpaceRef;
typedef struct CGDataProvider *CGDataProviderRef;
typedef struct CGImage *CGImageRef;
typedef struct CGContext *CGContextRef;
typedef struct CGImageSource *CGImageSourceRef;

extern const CFStringRef kCGColorSpaceSRGB;
extern CGColorSpaceRef CGColorSpaceCreateWithName(CFStringRef name);
extern CGColorSpaceRef CGColorSpaceCreateDeviceRGB(void);
extern void CGColorSpaceRelease(CGColorSpaceRef space);

extern CGDataProviderRef CGDataProviderCreateWithCFData(CFDataRef data);
extern void CGDataProviderRelease(CGDataProviderRef provider);

enum {
    kCGImageAlphaNoneSkipLast = 5
};

enum {
    kCGRenderingIntentDefault = 0
};

enum {
    kCGInterpolationHigh = 3
};

extern CGImageRef CGImageCreate(
    size_t width,
    size_t height,
    size_t bitsPerComponent,
    size_t bitsPerPixel,
    size_t bytesPerRow,
    CGColorSpaceRef space,
    uint32_t bitmapInfo,
    CGDataProviderRef provider,
    const CGFloat *decode,
    bool shouldInterpolate,
    int intent
);
extern size_t CGImageGetWidth(CGImageRef image);
extern size_t CGImageGetHeight(CGImageRef image);
extern CGColorSpaceRef CGImageGetColorSpace(CGImageRef image);
extern void CGImageRelease(CGImageRef image);

extern CGContextRef CGBitmapContextCreate(
    void *data,
    size_t width,
    size_t height,
    size_t bitsPerComponent,
    size_t bytesPerRow,
    CGColorSpaceRef space,
    uint32_t bitmapInfo
);
extern CGImageRef CGBitmapContextCreateImage(CGContextRef context);
extern size_t CGBitmapContextGetWidth(CGContextRef context);
extern size_t CGBitmapContextGetHeight(CGContextRef context);
extern void CGContextDrawImage(CGContextRef c, CGRect rect, CGImageRef image);
extern void CGContextSetInterpolationQuality(CGContextRef c, int quality);
extern CGRect CGContextGetClipBoundingBox(CGContextRef c);
extern void CGContextTranslateCTM(CGContextRef c, CGFloat tx, CGFloat ty);
extern void CGContextScaleCTM(CGContextRef c, CGFloat sx, CGFloat sy);
extern void CGContextRotateCTM(CGContextRef c, CGFloat angle);
extern void CGContextRelease(CGContextRef c);

typedef struct CGImageSource *CGImageSourceRef;
typedef struct CGImageDestination *CGImageDestinationRef;

extern CGImageSourceRef CGImageSourceCreateWithData(CFDataRef data, CFDictionaryRef options);
extern CGImageRef CGImageSourceCreateImageAtIndex(CGImageSourceRef isrc, size_t index, CFDictionaryRef options);
extern CGImageDestinationRef CGImageDestinationCreateWithData(CFMutableDataRef data, CFStringRef type, size_t count, CFDictionaryRef options);
extern void CGImageDestinationAddImage(CGImageDestinationRef idst, CGImageRef image, CFDictionaryRef properties);
extern bool CGImageDestinationFinalize(CGImageDestinationRef idst);
extern const CFStringRef kCGImageDestinationLossyCompressionQuality;

// Our shared IIQ parser entrypoints (strictly read-only)
extern CGImageRef IIQExtractPreviewFromPath(const char *path);
extern CGImageRef IIQExtractThumbnailForPixelSize(const char *path, int max_pixels);
extern CGImageRef IIQExtractHDPreviewFromPath(const char *path);

#ifdef __OBJC__
#ifndef nil
#define nil ((id)0)
#endif
__attribute__((objc_root_class))
@interface NSObject {
    void *isa;
}
+ (instancetype)alloc;
- (instancetype)init;
- (void)dealloc;
@end

@interface NSString : NSObject
+ (instancetype)stringWithUTF8String:(const char *)cString;
- (const char *)UTF8String;
@end

@interface NSBundle : NSObject
+ (NSBundle *)mainBundle;
- (NSString *)bundlePath;
@end

@interface NSURL : NSObject
+ (instancetype)URLWithString:(NSString *)URLString;
- (const char *)fileSystemRepresentation;
- (BOOL)startAccessingSecurityScopedResource;
- (void)stopAccessingSecurityScopedResource;
@end

@interface NSError : NSObject
+ (instancetype)errorWithDomain:(NSString *)domain code:(NSInteger)code userInfo:(id)dict;
@end

@interface QLFileThumbnailRequest : NSObject
- (NSURL *)fileURL;
- (CGSize)maximumSize;
- (CGSize)minimumSize;
- (CGFloat)scale;
@end

@interface QLThumbnailReply : NSObject
+ (instancetype)replyWithContextSize:(CGSize)contextSize drawingBlock:(BOOL (^)(CGContextRef context))drawingBlock;
@end

@interface QLThumbnailProvider : NSObject
- (void)provideThumbnailForFileRequest:(QLFileThumbnailRequest *)request
                     completionHandler:(void (^)(QLThumbnailReply *reply, NSError *error))handler;
@end

@interface NSData : NSObject
+ (instancetype)dataWithBytes:(const void *)bytes length:(NSUInteger)length;
@end

@interface UTType : NSObject
@end
extern UTType *UTTypeJPEG;
extern UTType *UTTypePNG;

@interface QLFilePreviewRequest : NSObject
- (NSURL *)fileURL;
@end

@interface QLPreviewReply : NSObject
- (instancetype)initWithContextSize:(CGSize)contextSize
                           isBitmap:(BOOL)isBitmap
                       drawingBlock:(BOOL (^)(CGContextRef context, QLPreviewReply *reply, NSError **error))drawingBlock;
- (instancetype)initWithDataOfContentType:(UTType *)contentType
                              contentSize:(CGSize)contentSize
                        dataCreationBlock:(NSData *(^)(QLPreviewReply *replyToUpdate, NSError **error))dataCreationBlock;
@end

@interface QLPreviewProvider : NSObject
- (void)providePreviewForFileRequest:(QLFilePreviewRequest *)request
                   completionHandler:(void (^)(QLPreviewReply *reply, NSError *error))handler;
@end

@interface NSFont : NSObject
+ (NSFont *)systemFontOfSize:(CGFloat)fontSize;
+ (NSFont *)boldSystemFontOfSize:(CGFloat)fontSize;
@end

@interface NSView : NSObject
- (instancetype)initWithFrame:(CGRect)frameRect;
- (void)addSubview:(NSView *)view;
- (void)setFrame:(CGRect)frame;
@end

@interface NSTextField : NSView
+ (instancetype)labelWithString:(NSString *)stringValue;
+ (instancetype)wrappingLabelWithString:(NSString *)stringValue;
- (void)setFont:(NSFont *)font;
- (void)setStringValue:(NSString *)stringValue;
@end

@interface NSButton : NSView
+ (instancetype)buttonWithTitle:(NSString *)title target:(id)target action:(SEL)action;
- (void)setKeyEquivalent:(NSString *)keyEquivalent;
@end

@interface NSWindow : NSObject
- (instancetype)initWithContentRect:(CGRect)contentRect
                          styleMask:(NSUInteger)style
                            backing:(NSUInteger)backingStoreType
                              defer:(BOOL)flag;
- (void)setTitle:(NSString *)title;
- (void)center;
- (void)setContentView:(NSView *)view;
- (void)makeKeyAndOrderFront:(id)sender;
@end

@interface NSWorkspace : NSObject
+ (NSWorkspace *)sharedWorkspace;
- (BOOL)openURL:(NSURL *)url;
@end

@interface NSApplication : NSObject
+ (NSApplication *)sharedApplication;
- (void)setDelegate:(id)delegate;
- (BOOL)setActivationPolicy:(NSInteger)activationPolicy;
- (void)activateIgnoringOtherApps:(BOOL)flag;
- (void)run;
- (void)terminate:(id)sender;
@end

extern id NSApp;
#endif

#endif
