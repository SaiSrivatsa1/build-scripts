#include <archive.h>
#include <archive_entry.h>
#include <stdio.h>
int main(void) {
    const char *v = archive_version_string();
    if (!v) return 1;
    printf("%s\n", v);
    struct archive *a = archive_write_new();
    if (!a) return 2;
    archive_write_set_format_pax_restricted(a);
    archive_write_free(a);
    return 0;
}
