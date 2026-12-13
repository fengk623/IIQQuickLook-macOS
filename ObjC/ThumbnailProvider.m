#include "MiniApple.h"
#include <math.h>

@interface IIQImageBox : NSObject {
    CGImageRef _image;
}
- (instancetype)initWithImage:(CGImageRef)image;
- (CGImageRef)image;
@end

@implementation IIQImageBox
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

@interface ThumbnailProvider : QLThumbnailProvider
@end

@implementation ThumbnailProvider

- (void)provideThumbnailForFileRequest:(QLFileThumbnailRequest *)request
                     completionHandler:(void (^)(QLThumbnailReply *reply, NSError *error))handler {
    NSURL *url = [request fileURL];
    if (!url) {
        handler(nil, [NSError errorWithDomain:[NSString stringWithUTF8String:"com.local.IIQQuickLook"] code:1 userInfo:nil]);
        return;
    }

    CGSize maxSize = [request maximumSize];
    CGFloat reqScale = [request scale];
    if (reqScale < 1.0) reqScale = 1.0;
    int reqMaxPx = (int)ceil(((maxSize.width > maxSize.height) ? maxSize.width : maxSize.height) * reqScale);

    BOOL accessed = [url startAccessingSecurityScopedResource];
    const char *path = [url fileSystemRepresentation];
    CGImageRef cgImage = IIQExtractThumbnailForPixelSize(path, reqMaxPx);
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

    CGFloat scaleX = maxSize.width / imgW;
    CGFloat scaleY = maxSize.height / imgH;
    CGFloat scale = (scaleX < scaleY) ? scaleX : scaleY;
    CGFloat drawW = floor(imgW * scale);
    CGFloat drawH = floor(imgH * scale);
    if (drawW < 1.0) drawW = 1.0;
    if (drawH < 1.0) drawH = 1.0;
    CGSize drawSize = CGSizeMake(drawW, drawH);

    IIQImageBox *box = [[IIQImageBox alloc] initWithImage:cgImage];

    QLThumbnailReply *reply = [QLThumbnailReply replyWithContextSize:drawSize drawingBlock:^BOOL(CGContextRef context) {
        CGImageRef img = [box image];
        if (!img) return NO;
        CGRect targetRect = CGContextGetClipBoundingBox(context);
        if (targetRect.size.width <= 0 || targetRect.size.height <= 0) {
            targetRect = CGRectMake(0, 0, drawSize.width, drawSize.height);
        }
        CGContextSetInterpolationQuality(context, kCGInterpolationHigh);
        CGContextDrawImage(context, targetRect, img);
        return YES;
    }];

    handler(reply, nil);
}

@end
