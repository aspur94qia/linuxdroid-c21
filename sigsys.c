#define _GNU_SOURCE
#include <signal.h>
#include <ucontext.h>
#include <errno.h>
static void h(int s, siginfo_t *i, void *c) {
  ucontext_t *u = c;
  u->uc_mcontext.regs[0] = (unsigned long)(-ENOSYS);
}
__attribute__((constructor)) static void init(void) {
  struct sigaction a;
  a.sa_sigaction = h;
  sigemptyset(&a.sa_mask);
  a.sa_flags = SA_SIGINFO | SA_NODEFER;
  sigaction(SIGSYS, &a, 0);
}
