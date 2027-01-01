/**
* \file Mac-specific implementation of media.h
*/

#include <CoreFoundation/CoreFoundation.h>
#include <Foundation/Foundation.h>
#include <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

#include "../media.h"
#include "../utf8conv.h"

using namespace std;

extern "C" {
    CFStringRef UTTypeCopyPreferredTagWithClass(CFStringRef uti, CFStringRef tagClass) __attribute__((weak_import));
    CFStringRef UTTypeCreatePreferredIdentifierForTag(CFStringRef tagClass, CFStringRef tag,
                                                      CFStringRef conformingToUTI) __attribute__((weak_import));
}

static const stringT unknown_type = L"unknown";

stringT pws_os::GetMediaType(const stringT & sfilename)
{
    // The UTType class is available in macOS 11 and up.  The older UTType* functions are
    // deprecated and may be removed in the future.  This code is intended to compile
    // on 11+ but still execute on 10.14 for as long as that version can be targeted.
    // This assumes the frameworks CoreServices and UniformTypeIdentifiers are weak linked.
    if (@available(macOS 11.0, *)) {
        NSString *path = [NSString stringWithUTF8String:pws_os::tomb(sfilename).c_str()];
        if (path == nil)
            return unknown_type;

        NSString *fileExtension = [path pathExtension];
        if (fileExtension.length == 0)
            return unknown_type;

        UTType *type = [UTType typeWithFilenameExtension:fileExtension];
        NSString *mimeType = type.preferredMIMEType;
        if (mimeType != nil)
            return pws_os::towc([mimeType UTF8String]);

        return unknown_type;

    } else {

        // Convert stringT to CFStringRef
        CFStringRef filename = CFStringCreateWithCString(kCFAllocatorDefault, pws_os::tomb(sfilename).c_str(), kCFStringEncodingUTF8);
        if (filename == NULL)
            return unknown_type;

        // Extract the file extension
        CFRange range = CFStringFind(filename, CFSTR("."), kCFCompareBackwards);
        if (range.location == kCFNotFound) {
            CFRelease(filename);
            return unknown_type;
        }

        CFStringRef fileExtension = CFStringCreateWithSubstring(kCFAllocatorDefault, filename,
                                        CFRangeMake(range.location + 1, CFStringGetLength(filename) - range.location - 1));

        CFRelease(filename);
        if (fileExtension == NULL)
            return unknown_type;

        // Use weak imports so the legacy fallback works on older systems without
        // requiring the deprecated declarations from CoreServices headers.
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
        CFStringRef mime_type = NULL;
        // These two functions are flagged as deprecated as of Xcode 27
        if (UTTypeCreatePreferredIdentifierForTag != nullptr &&
            UTTypeCopyPreferredTagWithClass != nullptr) {

            // The following string constants are the deprecated symbols:
            // kUTTagClassFilenameExtension and kUTTagClassMIMEType
            // Determine uniform type identifier.
            CFStringRef uti = UTTypeCreatePreferredIdentifierForTag(CFSTR("public.filename-extension"), fileExtension, NULL);
            if (uti != NULL) {
                // Get mime type from UTI.
                mime_type = UTTypeCopyPreferredTagWithClass(uti, CFSTR("public.mime-type"));
                CFRelease(uti);
            }
        }
#pragma clang diagnostic pop

        CFRelease(fileExtension);
        if (mime_type == NULL)
            return unknown_type;

        // Convert mime_type to stringT
        CFIndex maxSize = CFStringGetMaximumSizeForEncoding(CFStringGetLength(mime_type), kCFStringEncodingUTF8) + 1;
        auto utf8str = new char[maxSize];
        auto success = CFStringGetCString(mime_type, utf8str, maxSize, kCFStringEncodingUTF8);
        CFRelease(mime_type);
        if (success == false) {
            delete[] utf8str;
            return unknown_type;
        }

        stringT retval = pws_os::towc(utf8str);
        delete[] utf8str;
        return retval;
    }
}
