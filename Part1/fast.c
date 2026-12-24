#include <stdint.h>
#include "pair.h"
static uint32_t pack(short a,short b){
    return (uint16_t)a | ((uint32_t)(uint16_t)b << 16);
}
void CodecDoFdct(void){
    int32_t tmp[8][8];
    for(int x=0;x<8;x++){
        uint32_t row[4];
        for(int j=0;j<4;j++) row[j]=pack(buffer[x][2*j],buffer[x][2*j+1]);
        for(int v=0;v<8;v++){
            int32_t sum=0;
            for(int j=0;j<4;j++)
                sum+=dct2(row[j],pack(COS_TABLE[2*j][v],COS_TABLE[2*j+1][v]));
            tmp[x][v]=sum;
        }
    }
    for(int u=0;u<8;u++) for(int v=0;v<8;v++){
        int64_t sum=0;
        for(int x=0;x<8;x++) sum+=(int64_t)tmp[x][v]*COS_TABLE[x][u];
        buffer[u][v]=(short)(sum/4294967296.0*C(u)*C(v));
    }
    idx=0;
}
