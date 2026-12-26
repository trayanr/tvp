#include <stdio.h>
#include <sodium.h>

int main(void) {
    if (crypto_pqsign_mldsa44_bytes() != crypto_pqsign_mldsa44_BYTES) {
        fputs("ML-DSA-44 size differs from the installed header\n", stderr);
        return 1;
    }
    if (crypto_pqsign_slhdsa_sha2128s_bytes() != crypto_pqsign_slhdsa_sha2128s_BYTES) {
        fputs("SLH-DSA-SHA2-128s size differs from the installed header\n", stderr);
        return 1;
    }
    printf("ML-DSA-44 and SLH-DSA-SHA2-128s");
    return 0;
}
