"""Check the POSIX login profile with temporary Unix socket files."""

import os
from pathlib import Path
import socket
import subprocess
import sys


def main():
    # Use relative socket paths so a long TMPDIR won't exceed sockaddr_un.
    work = Path(sys.argv[1]) / "agent"
    profile = Path(sys.argv[2]) / "profile"
    work.mkdir()
    os.chdir(work)
    Path("run").mkdir()
    env = {"HOME": str(work), "XDG_RUNTIME_DIR": "run", "PATH": "/bin"}

    def check(expected, **overrides):
        result = subprocess.run(
            ["sh", "-ec", '. "$1"; printf "%s\\n" "${SSH_AUTH_SOCK-unset}"', "sh", profile],
            env={**env, **overrides},
            text=True,
            capture_output=True,
            check=True,
        )
        assert result.stdout == expected + "\n", result.stdout
        assert not result.stderr, result.stderr

    check("unset")
    default = Path("run/ssh-agent.socket")
    default.touch()
    check("unset")
    default.unlink()
    with socket.socket(socket.AF_UNIX) as local, socket.socket(socket.AF_UNIX) as forwarded:
        local.bind(str(default))
        local.listen()
        forwarded.bind("forwarded.sock")
        forwarded.listen()
        check(str(default))
        check("forwarded.sock", SSH_AUTH_SOCK="forwarded.sock")
        check("deliberate-agent.sock", SSH_AUTH_SOCK="deliberate-agent.sock")
        check("unset", XDG_RUNTIME_DIR="")


if __name__ == "__main__":
    main()
