/* All Rights Reserved - 2000 */

/*--------------------------------------------------------------------------*/

#include <stdio.h>
#include <assert.h>
#include "ccd.h"
#ifdef IMAGE_ARRAY
#include "image_data.h"
#endif

/*--------------------------------------------------------------------------*/

#define SZ_ROW      64
#define SZ_COL      (128 + 2)

/*--------------------------------------------------------------------------*/

static FILE *imageFileHandle;
static char buffer[SZ_ROW][SZ_COL];
static unsigned rowIndex;
static unsigned colIndex;

/*--------------------------------------------------------------------------*/

void CcdInitialize(const char *imageFileName) {
    
    assert( imageFileName );
    
#ifndef IMAGE_ARRAY
    imageFileHandle = fopen(imageFileName, "r");
    assert( imageFileHandle );
#else
    (void)imageFileName;
#endif
    
    rowIndex = -1;
    colIndex = -1;
}

/*--------------------------------------------------------------------------*/

void CcdCapture(void) {
    
    int pixel;
    
#ifndef IMAGE_ARRAY
    assert( imageFileHandle );
    rewind(imageFileHandle);
#endif
    for(rowIndex=0; rowIndex<SZ_ROW; rowIndex++) {
        
        for(colIndex=0; colIndex<SZ_COL; colIndex++) {
            
#ifdef IMAGE_ARRAY
            pixel = image_data[rowIndex][colIndex];
            if (1) {
#else
            if( fscanf(imageFileHandle, "%i", &pixel) == 1 ) {
#endif
                
                assert( pixel >= -128 && pixel <= 127 );
                
                buffer[rowIndex][colIndex] = (char)pixel;
            }
            else {
                
                assert( 0 );
            }
        }
    }
    rowIndex = 0;
    colIndex = 0;
}

/*--------------------------------------------------------------------------*/

char CcdPopPixel(void) {
    
    char pixel;
    
#ifndef IMAGE_ARRAY
    assert( imageFileHandle );
#endif
    assert( rowIndex != -1 );
    assert( colIndex != -1 );
    
    pixel = buffer[rowIndex][colIndex];
    
    if( ++colIndex == SZ_COL ) {
        
        colIndex = 0;
        if( ++rowIndex == SZ_ROW ) {
            
            colIndex = -1;
            rowIndex = -1;
        }
    }
    return pixel;
}