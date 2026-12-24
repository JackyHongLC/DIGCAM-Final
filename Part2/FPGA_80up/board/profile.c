/* Compare in-memory kernels. No text parsing, UART or SD-card time included. */
#ifdef _WIN32
#include <windows.h>
static double now(void){LARGE_INTEGER t,f;QueryPerformanceFrequency(&f);QueryPerformanceCounter(&t);return (double)t.QuadPart/f.QuadPart;}
#else
#include <time.h>
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec+t.tv_nsec*1e-9;}
#endif
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include "codec.h"
static signed char img[64][130], px[64][128];
static short output[64][128], refout[64][128];
static volatile int checksum;
static void correct(void){
    for(int r=0;r<64;r++){
        int bias=(img[r][128]+img[r][129])/2;
        for(int j=0;j<128;j++) px[r][j]=(signed char)(img[r][j]-bias);
    }
}
static void original(void){
    for(int r=0;r<64;r+=8)for(int c=0;c<128;c+=8){
        for(int x=0;x<8;x++)for(int y=0;y<8;y++) CodecPushPixel(px[r+x][c+y]);
        CodecDoFdct();
        for(int u=0;u<8;u++)for(int v=0;v<8;v++) output[r+u][c+v]=CodecPopPixel();
    }
}
static int compare_d(const void *a, const void *b){
    double x=*(const double*)a,y=*(const double*)b;return (x>y)-(x<y);
}
static double bench(void (*f)(void),int count) {
    double times[11];
    f();
    for(int s=0;s<11;s++){
        double t=now();
        for(int n=0;n<count;n++){f();checksum+=px[0][0]+output[0][0];}
        times[s]=(now()-t)*1000000/count;
    }
    qsort(times,11,sizeof(double),compare_d);return times[5];
}
int main(void){
    FILE *fp=fopen("image.txt","r"); int x;
    if(!fp)return 1;
    for(int i=0;i<64;i++)for(int j=0;j<130;j++){
        if(fscanf(fp,"%d",&x)!=1||x < -128||x>127)return 2;
        img[i][j]=(signed char)x;
    }
    fclose(fp);CodecInitialize();correct();original();memcpy(refout,output,sizeof output);
    double a=bench(correct,300),b=bench(original,10);
    if(memcmp(refout,output,sizeof output))return 3;
    printf("CPU in-memory profile, median of 11 batches, us/frame\n");
    printf("CCDPP math (300/batch): %.3f us\nDCT with block I/O (10/batch): %.3f us\nDCT share of these two: %.2f%%\n",a,b,100*b/(a+b));
    return 0;
}
