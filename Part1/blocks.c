#include <stdint.h>
#include <stdio.h>
#include "codec.h"
void BaseInitialize(void);
void BasePushPixel(short);
short BasePopPixel(void);
void BaseDoFdct(void);
int main(void){
    uint32_t rng=123;
    for(int k=0;k<10000;k++){
        CodecInitialize();
        BaseInitialize();
        for(int i=0;i<64;i++){
            rng=rng*1664525u+1013904223u;
            short a=k==0?-128:k==1?127:k==2?0:k==3?(i%2?127:-128):(signed char)(rng>>24);
            BasePushPixel(a);
            CodecPushPixel(a);
        }
        BaseDoFdct();
        CodecDoFdct();
        for(int i=0;i<64;i++){
            short a=BasePopPixel(),b=CodecPopPixel();
            if(a!=b){printf("FAIL block=%d idx=%d %d vs %d\n",k,i,a,b);return 1;}
        }
    }
    puts("PASS unquantized FDCT 10000 blocks, 640000 coefficients, mismatches=0");
    return 0;
}
