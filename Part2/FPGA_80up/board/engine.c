/* DIGCAM comparison harness. All paths share parsing, quantization and output.
   Build with codec.c and -fsigned-char. The MMIO pointer comes from PYNQ. */
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include "codec.h"
#ifdef _WIN32
#include <windows.h>
static double stamp(void){LARGE_INTEGER t,f;QueryPerformanceFrequency(&f);QueryPerformanceCounter(&t);return 1e6*t.QuadPart/f.QuadPart;}
#else
#include <time.h>
static double stamp(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e6+t.tv_nsec*1e-3;}
#endif
typedef int8_t image_t[64][130];
typedef int16_t dct_t[64][128];
static int read_input(const char *path,image_t p){
    int t;FILE *f=fopen(path,"r");if(!f)return 1;
    for(int i=0;i<64;i++)for(int j=0;j<130;j++){
        if(fscanf(f,"%d",&t)!=1 || t < -128 || t>127){fclose(f);return 2;}
        p[i][j]=(int8_t)t;
    }
    int ok=fscanf(f,"%d",&t)==EOF;fclose(f);return ok?0:3;
}
static void software(image_t p,dct_t d){
    int8_t corrected[64][128];
    for(int r=0;r<64;r++){
        int b=(p[r][128]+p[r][129])/2;
        for(int i=0;i<128;i++)corrected[r][i]=(int8_t)(p[r][i]-b);
    }
    CodecInitialize();
    for(int i=0;i<64;i+=8)for(int j=0;j<128;j+=8){
        for(int x=0;x<8;x++)for(int y=0;y<8;y++)CodecPushPixel(corrected[i+x][j+y]);
        CodecDoFdct();
        for(int x=0;x<8;x++)for(int y=0;y<8;y++)d[i+x][j+y]=CodecPopPixel();
    }
}
static int hardware(volatile uint32_t *m,int mode,image_t p,dct_t d,uint32_t *cycles){
    if(!m || m[0]!=0x44435433U || (m[1]&1))return 4;
    uint32_t completed=m[2];
    for(int s=0;s<64;s+=8){
        for(int i=0;i<8;i++){
            const uint8_t *row=(const uint8_t*)p[s+i];
            m[0x40/4+i]=(uint32_t)row[128]|((uint32_t)row[129]<<8);
            for(int j=0;j<128;j+=4){
                uint32_t w=(uint32_t)row[j]|((uint32_t)row[j+1]<<8)|
                           ((uint32_t)row[j+2]<<16)|((uint32_t)row[j+3]<<24);
                m[0x400/4+i*32+j/4]=w;
            }
        }
        __sync_synchronize();
        m[1]=(mode==8)?3:1;
        __sync_synchronize();
        int limit=2000000;
        while((m[1]&1)!=0)if(--limit==0)return 5;
        if(m[2]!=++completed)return 6;
        *cycles+=m[3];
        for(int i=0;i<8;i++)for(int j=0;j<128;j+=2){
            uint32_t w=m[0x800/4+i*64+j/2];
            d[s+i][j]=(int16_t)w; d[s+i][j+1]=(int16_t)(w>>16);
        }
    }
    return 0;
}
static void quantize(dct_t d){
    /* Same shifts as cntrl.c, indices repeat in every 8x8 block. */
    static const uint8_t q[8][8]={
        {0,0,0,0,0,0,0,0},{0,0,0,0,1,1,1,1},{1,1,1,1,1,1,2,2},{2,2,2,2,2,2,2,3},
        {3,3,3,3,3,3,3,4},{4,4,4,4,4,4,5,5},{5,5,5,5,6,6,6,6},{6,7,7,7,7,8,8,8}};
    for(int i=0;i<64;i++)for(int j=0;j<128;j++)d[i][j]>>=q[i%8][j%8];
}
static int save_output(const char *path,dct_t d){
    FILE *f=fopen(path,"w");if(!f)return 7;
    for(int i=0;i<64;i++)for(int j=0;j<128;j++){
        uint16_t x=(uint16_t)d[i][j];
        if(fprintf(f,"%d\n%d\n",(int8_t)x,(int8_t)(x>>8))<0){fclose(f);return 8;}
    }
    return fclose(f)==0?0:9;
}
/* mode 0 = CPU, 1 = PL serial, 8 = PL parallel. Results in microseconds.
   -1 is a PC-only replay of an XSim file and never produces performance data. */
int frame(volatile uint32_t *mm,int mode,const char *in,const char *out,double *stats,int16_t *copy){
    image_t p; dct_t d; uint32_t cycles=0; int err=0;
    double start=stamp();
    if(mode==-1){
        FILE *f=fopen(in,"r");if(!f)return 10;
        for(int i=0;i<64;i++)for(int j=0;j<128;j++){
            int x;if(fscanf(f,"%d",&x)!=1||x < -32768||x>32767){fclose(f);return 11;}
            d[i][j]=(int16_t)x;
        }
        fclose(f);
    }else if((err=read_input(in,p)))return err;
    double t=stamp();
    if(mode==0)software(p,d);
    else if(mode==1||mode==8){if((err=hardware(mm,mode,p,d,&cycles)))return err;}
    else if(mode!=-1)return 12;
    double end=stamp();
    if(copy)memcpy(copy,d,sizeof d);
    quantize(d);
    if((err=save_output(out,d)))return err;
    if(stats){stats[0]=end-t;stats[1]=stamp()-start;stats[2]=cycles;}
    return 0;
}
#ifdef REPLAY
int main(int argc,char **argv){
    if(argc!=4)return 1;
    int m=atoi(argv[1]);if(m!=0 && m!=-1)return 2;
    return frame(NULL,m,argv[2],argv[3],NULL,NULL);
}
#endif
