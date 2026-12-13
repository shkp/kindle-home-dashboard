/* kbd: tiny helper for the Kindle 4 dashboard (BusyBox 1.7.2 there lacks od/nohup).
 *
 *   kbd wait SECONDS      Block until a key is pressed on any /dev/input/event* device,
 *                         or SECONDS pass. Prints the key code, or "timeout".
 *   kbd detach CMD ARGS   Run CMD fully detached (new session, HUP ignored, stdio to /dev/null).
 */
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/select.h>
#include <sys/time.h>
#include <unistd.h>

struct ev32 { uint32_t sec, usec; uint16_t type, code; int32_t value; };

static int do_wait(long secs) {
	int fds[8], n = 0, maxfd = -1;
	char path[32];
	for (int i = 0; i < 8; i++) {
		snprintf(path, sizeof path, "/dev/input/event%d", i);
		int fd = open(path, O_RDONLY | O_NONBLOCK);
		if (fd >= 0) { fds[n++] = fd; if (fd > maxfd) maxfd = fd; }
	}
	if (!n) { puts("error"); return 1; }
	/* drain anything already queued */
	struct ev32 ev;
	for (int i = 0; i < n; i++) while (read(fds[i], &ev, sizeof ev) == sizeof ev) {}

	struct timeval end, now;
	gettimeofday(&end, NULL);
	end.tv_sec += secs;
	for (;;) {
		gettimeofday(&now, NULL);
		long left_ms = (end.tv_sec - now.tv_sec) * 1000 + (end.tv_usec - now.tv_usec) / 1000;
		if (left_ms <= 0) { puts("timeout"); return 0; }
		struct timeval tv = { left_ms / 1000, (left_ms % 1000) * 1000 };
		fd_set set; FD_ZERO(&set);
		for (int i = 0; i < n; i++) FD_SET(fds[i], &set);
		int r = select(maxfd + 1, &set, NULL, NULL, &tv);
		if (r < 0) { if (errno == EINTR) continue; puts("error"); return 1; }
		for (int i = 0; i < n; i++) {
			if (!FD_ISSET(fds[i], &set)) continue;
			while (read(fds[i], &ev, sizeof ev) == sizeof ev) {
				if (ev.type == 1 && ev.value == 1) { printf("%u\n", ev.code); return 0; }
			}
		}
	}
}

static int do_detach(char **argv) {
	pid_t p = fork();
	if (p < 0) return 1;
	if (p > 0) return 0;
	setsid();
	signal(SIGHUP, SIG_IGN);
	if (fork() > 0) _exit(0);
	int fd = open("/dev/null", O_RDWR);
	if (fd >= 0) { dup2(fd, 0); dup2(fd, 1); dup2(fd, 2); }
	execvp(argv[0], argv);
	_exit(127);
}

int main(int argc, char **argv) {
	if (argc >= 3 && !strcmp(argv[1], "wait")) return do_wait(atol(argv[2]));
	if (argc >= 3 && !strcmp(argv[1], "detach")) return do_detach(argv + 2);
	fprintf(stderr, "usage: kbd wait SECONDS | kbd detach CMD [ARGS]\n");
	return 2;
}
