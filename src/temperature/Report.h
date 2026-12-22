#import <Foundation/Foundation.h>

typedef struct {
    int limit; // -1 if unavailable. Other missing sensors use NaN.
    double core, gpu, left, right, fan0, fan1, batt;
} Reading;
typedef struct {
    double elapsed;
    int segment;
    Reading reading;
} ThermalPoint;
NSString *temperatureReport(NSData *points, NSDate *start, double duration, BOOL gameExited, BOOL csvComplete);
