/* All Rights Reserved - 2000 */

/*--------------------------------------------------------------------------*/

#include <stdio.h>
#include <assert.h>

/*--------------------------------------------------------------------------*/

static FILE *outputFileHandle;

/*--------------------------------------------------------------------------*/

void UatInitialize(const char *outputFileName) {
    
    assert( outputFileName );
#ifdef STDOUT_MODE
    (void)outputFileName;
    outputFileHandle = stdout;
#else
    outputFileHandle = fopen(outputFileName, "w");
    assert( outputFileHandle );
#endif
}

/*--------------------------------------------------------------------------*/

void UatSend(char d) {
    
    assert( outputFileHandle);
#ifdef STDOUT_MODE
    printf("%i\n", (int)d);
#else
    fprintf(outputFileHandle, "%i\n", (int)d);
#endif
}
