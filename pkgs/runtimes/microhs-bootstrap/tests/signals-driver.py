"""Send actual OS signals to native/serialized installed MicroHs consumers."""
import os
import resource
import selectors
import signal
import subprocess
import sys
import time

# Default SIGQUIT must terminate by the real signal, without writing a core file.
resource.setrlimit(resource.RLIMIT_CORE, (0, 0))
command = sys.argv[1:]
assert command


def run(mode, sends, final_line=None, exit_code=0, input_line=None):
    print("microhs signals: external " + mode, file=sys.stderr, flush=True)
    child = subprocess.Popen(command + [mode], stdin=subprocess.PIPE,
                             stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                             start_new_session=True, bufsize=0)
    pending = b""
    deadline = time.monotonic() + 20

    def line():
        nonlocal pending
        with selectors.DefaultSelector() as selector:
            selector.register(child.stdout, selectors.EVENT_READ)
            while b"\n" not in pending:
                left = deadline - time.monotonic()
                if left <= 0 or not selector.select(left):
                    raise AssertionError(mode + ": timed out waiting for signal response")
                chunk = os.read(child.stdout.fileno(), 4096)
                if not chunk:
                    raise AssertionError(mode + ": child exited before signal response")
                pending += chunk
        result, pending = pending.split(b"\n", 1)
        return result.decode("utf-8")

    try:
        assert line() == "signal-ready", mode
        for number, response in sends:
            os.kill(child.pid, number)
            if response is not None:
                assert line() == response, mode
        if input_line is not None:
            child.stdin.write((input_line + "\n").encode())
            child.stdin.flush()
        if final_line is not None:
            assert line() == final_line, mode
        out, err = child.communicate(timeout=max(1, deadline - time.monotonic()))
        assert child.returncode == exit_code, (mode, child.returncode, exit_code, err.decode(errors="replace"))
        assert pending + out == b"", (mode, pending + out)
    except BaseException:
        # Kill the whole test process group even if its leader already exited.
        try:
            os.killpg(child.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
        try:
            out, err = child.communicate(timeout=3)
        except subprocess.TimeoutExpired as timeout:
            out, err = timeout.output or b"", timeout.stderr or b""
            for stream in (child.stdin, child.stdout, child.stderr):
                stream.close()
            try:
                child.wait(timeout=3)
            except subprocess.TimeoutExpired:
                pass
        if err:
            sys.stderr.write(err.decode(errors="replace"))
        if pending or out:
            print("remaining signal output: " + repr(pending + out), file=sys.stderr)
        raise
    finally:
        for stream in (child.stdin, child.stdout, child.stderr):
            stream.close()


run("signal-idle-int", [(signal.SIGINT, None)], "signal-caught")
run("signal-idle-quit", [(signal.SIGQUIT, None)], "signal-caught")
run("signal-throw", [(signal.SIGQUIT, None)], "signal-thrown")
run("signal-builtin-int", [(signal.SIGINT, None)], "signal-default")
run("signal-default-int", [(signal.SIGINT, None)], "signal-default")
run("signal-some-async", [(signal.SIGINT, None)], "signal-some-async")
run("signal-some-exception", [(signal.SIGINT, None)], "signal-some-exception")
run("signal-once-int", [(signal.SIGINT, "signal-first"), (signal.SIGINT, None)], "signal-once")
run("signal-default-quit", [(signal.SIGQUIT, None)], exit_code=-signal.SIGQUIT)
run("signal-once-quit", [(signal.SIGQUIT, "signal-first"), (signal.SIGQUIT, None)], exit_code=-signal.SIGQUIT)
run("signal-ignore", [(signal.SIGINT, None), (signal.SIGQUIT, None)], "signal-ignored", input_line="continue")
