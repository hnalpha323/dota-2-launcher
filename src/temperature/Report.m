// Static local report. All chart inputs are numeric. No external resources or JavaScript.
#import "Report.h"
#import <math.h>

static NSString *clockLabel(double seconds) {
    long t = (long)MAX(0, seconds);
    return [NSString stringWithFormat:@"%ld:%02ld:%02ld", t / 3600, t / 60 % 60, t % 60];
}
static NSString *number(double n, NSString *unit) {
    return isfinite(n) ? [NSString stringWithFormat:@"%.0f%@", n, unit] : @"—";
}
static NSString *card(NSString *caption, NSString *metric, NSString *detail) {
    return [NSString stringWithFormat:@"<div><small>%@</small><b>%@</b>%@</div>", caption, metric, detail];
}
typedef struct {
    int valid, limited, streak, minimum;
    double sum, core, gpu, left, right, fan0, fan1, battery;
    const ThermalPoint *first, *candidate;
} Metrics;
static Metrics measure(const ThermalPoint *p, NSUInteger count) {
    Metrics m = {
        .minimum = 101, .core = NAN, .gpu = NAN, .left = NAN, .right = NAN, .fan0 = NAN, .fan1 = NAN, .battery = NAN};
    for (NSUInteger i = 0; i < count; i++) {
        Reading r = p[i].reading;
        m.core = fmax(m.core, r.core);
        m.gpu = fmax(m.gpu, r.gpu);
        m.left = fmax(m.left, r.left);
        m.right = fmax(m.right, r.right);
        m.fan0 = fmax(m.fan0, r.fan0);
        m.fan1 = fmax(m.fan1, r.fan1);
        m.battery = fmax(m.battery, r.batt);
        if (i && p[i].elapsed - p[i - 1].elapsed > 7)
            m.streak = 0;
        if (r.limit < 0) {
            m.streak = 0;
            continue;
        }
        m.valid++;
        m.minimum = MIN(m.minimum, r.limit);
        m.sum += r.limit;
        if (r.limit == 100) {
            m.streak = 0;
            continue;
        }
        m.limited++;
        if (m.streak++ == 0)
            m.candidate = p + i;
        if (m.streak == 3 && !m.first)
            m.first = m.candidate;
    }
    return m;
}

static NSString *chart(const ThermalPoint *p, NSUInteger count, double duration, BOOL limits) {
    double ceiling = limits ? 100.0 : 110.0;
    NSMutableString *s =
        [NSMutableString stringWithString:@"<svg viewBox='0 0 800 205' xmlns='http://www.w3.org/2000/svg' role='img' "];
    [s appendFormat:@"aria-label='%@'>",
                    limits ? @"CPU speed limit by elapsed time" : @"CPU and Radeon temperatures by elapsed time"];
    for (int n = 0; n <= 4; n++) {
        double y = 15 + 40 * n;
        [s appendFormat:
                @"<path d='M45 %.1fh740' stroke='#dfe6eb'/><text x='37' y='%.1f' text-anchor='end'>%.0f%@</text>", y,
                y + 4, (4 - n) * ceiling / 4, limits ? @"%" : @"°"];
    }
    for (int n = 0; n <= 4; n++) {
        [s appendFormat:@"<text x='%d' y='198' text-anchor='%@'>%@</text>", 45 + 185 * n,
                        n == 0   ? @"start"
                        : n == 4 ? @"end"
                                 : @"middle",
                        clockLabel(duration * n / 4)];
    }
    for (int line = 0; line < (limits ? 1 : 2); line++) {
        BOOL move = YES;
        NSMutableString *path = [NSMutableString string];
        for (NSUInteger i = 0; i < count; i++) {
            Reading r = p[i].reading;
            double v = limits ? r.limit : (line ? r.gpu : r.core);
            if (!isfinite(v) || v < 0) {
                move = YES;
                continue;
            }
            if (i && p[i].elapsed - p[i - 1].elapsed > 7)
                move = YES;
            double x = 45 + 740 * p[i].elapsed / MAX(1, duration), y = 175 - 160 * MIN(ceiling, v) / ceiling;
            [path appendFormat:@"%@%.1f %.1f", move ? @"M" : @"L", x, y];
            if (move)
                [path appendString:@"h0.01"];
            move = NO;
        }
        [s appendFormat:@"<path fill='none' stroke='%@' stroke-width='2.4' stroke-linecap='round' d='%@'/>",
                        limits ? @"#106e63" : (line ? @"#b44a18" : @"#265ccc"), path];
    }
    [s appendString:@"</svg>"];
    return s;
}

NSString *temperatureReport(NSData *points, NSDate *start, double duration, BOOL gameExited, BOOL csvComplete) {
    const ThermalPoint *p = points.bytes;
    NSUInteger count = points.length / sizeof(ThermalPoint);
    Metrics m = measure(p, count);
    NSDateFormatter *fmt = [NSDateFormatter new];
    fmt.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
    fmt.dateFormat = @"MMM d, yyyy  ·  HH:mm:ss z";
    NSMutableString *out = [NSMutableString
        stringWithString:
            @"<!doctype html><html lang='en'><meta charset='utf-8'><meta name='viewport' content='width=device-width,initial-scale=1'>"
             "<title>Dota 2 · Temperature report</title><style>"
             "*{box-sizing:border-box}body{margin:0;background:#f3f6f8;color:#142638;font:15px/1.5 -apple-system,BlinkMacSystemFont,sans-serif}"
             "main{margin:auto;max-width:990px;padding:32px 22px}header,section,.grid div{border-radius:14px;padding:22px;background:white;border:1px solid #dce4eb}"
             "header{background:#102638;color:#eef5ff;border:0}header small{color:#7be1cd;letter-spacing:.14em}"
             "h1{font-size:31px;letter-spacing:-.8px;margin:6px 0}h2{font-size:18px;margin:0 0 5px}"
             ".grid{display:grid;grid-template-columns:repeat(4,1fr);gap:12px;margin:16px 0}.grid div{padding:16px;color:#52667a;font-size:13px}"
             "small{font-size:11px;text-transform:uppercase;font-weight:650;letter-spacing:.05em}b{display:block;color:#152c41;font-size:29px;margin:2px 0}"
             "section{margin-top:14px;break-inside:avoid}p{color:#52667a;margin:4px 0 10px}svg{width:100%;display:block}text{fill:#516678;font:12px -apple-system,sans-serif}"
             "table{border-collapse:collapse;width:100%;font-variant-numeric:tabular-nums}th,td{font-size:13px;border-bottom:1px solid #dce4eb;text-align:right;padding:7px 3px}th:first-child,td:first-child{text-align:left}"
             "@media(max-width:720px){.grid{grid-template-columns:repeat(2,1fr)}section{padding:13px}main{padding:12px}}"
             "@media print{body{background:white}main{padding:0}header,header small{background:white;color:#142638}svg{max-height:170px}}</style>"
             "<main><header><small>DOTA 2 LAUNCHER INTEL</small><h1>Temperature report</h1>"];
    [out appendFormat:@"%@ &nbsp; • &nbsp; %@ recorded &nbsp; • &nbsp; %lu samples</header>",
                      [fmt stringFromDate:start], clockLabel(duration), (unsigned long)count];
    if (!gameExited)
        [out appendString:
                 @"<p>Recording ended before Dota quit. This report covers the recorded part of the session.</p>"];
    if (!csvComplete)
        [out appendString:@"<p>The raw CSV could not be saved completely.</p>"];
    [out appendString:@"<div class='grid'>"];
    [out appendString:card(@"Lowest CPU limit", m.valid ? number(m.minimum, @"%") : @"—",
                           m.valid ? [number(m.sum / m.valid, @"%") stringByAppendingString:@" average"]
                                   : @"Unavailable")];
    [out appendString:card(@"Limited readings", m.valid ? number(100. * m.limited / m.valid, @"%") : @"—",
                           [NSString stringWithFormat:@"%d of %d below 100%%", m.limited, m.valid])];
    [out appendString:card(@"Peak CPU", number(m.core, @"°C"), @"Hottest core")];
    [out appendString:card(@"Peak GPU", number(m.gpu, @"°C"), @"Radeon")];
    [out
        appendString:
            @"</div><section><h2>CPU speed limit</h2><p>100% means macOS reported no speed cap. This measures the allowed speed, not CPU usage.</p>"];
    if (m.first) {
        const ThermalPoint *f = m.first;
        [out
            appendFormat:
                @"<p><strong>%@</strong> &nbsp; %@ limit · CPU %@ · Radeon %@. Three consecutive readings were below 100%%. These temperatures do not identify the trigger.</p>",
                f == p ? @"Limited from the first reading."
                       : [@"First sustained limit at " stringByAppendingString:clockLabel(f->elapsed)],
                number(f->reading.limit, @"%"), number(f->reading.core, @"°C"), number(f->reading.gpu, @"°C")];
    } else
        [out appendString:m.valid ? @"<p>No run of three consecutive limited readings was captured.</p>"
                                  : @"<p>The CPU speed limit was unavailable.</p>"];
    [out appendString:chart(p, count, duration, YES)];
    [out
        appendString:
            @"</section><section><h2>Temperature</h2><p><strong style='color:#265ccc'>● Hottest CPU core</strong> &nbsp; <strong style='color:#b44a18'>● Radeon</strong> &nbsp; · &nbsp; Elapsed time</p>"];
    [out appendString:chart(p, count, duration, NO)];
    [out
        appendString:
            @"</section><section><h2>Comparison segments</h2><table><thead><tr><th>Segment</th><th>Start</th><th>Avg limit</th><th>Low limit</th><th>Peak CPU</th><th>Peak GPU</th></tr></thead><tbody>"];
    for (NSUInteger i = 0, j; i < count; i = j) {
        for (j = i + 1; j < count && p[j].segment == p[i].segment; j++) {
        }
        Metrics q = measure(p + i, j - i);
        [out appendFormat:@"<tr><td>%d</td><td>%@</td><td>%@</td><td>%@</td><td>%@</td><td>%@</td></tr>", p[i].segment,
                          clockLabel(p[i].elapsed), q.valid ? number(q.sum / q.valid, @"%") : @"—",
                          q.valid ? number(q.minimum, @"%") : @"—", number(q.core, @"°C"), number(q.gpu, @"°C")];
    }
    [out
        appendFormat:
            @"</tbody></table></section><section><h2>Other peak readings</h2><p>Thunderbolt left %@ · Right %@ · Battery %@ · Fans %@ / %@ RPM</p>",
            number(m.left, @"°C"), number(m.right, @"°C"), number(m.battery, @"°C"), number(m.fan0, @""),
            number(m.fan1, @"")];
    [out
        appendString:
            @"<p>Sampled about every three seconds. Gaps and dashes indicate missing readings. The CSV beside this report contains the raw data.</p></section></main></html>"];
    return out;
}
