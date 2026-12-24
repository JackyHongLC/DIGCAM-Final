#include <stdio.h>
#ifndef HOST
#include <platform.h>
#endif
#include "data.h"
#include "optimized.c"
int main(void){
#ifndef HOST
    GPIO_REG(GPIO_IOF_EN) |= IOF0_UART0_MASK;
    GPIO_REG(GPIO_IOF_SEL) &= ~IOF0_UART0_MASK;
    UART0_REG(UART_REG_DIV)=173;
    UART0_REG(UART_REG_TXCTRL)|=UART_TXEN;
#endif
    printf("DIGCAM dct2 start\n");
    int errors=0;
    CodecInitialize();
    for(int i=0;i<64;i+=8) for(int j=0;j<128;j+=8){
        for(int x=0;x<8;x++){
            const signed char *r=image+(i+x)*130;
            int bias=(r[128]+r[129])/2;
            for(int y=0;y<8;y++) CodecPushPixel((signed char)(r[j+y]-bias));
        }
        CodecDoFdct();
        for(int x=0;x<8;x++) for(int y=0;y<8;y++){
            int z=CodecPopPixel()>>shift[x][y];
            int k=((i+x)*128+j+y)*2;
            errors+=((signed char)z!=gold[k]);
            errors+=((signed char)(z>>8)!=gold[k+1]);
        }
    }
    printf("DIGCAM bytes=16384 mismatches=%d\n",errors);
    return errors!=0;
}
