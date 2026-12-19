#import <AVFoundation/AVFoundation.h>
#import <Quartz/Quartz.h>
#import <ImageIO/ImageIO.h>
#define PLUGIN_ID "camera"
#include "abi.h"
#include "requests.h"

@interface SurfacePicture : NSObject
@property(copy) NSString *token;
@property BOOL full;
@end
static SurfacePicture *active;
@implementation SurfacePicture
- (void)pictureTakerDidEnd:(IKPictureTaker *)picker returnCode:(NSInteger)code contextInfo:(void *)context {
    if (active != self) return;
    NSString *token = self.token;
    BOOL full = self.full;
    active = nil;
    if (code != NSModalResponseOK) { finish_request(token, success(@NO)); return; }
    NSImage *image = picker.outputImage;
    NSData *data = image.TIFFRepresentation;
    if (!data) { finish_request(token, failure(@"No image")); return; }
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0), ^{
        CGImageSourceRef src = CGImageSourceCreateWithData((__bridge CFDataRef)data, NULL);
        NSDictionary *options = @{(__bridge id)kCGImageSourceCreateThumbnailFromImageAlways:@YES,
            (__bridge id)kCGImageSourceThumbnailMaxPixelSize:@640, (__bridge id)kCGImageSourceCreateThumbnailWithTransform:@YES};
        CGImageRef frame = !src ? NULL : full ? CGImageSourceCreateImageAtIndex(src,0,NULL) :
            CGImageSourceCreateThumbnailAtIndex(src,0,(__bridge CFDictionaryRef)options);
        if (src) CFRelease(src);
        if (!frame) { finish_request(token, failure(@"Cannot decode image")); return; }
        NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithCGImage:frame];
        CGImageRelease(frame);
        NSData *jpeg = [rep representationUsingType:NSBitmapImageFileTypeJPEG properties:@{NSImageCompressionFactor:@0.9}];
        NSString *folder = [NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString];
        NSString *path = [folder stringByAppendingPathComponent:@"photo.jpg"];
        BOOL ok = jpeg.length && [NSFileManager.defaultManager createDirectoryAtPath:folder
            withIntermediateDirectories:NO attributes:@{NSFilePosixPermissions:@0700} error:NULL] &&
            [jpeg writeToFile:path atomically:YES];
        finish_request(token, ok ? success(path) : failure(@"Cannot store capture"));
    });
}
@end

static NSDictionary *dispatch(NSString *operation, NSDictionary *payload) {
    if ([operation isEqualToString:@"isAvailable"])
        return success(@([AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo] != nil));
    return submit(operation, payload, ^(NSString *token) {
        if (![operation isEqual:@"capture"]) { finish_request(token, failure(@"Unknown camera operation.")); return; }
        if (active) { finish_request(token, failure(@"busy")); return; }
        if (![NSBundle.mainBundle objectForInfoDictionaryKey:@"NSCameraUsageDescription"]) { finish_request(token, failure(@"Missing camera purpose")); return; }
        SurfacePicture *session = active = [SurfacePicture new];
        session.token = token;
        session.full = [payload[@"fullResolution"] boolValue];
        [AVCaptureDevice requestAccessForMediaType:AVMediaTypeVideo completionHandler:^(BOOL allowed) {
            dispatch_async(dispatch_get_main_queue(), ^{
                IKPictureTaker *picker = allowed ? IKPictureTaker.pictureTaker : nil;
                if (!picker || !NSApp.keyWindow) {
                    active = nil; finish_request(token, failure(@"Camera unavailable")); return;
                }
                [picker setValue:@NO forKey:IKPictureTakerAllowsFileChoosingKey];
                [picker setValue:@YES forKey:IKPictureTakerAllowsVideoCaptureKey];
                [picker setValue:@NO forKey:IKPictureTakerShowRecentPictureKey];
                [picker setValue:@NO forKey:IKPictureTakerUpdateRecentPictureKey];
                [picker beginPictureTakerSheetForWindow:NSApp.keyWindow withDelegate:session
                    didEndSelector:@selector(pictureTakerDidEnd:returnCode:contextInfo:) contextInfo:NULL];
            });
        }];
    });
}
