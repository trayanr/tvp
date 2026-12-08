#include "Generated_hsc.h"

int main(void)
{
    /* Taking the address requires the separate C definition even at -O3. */
    int (* volatile twice)(int) = &tvp_twice;
    struct tvp_generated value;
    tvp_generated_word word;

    value.value = tvp_add(34);
    word = (tvp_generated_word)twice(21);
    return value.value != 42 || word != 42;
}
