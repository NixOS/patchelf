#include <elf.h>
#include <stdio.h>

extern Elf64_Dyn _DYNAMIC[];

int main(void)
{
    for (Elf64_Dyn *dyn = _DYNAMIC; dyn->d_tag != DT_NULL; dyn++)
        printf("%lx %lx\n", (unsigned long) dyn->d_tag,
               (unsigned long) dyn->d_un.d_ptr);
    return 0;
}
