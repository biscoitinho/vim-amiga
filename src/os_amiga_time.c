/* vi:set ts=8 sts=4 sw=4 noet:
 *
 * VIM - Vi IMproved	by Bram Moolenaar
 *
 * Do ":help uganda"  in Vim to read copying and usage conditions.
 * Do ":help credits" in Vim to see a list of people who contributed.
 * See README.txt for an overview of the Vim source code.
 */

/*
 * os_amiga_time.c: gettimeofday() with microsecond resolution from
 * timer.device, for AmigaOS 3 builds with PROFILE=yes.  The libnix one uses
 * DateStamp(), which only counts in 1/50 s.  vim.h is not included, it brings
 * in the libnix declaration from <sys/time.h>.
 */
#include <exec/types.h>
#include <exec/io.h>
#include <devices/timer.h>
#include <proto/exec.h>
#include <proto/timer.h>
#include <stdlib.h>

struct Device *TimerBase;
static struct timerequest amiga_timereq;

struct unix_timeval { long tv_sec; long tv_usec; };

    static void
close_timer(void)
{
    CloseDevice((struct IORequest *)&amiga_timereq);
}

    int
gettimeofday(struct unix_timeval *tv, void *tz)
{
    struct TimeVal t;

    (void)tz;
    if (TimerBase == NULL)
    {
	if (OpenDevice((STRPTR)TIMERNAME, UNIT_MICROHZ,
				    (struct IORequest *)&amiga_timereq, 0) != 0)
	    return -1;
	TimerBase = amiga_timereq.tr_node.io_Device;
	atexit(close_timer);
    }
    GetSysTime(&t);
    // AmigaOS counts from 1978, Unix from 1970.
    tv->tv_sec = t.tv_secs + 252460800;
    tv->tv_usec = t.tv_micro;
    return 0;
}
