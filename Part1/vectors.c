#include <stdio.h>
#include <stdint.h>
static uint32_t state=993;
static uint32_t next(void){return state=1664525u*state+1013904223u;}
int main(void){
    uint32_t v[]={0,1,0xffff,0xffff0000,0x80008000,0x7fff7fff,0x1234fedc,0xffffffff};
    for(int i=0;i<4160;i++){
        uint32_t a=i<64?v[i/8]:next(), b=i<64?v[i%8]:next();
        int64_t r=(int64_t)(int16_t)a*(int16_t)b+(int64_t)(int16_t)(a>>16)*(int16_t)(b>>16);
        long got;
        __asm__ volatile(".insn r 0x0b, 0, 42, %0, %1, %2":"=r"(got):"r"(a),"r"(b));
        if(got!=(int32_t)r){printf("FAIL %d %ld %ld\n",i,got,(long)(int32_t)r);return 1;}
    }
    puts("PASS dct2 signed lanes + overflow + XLEN sign extension: 4160/4160");
    return 0;
}
