#import <Foundation/Foundation.h>

// Must be called on the same serial queue as the scorer. Never runs UI work.
NSString *FlashCardsPronunciationTarget(NSString *text, NSString *language, NSError **error);
