#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

int init_global = 10;      /* 초기화된 전역변수 -> data */
int uninit_global;         /* 초기화 안 된 전역변수 -> bss */

int main(void)
{
    int local = 20;                     /* 지역변수 -> stack */
    char *heap = malloc(1024 * 1024);   /* 동적할당 -> heap */

    printf("Hello Cloud! (PID: %d)\n", getpid());
    printf("main()         [text ] : %p\n", (void *)main);
    printf("init_global    [data ] : %p\n", (void *)&init_global);
    printf("uninit_global  [bss  ] : %p\n", (void *)&uninit_global);
    printf("heap (malloc)  [heap ] : %p\n", (void *)heap);
    printf("printf()       [libc ] : %p\n", (void *)printf);
    printf("local          [stack] : %p\n", (void *)&local);

    sleep(600);   /* pmap 으로 관찰할 시간 확보 */
    free(heap);
    return 0;
}
