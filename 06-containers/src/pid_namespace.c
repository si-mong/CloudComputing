#define _GNU_SOURCE
#include <stdlib.h>
#include <stdio.h>
#include <signal.h>
#include <sched.h>
#include <unistd.h>
#include <sys/types.h>
#include <sys/wait.h>
static int childFunc(void *arg) {
    printf("New PID: %ld\n", (long)getpid());
    return 0;
}
static char child_stack[1024 * 1024];
int main(int argc, char *argv[]) {
    pid_t child_pid;
    child_pid = clone(childFunc, child_stack + (1024 * 1024),
                      CLONE_NEWPID | SIGCHLD, NULL);
    printf("PID: %ld\n", (long)child_pid);
    waitpid(child_pid, NULL, 0);
    exit(EXIT_SUCCESS);
}
