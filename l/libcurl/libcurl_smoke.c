#include <curl/curl.h>
#include <stdio.h>
int main(void) {
    curl_version_info_data *info;
    if (curl_global_init(CURL_GLOBAL_DEFAULT) != 0) return 1;
    info = curl_version_info(CURLVERSION_NOW);
    if (!info || !info->version) return 2;
    printf("libcurl %s ssl=%s\n", info->version, info->ssl_version ? info->ssl_version : "none");
    curl_global_cleanup();
    return 0;
}
