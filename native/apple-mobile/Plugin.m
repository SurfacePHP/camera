#import "SurfaceApplePlugin.h"
#import <AVFoundation/AVFoundation.h>

@interface SurfaceCamera : NSObject <UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property(nonatomic, copy) SurfaceCompletion pending;
@property(nonatomic) BOOL full;
@end

@implementation SurfaceCamera
- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:^{ self.pending(@NO, nil); self.pending = nil; }];
}
- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
    UIImage *photo = info[UIImagePickerControllerOriginalImage];
    BOOL full = self.full;
    SurfaceCompletion finish = self.pending;
    [picker dismissViewControllerAnimated:YES completion:^{
        self.pending = nil;
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
            UIImage *image = photo;
            CGFloat longest = MAX(photo.size.width, photo.size.height);
            if (!full && longest > 1024) {
                CGSize size = CGSizeMake(photo.size.width * 1024 / longest, photo.size.height * 1024 / longest);
                UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
                format.scale = 1;
                image = [[[UIGraphicsImageRenderer alloc] initWithSize:size format:format]
                    imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
                        [photo drawInRect:(CGRect){CGPointZero, size}];
                    }];
            }
            NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:
                [NSUUID.UUID.UUIDString stringByAppendingPathExtension:@"jpg"]];
            NSError *error = nil;
            if (image && [UIImageJPEGRepresentation(image, 0.92) writeToFile:path options:NSDataWritingAtomic error:&error])
                finish(path, nil);
            else finish(nil, error.localizedDescription ?: @"Cannot save photo");
        });
    }];
}
@end

SURFACE_APPLE_PLUGIN(camera, ^(NSString *op, NSDictionary *args, SurfaceCompletion done) {
    static SurfaceCamera *camera;
    BOOL available = [UIImagePickerController isSourceTypeAvailable:UIImagePickerControllerSourceTypeCamera];
    if ([op isEqualToString:@"isAvailable"]) { done(@(available), nil); return; }
    if (![op isEqualToString:@"capture"] ||
        (args[@"fullResolution"] && ![args[@"fullResolution"] isKindOfClass:NSNumber.class])) {
        done(nil, @"Invalid camera request"); return;
    }
    if (!available || camera.pending || ![NSBundle.mainBundle objectForInfoDictionaryKey:@"NSCameraUsageDescription"]) {
        done(nil, @"Camera unavailable or busy"); return;
    }
    if (!camera) camera = [SurfaceCamera new];
    camera.pending = done;
    camera.full = [args[@"fullResolution"] boolValue];
    [AVCaptureDevice requestAccessForMediaType:AVMediaTypeVideo completionHandler:^(BOOL granted) {
        dispatch_async(dispatch_get_main_queue(), ^{
            UIViewController *host = surface_apple_presenter();
            if (!granted || !host) {
                camera.pending = nil;
                done(nil, granted ? @"No active window" : @"Camera access denied"); return;
            }
            UIImagePickerController *picker = [UIImagePickerController new];
            picker.sourceType = UIImagePickerControllerSourceTypeCamera;
            picker.modalPresentationStyle = UIModalPresentationFullScreen;
            picker.delegate = camera;
            [host presentViewController:picker animated:YES completion:nil];
        });
    }];
})
