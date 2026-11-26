#include <EXTERN.h>
#include <perl.h>
#include <XSUB.h>

int main(void) {
    SV* sv = newSViv(0);
    REGEXP* rx = pregcomp(sv, 0);
    return rx != 0;
}
