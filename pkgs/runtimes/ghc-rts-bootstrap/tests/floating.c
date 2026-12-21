/* Exercise actual installed StgPrimFloat.o through its published GHC headers.
 * No substitute base closures, RTS startup or linker stubs are supplied. */
#include "Rts.h"
#include <float.h>
#include <math.h>
#include <stdio.h>
#include <string.h>

#define CHECK(condition) do { \
    if (!(condition)) { \
        fprintf(stderr, "RTS floating check failed at line %d\n", __LINE__); \
        return 1; \
    } \
} while (0)

int main(void)
{
    mp_limb_t limbs[2] = { 0, 0 };
    MP_INT mantissa;
    I_ exponent;
    double doubles[7];
    float floats[7];
    unsigned int i;

    CHECK(sizeof(StgWord) == 8 && sizeof(mp_limb_t) == 8);
    CHECK(strcmp(gmp_version, "6.1.2") == 0);
    CHECK(__int_encodeDouble(3, 4) == 48.0);
    CHECK(__int_encodeDouble(-3, 4) == -48.0);
    CHECK(__int_encodeDouble(0, 1000) == 0.0);
    CHECK(__int_encodeFloat(3, 4) == 48.0f);
    CHECK(__int_encodeFloat(-3, 4) == -48.0f);
    CHECK(__int_encodeFloat(0, 100) == 0.0f);
    limbs[0] = 3;
    CHECK(__encodeDouble(1, (StgByteArray)limbs, 4) == 48.0);
    CHECK(__encodeDouble(-1, (StgByteArray)limbs, 4) == -48.0);
    CHECK(__encodeFloat(1, (StgByteArray)limbs, 4) == 48.0f);
    CHECK(__encodeFloat(-1, (StgByteArray)limbs, 4) == -48.0f);

    doubles[0] = 0.0; doubles[1] = 1.5; doubles[2] = -1.5;
    doubles[3] = ldexp(1.0, DBL_MIN_EXP - DBL_MANT_DIG);
    doubles[4] = -doubles[3]; doubles[5] = DBL_MIN; doubles[6] = DBL_MAX;
    floats[0] = 0.0f; floats[1] = 1.5f; floats[2] = -1.5f;
    floats[3] = (float)ldexp(1.0, FLT_MIN_EXP - FLT_MANT_DIG);
    floats[4] = -floats[3]; floats[5] = FLT_MIN; floats[6] = FLT_MAX;
    CHECK(doubles[3] != 0.0 && floats[3] != 0.0f);
    for (i = 0; i < 7; i++) {
        mantissa._mp_alloc = 2; mantissa._mp_size = 0; mantissa._mp_d = limbs;
        __decodeDouble(&mantissa, &exponent, doubles[i]);
        CHECK(__encodeDouble(mantissa._mp_size, (StgByteArray)limbs, exponent) == doubles[i]);
        mantissa._mp_alloc = 2; mantissa._mp_size = 0; mantissa._mp_d = limbs;
        __decodeFloat(&mantissa, &exponent, floats[i]);
        CHECK(__encodeFloat(mantissa._mp_size, (StgByteArray)limbs, exponent) == floats[i]);
    }
    CHECK(isDoubleDenormalized(doubles[3]));
    CHECK(isFloatDenormalized(floats[3]));
    CHECK(!isDoubleDenormalized(1.5) && !isFloatDenormalized(1.5f));
    CHECK(isDoubleNegativeZero(-0.0) && !isDoubleNegativeZero(0.0));
    CHECK(isFloatNegativeZero(-0.0f) && !isFloatNegativeZero(0.0f));
    CHECK(isDoubleInfinite(HUGE_VAL) && isFloatInfinite((float)HUGE_VAL));
    CHECK(!isDoubleInfinite(1.5) && !isFloatInfinite(1.5f));
    CHECK(isDoubleNaN(nan("")) && isFloatNaN((float)nan("")));
    CHECK(!isDoubleNaN(1.5) && !isFloatNaN(1.5f));
    puts("ghc-rts-floating-ok");
    return 0;
}
