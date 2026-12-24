#include <stdio.h>
#include <time.h>
#include "ccd.h"
#include "ccdpp.h"
#include "cntrl.h"
#include "codec.h"
#include "uat.h"
#include "cntrl.c"
#include <string.h>
static short original[64][128];
int main(int argc,char **argv){
    UatInitialize(argv[1]);
    CcdInitialize("input.txt");
    CcdppInitialize(); CodecInitialize(); CntrlInitialize();
    CntrlCaputreImage();
    memcpy(original,buffer,sizeof buffer);
    clock_t start=clock();
    for(int n=0;n<500;n++){
        memcpy(buffer,original,sizeof buffer);
        CntrlCompressImage();
    }
    printf("%.3f\n",1e6*(clock()-start)/CLOCKS_PER_SEC/500);
    CntrlSendImage();
    return 0;
}
