"""Check real partial pipe reads through the installed native/serialized runtime."""

import os
from contextlib import suppress
import selectors
import signal
import subprocess
import sys
import time


def run(command):
    process = subprocess.Popen(
        [*command, "block-io-pipe"],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        start_new_session=True,
    )
    deadline = time.monotonic() + 20
    try:
        with selectors.DefaultSelector() as selector:
            selector.register(process.stdout, selectors.EVENT_READ)
            ready = b""
            while b"\n" not in ready:
                remaining = deadline - time.monotonic()
                if remaining <= 0 or not selector.select(remaining):
                    raise AssertionError("block I/O child did not become ready")
                data = os.read(process.stdout.fileno(), 4096)
                if not data:
                    raise AssertionError("block I/O child exited before readiness")
                ready += data
            if ready != b"block-io-pipe-ready\n":
                raise AssertionError(f"unexpected block I/O readiness: {ready!r}")
            process.stdin.write(bytes([0, 128]))
            process.stdin.flush()
            # A blocking count-of-four read must not publish completion after
            # receiving only the first two bytes while the writer remains open.
            if selector.select(0.2):
                early = os.read(process.stdout.fileno(), 4096)
                raise AssertionError(f"hGetBuf returned before count/EOF: {early!r}")
            process.stdin.write(bytes([255, 1]))
            process.stdin.close()
            process.stdin = None
            output, _ = process.communicate(timeout=max(0.01, deadline - time.monotonic()))
            if process.returncode != 0 or output != b"block-io-pipe-ok\n":
                raise AssertionError(
                    f"partial pipe read failed: status={process.returncode}, output={output!r}"
                )
    finally:
        # Also remove descendants if the leader exited during a failed check.
        try:
            os.killpg(process.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
        if process.stdin is not None:
            with suppress(OSError):
                process.stdin.close()
            process.stdin = None
        try:
            process.communicate(timeout=3)
        except subprocess.TimeoutExpired:
            process.stdout.close()
            process.wait(timeout=3)


if __name__ == "__main__":
    if len(sys.argv) < 2:
        raise SystemExit("expected an installed compiler/runtime command")
    run(sys.argv[1:])
