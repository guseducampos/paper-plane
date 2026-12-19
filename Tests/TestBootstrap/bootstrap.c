#include <stdio.h>
#include <stdlib.h>
#include "TestBootstrap.h"

static const long typedChainLimitForTests = 1000000000;

long testTypedChainLimit(void) {
    return typedChainLimitForTests;
}

__attribute__((constructor)) static void liftTypedChainLimitForTests(void) {
    char limit[32];
    snprintf(limit, sizeof limit, "%ld", typedChainLimitForTests);
    setenv("PAPER_PLANE_TYPED_CHAIN_LIMIT", limit, 0);
}
