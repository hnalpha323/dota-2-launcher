// Read-only menu bar logger for MacBookPro16,1. No fan writes, network, or interaction with the game.
#import <Cocoa/Cocoa.h>
#import <IOKit/IOKitLib.h>
#import <IOKit/pwr_mgt/IOPMLib.h>
#import <math.h>
#import <sys/stat.h>
#import <fcntl.h>
#import <unistd.h>
#import <string.h>
#import <sys/sysctl.h>
#import <sys/file.h>
#import <signal.h>
#import "Report.h"
static io_connect_t smc = 0;
static BOOL openSensors(void) {
    if (smc)
        return YES;
    io_service_t service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSMC"));
    if (!service)
        return NO;
    kern_return_t err = IOServiceOpen(service, mach_task_self(), 0, &smc);
    IOObjectRelease(service);
    if (err != KERN_SUCCESS)
        smc = 0;
    return smc != 0;
}
static void closeSensors(void) {
    if (smc)
        IOServiceClose(smc);
    smc = 0;
}
// Read the key description (9), then the value (5), using the Intel SMC ABI.
static double sensor(const char *key) {
    if (!smc)
        return NAN;
    uint8_t in[80] = {0}, out[80] = {0};
    for (int i = 0; i < 4; i++)
        in[i] = key[3 - i];
    for (int i = 0; i < 2; i++) {
        in[42] = i ? 5 : 9;
        size_t length = sizeof(out);
        kern_return_t kr = IOConnectCallStructMethod(smc, 2, in, sizeof(in), out, &length);
        if (kr != KERN_SUCCESS || length != 80 || out[40])
            return NAN;
        if (!i)
            memcpy(in + 28, out + 28, 12);
    }
    if (!memcmp(in + 32, " tlf", 4)) {
        float v;
        memcpy(&v, out + 48, 4);
        return isfinite(v) ? v : NAN;
    }
    uint16_t w = (out[48] << 8) | out[49];
    if (!memcmp(in + 32, "2epf", 4))
        return w / 4.;
    if (!memcmp(in + 32, "87ps", 4))
        return (int16_t)w / 256.;
    return NAN;
}

static Reading takeReading(void) {
    Reading r = {.limit = -1, .core = NAN, .batt = NAN};
    CFDictionaryRef d = NULL;
    if (IOPMCopyCPUPowerStatus(&d) == kIOReturnSuccess && d) {
        NSNumber *cap = [(__bridge NSDictionary *)d objectForKey:@"CPU_Speed_Limit"];
        if (cap && cap.intValue >= 0 && cap.intValue <= 100)
            r.limit = cap.intValue;
    }
    if (d)
        CFRelease(d);
    openSensors();
    char k[] = "TC1C";
    for (int i = 1; i <= 6; i++) {
        k[2] = '0' + i;
        double t = sensor(k);
        if (t > 0 && t < 125)
            r.core = fmax(t, r.core);
    }
    char b[] = "TB0T";
    for (int i = 0; i < 3; i++) {
        b[2] = '0' + i;
        double t = sensor(b);
        if (t > 0 && t < 100)
            r.batt = fmax(t, r.batt);
    }
    r.gpu = sensor("TGDD");
    r.left = sensor("TTLD");
    r.right = sensor("TTRD");
    r.fan0 = sensor("F0Ac");
    r.fan1 = sensor("F1Ac");
    if (isnan(r.core) && isnan(r.fan0))
        closeSensors();
    return r;
}
typedef struct {
    int samples, valid, limited, streak, minLimit;
    double total, peak;
    BOOL sawFull, confirmed, startedLimited;
    int firstSample, firstLimit;
    double firstCore, firstGPU;
} Session;
static Session begin(void) { return (Session){.minLimit = 101, .peak = NAN}; }
static void observe(Session *s, Reading r) {
    s->samples++;
    s->peak = fmax(s->peak, r.core);
    if (r.limit < 0) {
        s->streak = 0;
        return;
    }
    s->valid++;
    s->total += r.limit;
    s->minLimit = MIN(s->minLimit, r.limit);
    if (r.limit == 100) {
        s->sawFull = YES;
        s->streak = 0;
        return;
    }
    s->limited++;
    if (s->confirmed)
        return;
    if (!s->streak) {
        s->startedLimited = !s->sawFull;
        s->firstSample = s->samples;
        s->firstLimit = r.limit;
        s->firstCore = r.core;
        s->firstGPU = r.gpu;
    }
    if (++s->streak >= 3)
        s->confirmed = YES;
}
static NSString *value(double v, NSString *unit) {
    return isfinite(v) ? [NSString stringWithFormat:@"%.0f%@", v, unit] : @"—";
}
static NSString *temp(double t) { return value(t, @"°C"); }
static NSString *limitText(int v) { return v < 0 ? @"—" : [NSString stringWithFormat:@"%d%%", v]; }
static void writeRow(FILE *f, int segment, Session log, Reading r) {
    if (!f)
        return;
    time_t now = time(NULL);
    struct tm t;
    localtime_r(&now, &t);
    char date[48] = {0};
    strftime(date, sizeof date, "%Y-%m-%dT%H:%M:%S%z", &t);
    fprintf(f, "%s,%d,%d,", date, segment, log.samples);
    if (r.limit >= 0)
        fprintf(f, "%d", r.limit);
    double values[] = {r.core, r.gpu, r.left, r.right, r.batt, r.fan0, r.fan1};
    for (int n = 0; n < 7; n++) {
        fputc(',', f);
        if (isfinite(values[n]))
            fprintf(f, "%.1f", values[n]);
    }
    fputc('\n', f);
    fflush(f);
}
static const char *header =
    "local_time,segment,sample,macOS_CPU_speed_limit_pct,hottest_CPU_core_C,Radeon_C,Thunderbolt_left_C,Thunderbolt_right_C,warmest_battery_sensor_C,fan_0_rpm,fan_1_rpm";
// Query only processes belonging to this user. Match the game executable exactly.
// The identity includes the start time so a reused PID cannot extend a recording.
typedef struct {
    pid_t pid;
    struct timeval start;
} Game;
static Game gameProcess(pid_t pid) {
    int mib[] = {CTL_KERN, KERN_PROC, pid ? KERN_PROC_PID : KERN_PROC_UID, pid ? pid : (int)getuid()};
    size_t size = sizeof(struct kinfo_proc);
    Game result = {0};
    if (!pid) {
        if (sysctl(mib, 4, NULL, &size, NULL, 0))
            return result;
        size += 32 * sizeof(struct kinfo_proc);
    }
    struct kinfo_proc *ps = malloc(size);
    if (!ps)
        return result;
    if (!sysctl(mib, 4, ps, &size, NULL, 0)) {
        for (size_t i = 0; i < size / sizeof(*ps); i++) {
            struct extern_proc p = ps[i].kp_proc;
            if (p.p_stat != SZOMB && !strcmp(p.p_comm, "dota2")) {
                result = (Game){p.p_pid, p.p_starttime};
                break;
            }
        }
    }
    free(ps);
    return result;
}
static BOOL stillPlaying(Game g) {
    Game now = gameProcess(g.pid);
    return g.pid && now.pid == g.pid && timercmp(&g.start, &now.start, ==);
}

@interface Monitor : NSObject <NSApplicationDelegate, NSMenuDelegate> {
    NSStatusItem *item;
    NSMenu *menu;
    NSURL *url;
    FILE *file;
    Reading current;
    Session stats;
    int segment;
    NSTimer *timer;
    NSMutableData *points;
    Game game;
    NSDate *start;
    double startUptime;
    BOOL finished;
    dispatch_source_t exitEvent;
    id activity;
}
@property(nonatomic, copy) NSString *folder;
@property(nonatomic) Game target;
@property(nonatomic) int status;
@property(nonatomic, copy) NSString *lockPath;
@end
@implementation Monitor
- (void)applicationDidFinishLaunching:(NSNotification *)n {
    game = self.target;
    if (!stillPlaying(game)) {
        [NSApp terminate:nil];
        return;
    }
    points = [NSMutableData data];
    start = [NSDate date];
    startUptime = NSProcessInfo.processInfo.systemUptime;
    activity = [NSProcessInfo.processInfo beginActivityWithOptions:NSActivityUserInitiatedAllowingIdleSystemSleep
                                                            reason:@"Record Dota temperatures every three seconds"];
    NSDateFormatter *date = [NSDateFormatter new];
    date.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
    date.dateFormat = @"yyyy-MM-dd-HHmmss";
    NSString *name = [NSString stringWithFormat:@"Dota-%@-%d.csv", [date stringFromDate:start], getpid()];
    url = [NSURL fileURLWithPath:[self.folder stringByAppendingPathComponent:name]];
    int fd = open(url.fileSystemRepresentation, O_CREAT | O_EXCL | O_WRONLY, 0600);
    if (fd >= 0) {
        file = fdopen(fd, "w");
        if (!file)
            close(fd);
    }
    if (file)
        fprintf(file, "%s\n", header);
    item = [[NSStatusBar systemStatusBar] statusItemWithLength:NSVariableStatusItemLength];
    item.button.font = [NSFont monospacedDigitSystemFontOfSize:13 weight:NSFontWeightRegular];
    menu = [NSMenu new];
    menu.delegate = self;
    item.menu = menu;
    exitEvent =
        dispatch_source_create(DISPATCH_SOURCE_TYPE_PROC, game.pid, DISPATCH_PROC_EXIT, dispatch_get_main_queue());
    if (exitEvent) {
        __weak Monitor *weakSelf = self;
        dispatch_source_set_event_handler(exitEvent, ^{
            [weakSelf finishGame];
        });
        dispatch_resume(exitEvent);
    }
    segment = 1;
    stats = begin();
    [self tick:nil];
    timer = [NSTimer timerWithTimeInterval:3 target:self selector:@selector(tick:) userInfo:nil repeats:YES];
    timer.tolerance = 0.2;
    [[NSRunLoop mainRunLoop] addTimer:timer forMode:NSRunLoopCommonModes];
}
- (void)tick:(NSTimer *)t {
    if (finished)
        return;
    if (game.pid && !stillPlaying(game)) {
        [self finishGame];
        return;
    }
    double elapsed = NSProcessInfo.processInfo.systemUptime - startUptime;
    if (points.length &&
        elapsed - ((const ThermalPoint *)points.bytes)[points.length / sizeof(ThermalPoint) - 1].elapsed > 7)
        stats.streak = 0;
    current = takeReading();
    observe(&stats, current);
    ThermalPoint point = {elapsed, segment, current};
    [points appendBytes:&point length:sizeof(point)];
    writeRow(file, segment, stats, current);
    if (file && ferror(file)) {
        fclose(file);
        file = NULL;
    }
    NSString *speed = limitText(current.limit);
    item.button.title = [NSString stringWithFormat:@"%@  %@", temp(current.core), speed];
    item.button.toolTip =
        [NSString stringWithFormat:@"Hottest CPU core %@   •   macOS speed limit %@", temp(current.core), speed];
}
- (void)action:(NSString *)title perform:(SEL)selector {
    NSMenuItem *button = [menu addItemWithTitle:title action:selector keyEquivalent:@""];
    button.target = self;
}
- (void)label:(NSString *)text {
    NSMenuItem *line = [menu addItemWithTitle:text action:nil keyEquivalent:@""];
    line.attributedTitle = [[NSAttributedString alloc] initWithString:text
                                                           attributes:@{
                                                               NSForegroundColorAttributeName : NSColor.labelColor,
                                                               NSFontAttributeName : [NSFont systemFontOfSize:13]
                                                           }];
}
- (void)menuNeedsUpdate:(NSMenu *)m {
    [menu removeAllItems];
    [menu addItemWithTitle:@"Dota Temp Monitor   •   Last reading" action:nil keyEquivalent:@""];
    [self label:[NSString
                    stringWithFormat:@"Hottest CPU core   %@     Radeon   %@", temp(current.core), temp(current.gpu)]];
    [self label:[NSString stringWithFormat:@"CPU speed limit   %@     100%% means no reported cap",
                                           limitText(current.limit)]];
    [self label:[NSString stringWithFormat:@"Thunderbolt   L %@    R %@", temp(current.left), temp(current.right)]];
    [self label:[NSString stringWithFormat:@"Battery   %@     Fans   %@ / %@ rpm", temp(current.batt),
                                           value(current.fan0, @""), value(current.fan1, @"")]];
    [menu addItem:NSMenuItem.separatorItem];
    [menu addItemWithTitle:[NSString stringWithFormat:@"Segment %d   •   %d %@", segment, stats.samples,
                                                      stats.samples == 1 ? @"reading" : @"readings"]
                    action:nil
             keyEquivalent:@""];
    [self label:[NSString stringWithFormat:@"Peak core   %@     Lowest limit   %@", temp(stats.peak),
                                           limitText(stats.valid ? stats.minLimit : -1)]];
    if (stats.valid)
        [self label:[NSString stringWithFormat:@"Average limit   %.0f%%     Limited readings   %d / %d",
                                               stats.total / stats.valid, stats.limited, stats.valid]];
    if (stats.confirmed && stats.startedLimited)
        [self label:@"Limit present at start. Start a new segment at 100%."];
    else if (stats.confirmed)
        [self label:[NSString stringWithFormat:@"First sustained limit   #%d    %@    CPU %@    GPU %@",
                                               stats.firstSample, limitText(stats.firstLimit), temp(stats.firstCore),
                                               temp(stats.firstGPU)]];
    else
        [self label:@"Watching for 3 consecutive readings below 100%"];
    [menu addItem:NSMenuItem.separatorItem];
    [self action:@"Start New Segment" perform:@selector(reset:)];
    if (file)
        [self action:@"Show CSV in Finder" perform:@selector(reveal:)];
    else
        [self label:@"Unable to save the CSV. Check available disk space."];
    [self action:@"Finish Report Now" perform:@selector(quit:)];
}
- (void)reset:(id)sender {
    segment++;
    stats = begin();
    [self tick:nil];
}
- (BOOL)testMenu {
    menu = [NSMenu new];
    file = tmpfile();
    if (!file)
        return NO;
    stats = begin();
    segment = 1;
    startUptime = NSProcessInfo.processInfo.systemUptime;
    [self tick:nil];
    [self menuNeedsUpdate:menu];
    for (NSMenuItem *row in menu.itemArray)
        if (!row.isSeparatorItem)
            puts(row.title.UTF8String);
    BOOL ok = ([menu itemWithTitle:@"Start New Segment"] && [menu itemWithTitle:@"Show CSV in Finder"] &&
               [menu itemWithTitle:@"Finish Report Now"]);
    [self reset:nil];
    [self menuNeedsUpdate:menu];
    ok = ok && segment == 2 && stats.samples == 1;
    rewind(file);
    char buf[512];
    int lines = 0;
    while (fgets(buf, sizeof(buf), file)) {
        lines++;
        fputs(buf, stdout);
    }
    fclose(file);
    file = NULL;
    closeSensors();
    return ok && lines == 2;
}
- (void)reveal:(id)sender {
    [[NSWorkspace sharedWorkspace] activateFileViewerSelectingURLs:@[ url ]];
}
- (void)quit:(id)sender {
    [NSApp terminate:sender];
}
// The HTML is written once. The CSV is independently flushed on every sample.
- (void)finish:(BOOL)gameExited {
    if (finished)
        return;
    finished = YES;
    [timer invalidate];
    if (exitEvent)
        dispatch_source_cancel(exitEvent);
    if (activity)
        [NSProcessInfo.processInfo endActivity:activity];
    closeSensors();
    BOOL csvComplete = file && fclose(file) == 0;
    file = NULL;
    if (!points.length)
        return;
    NSString *html =
        temperatureReport(points, start, NSProcessInfo.processInfo.systemUptime - startUptime, gameExited, csvComplete);
    NSURL *report = [[url URLByDeletingPathExtension] URLByAppendingPathExtension:@"html"];
    if (![html writeToURL:report atomically:YES encoding:NSUTF8StringEncoding error:nil])
        self.status = 74;
    else if (!csvComplete)
        self.status = 73;
}
- (void)finishGame {
    [self finish:YES];
    [NSApp terminate:nil];
}
- (void)applicationWillTerminate:(NSNotification *)n {
    [self finish:NO];
    if (self.lockPath)
        unlink(self.lockPath.fileSystemRepresentation);
    if (self.status)
        exit(self.status);
}
@end

static int testReport(void) {
    Session s = begin();
    NSMutableData *points = [NSMutableData data];
    int limits[] = {100, 92, 100, 99, 98, -1, 88, 85, 81, 100, 30};
    for (int i = 0; i < 11; i++) {
        ThermalPoint p = {i * 3., i < 9 ? 1 : 2, {.limit = limits[i], .core = 50 + i, .gpu = NAN}};
        observe(&s, p.reading);
        [points appendBytes:&p length:sizeof(p)];
    }
    if (!s.confirmed || s.firstSample != 7 || s.firstLimit != 88 || s.startedLimited || s.firstCore != 56 ||
        s.valid != 10 || s.limited != 7)
        return 2;
    NSString *html = temperatureReport(points, [NSDate date], 33, YES, YES);
    if (![html containsString:@"First sustained limit at 0:00:18"] || ![html containsString:@"7 of 10 below"] ||
        ![html containsString:@"<td>2</td>"] || [html containsString:@"NaN"] || [html containsString:@"<script"])
        return 3;
    s = begin();
    points.length = 0;
    for (int i = 0; i < 3; i++) {
        ThermalPoint p = {i * 3., 1, {.limit = 28, .core = 64, .gpu = 67}};
        observe(&s, p.reading);
        [points appendBytes:&p length:sizeof(p)];
    }
    html = temperatureReport(points, [NSDate date], 7, NO, YES);
    if (!s.confirmed || !s.startedLimited || ![html containsString:@"Limited from the first"] ||
        ![html containsString:@"before Dota quit"])
        return 4;
    ThermalPoint gap = {15., 1, {.limit = -1, .core = NAN, .gpu = NAN}};
    html = temperatureReport([NSData dataWithBytes:&gap length:sizeof(gap)], [NSDate date], 15, YES, NO);
    if (![html containsString:@"speed limit was unavailable"] || ![html containsString:@"could not be saved"])
        return 5;
    puts("ok   temperature reports, segments, missing sensors, early finish and sustained speed limits");
    return 0;
}

int main(int argc, const char **argv) {
    @autoreleasepool {
        if (argc == 2 && !strcmp(argv[1], "--test"))
            return testReport();
        if (argc == 2 && !strcmp(argv[1], "--check-menu")) {
            [NSApplication sharedApplication];
            return [[Monitor new] testMenu] ? 0 : 5;
        }
        if (argc != 3 || (strcmp(argv[1], "--watch") && strcmp(argv[1], "--wait")))
            return 64;
        // Quiet startup and Steam launch-option hand-off have no persistent watcher.
        // If Steam cancels, leave without opening a UI or creating a report.
        Game game = gameProcess(0);
        if (!strcmp(argv[1], "--wait")) {
            double deadline = NSProcessInfo.processInfo.systemUptime + 180;
            while (!game.pid && NSProcessInfo.processInfo.systemUptime < deadline) {
                sleep(1);
                game = gameProcess(0);
            }
        }
        if (!game.pid)
            return 0;
        umask(0077);
        NSString *folder = [NSString stringWithUTF8String:argv[2]];
        if (!folder || ![[NSFileManager defaultManager] createDirectoryAtPath:folder
                                                  withIntermediateDirectories:YES
                                                                   attributes:@{
                                                                       NSFilePosixPermissions : @0700
                                                                   }
                                                                        error:nil])
            return 73;
        // Reopening the launcher in the middle of a game must not duplicate the session.
        NSString *lockPath =
            [folder stringByAppendingPathComponent:[NSString stringWithFormat:@".monitor-%d", game.pid]];
        int lock = open(lockPath.fileSystemRepresentation, O_CREAT | O_RDWR | O_NOFOLLOW | O_CLOEXEC, 0600);
        if (lock < 0)
            return 73;
        if (flock(lock, LOCK_EX | LOCK_NB))
            return errno == EWOULDBLOCK ? 0 : 73;
        NSApplication *app = [NSApplication sharedApplication];
        [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
        __attribute__((objc_precise_lifetime)) Monitor *monitor = [Monitor new];
        monitor.folder = folder;
        monitor.target = game;
        monitor.lockPath = lockPath;
        app.delegate = monitor;
        [app run];
        unlink(lockPath.fileSystemRepresentation);
        close(lock);
        return monitor.status;
    }
}
