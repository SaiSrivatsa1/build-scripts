/* Supplemental native driver-manager API check; no external database. */
#include <stdio.h>
#include <sql.h>
#include <sqlext.h>

int main(void) {
    SQLHENV env = SQL_NULL_HENV;
    SQLRETURN rc = SQLAllocHandle(SQL_HANDLE_ENV, SQL_NULL_HANDLE, &env);
    if (!SQL_SUCCEEDED(rc) || env == SQL_NULL_HENV) return 1;
    rc = SQLSetEnvAttr(env, SQL_ATTR_ODBC_VERSION,
                       (SQLPOINTER)SQL_OV_ODBC3, 0);
    if (!SQL_SUCCEEDED(rc)) {
        SQLFreeHandle(SQL_HANDLE_ENV, env);
        return 2;
    }
    rc = SQLFreeHandle(SQL_HANDLE_ENV, env);
    if (!SQL_SUCCEEDED(rc)) return 3;
    puts("Supplemental native ODBC environment-handle lifecycle passed");
    return 0;
}
