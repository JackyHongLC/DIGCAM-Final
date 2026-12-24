#include <stdint.h>
static inline int32_t dct2(uint32_t a,uint32_t b){
#ifdef CUSTOM
    long result;
    __asm__ volatile(".insn r 0x0b, 0, 42, %0, %1, %2"
                     : "=r"(result) : "r"(a),"r"(b));
    return result;
#else
    return (int32_t)((uint32_t)((int16_t)a*(int16_t)b)
                   + (uint32_t)((int16_t)(a>>16)*(int16_t)(b>>16)));
#endif
}
