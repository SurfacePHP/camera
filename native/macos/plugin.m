#import <AVFoundation/AVFoundation.h>
#define PLUGIN_ID "camera"
#include "abi.h"

static NSDictionary *dispatch(NSString *operation, NSDictionary *payload) {
    if ([operation isEqualToString:@"isAvailable"])
        return success(@([AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo] != nil));
    if ([operation isEqualToString:@"capture"])
        return failure(@"Camera capture requires asynchronous host integration on macOS.");
    return failure(@"Unknown camera operation.");
}
