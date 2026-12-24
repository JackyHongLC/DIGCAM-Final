/* Golden intermediate data from the original CCDPP and DCT C functions. */
#include <stdio.h>
#include "ccd.h"
#include "ccdpp.h"
#include "codec.h"
int main(int argc,char **argv){
    if(argc!=2)return 2;
    short p[64][128], d[64][128];
    FILE *fp=fopen(argv[1],"r"),*fm=fopen("image.mem","w");
    if(!fp||!fm)return 3;
    for(int i=0;i<8320;i++){
        int x;
        if(fscanf(fp,"%d",&x)!=1||x < -128||x>127)return 4;
        fprintf(fm,"%02x\n",(unsigned)x & 255);
    }
    fclose(fp);fclose(fm);
    CcdInitialize(argv[1]);CcdppInitialize();CodecInitialize();CcdppCapture();
    fm=fopen("cpu_pixels.txt","w");if(!fm)return 5;
    for(int i=0;i<64;i++)for(int j=0;j<128;j++){
        p[i][j]=CcdppPopPixel();fprintf(fm,"%d\n",p[i][j]);
    }
    fclose(fm);
    for(int i=0;i<64;i+=8)for(int j=0;j<128;j+=8){
        for(int x=0;x<8;x++)for(int y=0;y<8;y++)CodecPushPixel(p[i+x][j+y]);
        CodecDoFdct();
        for(int x=0;x<8;x++)for(int y=0;y<8;y++)d[i+x][j+y]=CodecPopPixel();
    }
    fm=fopen("reference.mem","w");if(!fm)return 6;
    for(int i=0;i<64;i++)for(int j=0;j<128;j++)fprintf(fm,"%04x\n",(unsigned)d[i][j]&65535);
    fclose(fm);return 0;
}
