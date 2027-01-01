#pragma once
#include "Bridge.h"
#include <string.h>

// Never read the user's clipboard or synthesize input during --smoke-test.
static bool testing;
static uint8_t pastes;
uint8_t cw_smoke_test(uint64_t session);
bool cw_smoke_visible(void);
uint8_t cw_smoke_pastes(void) { return pastes; }
uint8_t cw_smoke_paste(uint8_t count, bool original, const uint8_t *text, size_t length,
                       uint64_t htmlLength, uint64_t rtfLength);

static uint64_t testRead(uint8_t *buffer, size_t size) {
    static const char sample[] = "A,B\n1,2";
    if (size == sizeof(sample) - 1) memcpy(buffer, sample, size);
    return sizeof(sample) - 1;
}

static void testPaste(bool original, const uint8_t *text, size_t length, size_t html, size_t rtf) {
    pastes = cw_smoke_paste(pastes, original, text, length, html, rtf);
}
