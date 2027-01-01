#include <iconv.h>
#include <stdio.h>
int main(void){ iconv_t cd=iconv_open("UTF-8","ISO-8859-1"); if(cd==(iconv_t)-1) return 1; iconv_close(cd); puts("libiconv smoke passed"); return 0; }
