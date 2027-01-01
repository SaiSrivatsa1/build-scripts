#include <uuid/uuid.h>
#include <stdio.h>
int main(void) {
    uuid_t id;
    char text[37];
    uuid_generate(id);
    uuid_unparse_lower(id, text);
    printf("libuuid smoke %s\n", text);
    return text[36] == '\0' ? 0 : 1;
}
