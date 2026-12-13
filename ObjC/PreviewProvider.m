#include "MiniApple.h"

@interface IIQPreviewImageBox : NSObject {
    CGImageRef _image;
}
- (instancetype)initWithImage:(CGImageRef)image;
- (CGImageRef)image;
@end

@implementation IIQPreviewImageBox
- (instancetype)initWithImage:(CGImageRef)image {
    self = [super init];
    if (self) {
        _image = image;
    }
    return self;
}
- (CGImageRef)image {
    return _image;
}
- (void)dealloc {
    if (_image) {
        CGImageRelease(_image);
        _image = NULL;
    }
}
@end

@protocol QLPreviewingController
@optional
- (void)providePreviewForFileRequest:(QLFilePreviewRequest *)request
                   completionHandler:(void (^)(QLPreviewReply *reply, NSError *error))handler;
@end

@interface PreviewProvider : QLPreviewProvider <QLPreviewingController>
@end

@implementation PreviewProvider

- (void)providePreviewForFileRequest:(QLFilePreviewRequest *)request
                   completionHandler:(void (^)(QLPreviewReply *reply, NSError *error))handler {
    NSURL *url = [request fileURL];
    if (!url) {
        handler(nil, [NSError errorWithDomain:[NSString stringWithUTF8String:"com.local.IIQQuickLook"] code:1 userInfo:nil]);
        return;
    }

    BOOL accessed = [url startAccessingSecurityScopedResource];
    const char *path = [url fileSystemRepresentation];
    CGImageRef cgImage = IIQExtractHDPreviewFromPath(path);
    if (accessed) {
        [url stopAccessingSecurityScopedResource];
    }

    if (!cgImage) {
        handler(nil, [NSError errorWithDomain:[NSString stringWithUTF8String:"com.local.IIQQuickLook"] code:2 userInfo:nil]);
        return;
    }

    CGFloat imgW = (CGFloat)CGImageGetWidth(cgImage);
    CGFloat imgH = (CGFloat)CGImageGetHeight(cgImage);
    if (imgW <= 0 || imgH <= 0) {
        CGImageRelease(cgImage);
        handler(nil, [NSError errorWithDomain:[NSString stringWithUTF8String:"com.local.IIQQuickLook"] code:3 userInfo:nil]);
        return;
    }

    CGSize contentSize = CGSizeMake(imgW, imgH);
    IIQPreviewImageBox *box = [[IIQPreviewImageBox alloc] initWithImage:cgImage];

    QLPreviewReply *reply = [[QLPreviewReply alloc] initWithDataOfContentType:UTTypeJPEG
                                                                  contentSize:contentSize
                                                            dataCreationBlock:^NSData *(QLPreviewReply *replyToUpdate, NSError **error) {
        (void)replyToUpdate;
        CGImageRef img = [box image];
        if (!img) {
            if (error) *error = [NSError errorWithDomain:[NSString stringWithUTF8String:"com.local.IIQQuickLook"] code:4 userInfo:nil];
            return nil;
        }
        CFMutableDataRef jpegData = CFDataCreateMutable(kCFAllocatorDefault, 0);
        if (!jpegData) return nil;

        CGImageDestinationRef dest = CGImageDestinationCreateWithData(
            jpegData,
            (__bridge CFStringRef)[NSString stringWithUTF8String:"public.jpeg"],
            1,
            NULL
        );
        if (!dest) {
            CFRelease(jpegData);
            return nil;
        }

        float quality = 0.86f;
        // kCFNumberFloat32Type = 12
        CFNumberRef qNum = CFNumberCreate(kCFAllocatorDefault, 12, &quality);
        const void *keys[1] = { kCGImageDestinationLossyCompressionQuality };
        const void *vals[1] = { qNum };
        CFDictionaryRef props = CFDictionaryCreate(
            kCFAllocatorDefault,
            keys,
            vals,
            1,
            kCFTypeDictionaryKeyCallBacks,
            kCFTypeDictionaryValueCallBacks
        );

        CGImageDestinationAddImage(dest, img, props);
        bool ok = CGImageDestinationFinalize(dest);

        if (props) CFRelease(props);
        if (qNum) CFRelease(qNum);
        CFRelease(dest);

        if (!ok) {
            CFRelease(jpegData);
            return nil;
        }

        NSData *nsData = [NSData dataWithBytes:CFDataGetBytePtr(jpegData)
                                        length:(NSUInteger)CFDataGetLength(jpegData)];
        CFRelease(jpegData);
        return nsData;
    }];

    handler(reply, nil);
}

@end
