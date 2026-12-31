#pragma once
#include "Bridge.h"
#include <string.h>

// Never read the user's clipboard or synthesize input during --smoke-test.
static bool testing, visible;
static int pastes;
static const char sample[] = "A,B\n1,2";
static uint64_t testRead(uint8_t *buffer, size_t size) {
    if (size == sizeof(sample) - 1) memcpy(buffer, sample, size);
    return sizeof(sample) - 1;
}

static void testPaste(bool original, const uint8_t *bytes, size_t length) {
    const char *table =
#ifdef _WIN32
        "A\tB\r\n1\t2";
#else
        "A\tB\n1\t2";
#endif
    if ((pastes == 0 && original) ||
        (pastes == 1 && !original && length == strlen(table) && !memcmp(bytes, table, length))) {
        pastes++;
    } else {
        pastes = -100;
    }
}

static int smokeTest(uint64_t s) {
    CWRect r = cw_screen();
    double x = r.x + r.width / 2, y = r.y + r.height / 2;
    if (r.width < 360 || r.height < 500) return 2;
    if (!cw_event(s, CWPress, 0, x, y)) return 3;
    cw_event(s, CWRelease, 60, x, y);
    if (pastes != 1 || visible) return 4;
    cw_event(s, CWPress, 100, x, y);
    cw_event(s, CWTick, 410, x, y);
    if (!visible) return 5;
    cw_event(s, CWTick, 425, x, y + 92);
    cw_event(s, CWRelease, 440, x, y + 92);
    if (pastes != 2 || visible) return 6;
    cw_event(s, CWPress, 500, x, y);
    cw_event(s, CWTick, 820, x, y);
    cw_event(s, CWRelease, 835, x, y);
    cw_event(s, CWPress, 900, x, y);
    cw_event(s, CWTick, 1210, x, y);
    cw_event(s, CWEscape, 1240, x, y + 92);
    cw_event(s, CWRelease, 1260, x, y + 92);
    if (pastes != 2 || visible) return 7;
    cw_action(s, 1, 0);
    return cw_event(s, CWPress, 1300, x, y) ? 8 : 0;
}
