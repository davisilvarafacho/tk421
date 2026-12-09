"""Run the desktop lava lamp in one Ghostty window as the shell changes theme."""

import os
from pathlib import Path
import subprocess
import sys
import termios
import time

STATE = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state") / "tk421-shell/theme.ini"
# Ghostty background, lava rim, lava core. The light background matches Theme.imperial.ink.
DARK = ("000000", "2C2C33", "E8E6E3")
LIGHT = ("D1D7DC", "84929E", "293540")


def palette():
    try:
        return LIGHT if "whiteMode=true" in STATE.read_text().splitlines() else DARK
    except FileNotFoundError:
        return DARK


def main():
    tty = termios.tcgetattr(sys.stdin)
    while True:
        colors = palette()
        background, rim, core = colors
        # OSC 11 also colours the padding around the terminal cells.
        print(f"\033]11;#{background}\007", end="", flush=True)
        with subprocess.Popen(["lavat", "-g", "-c", rim, "-k", core, "-s", "2", "-r", "2", "-b", "8"]) as lava:
            try:
                while colors == palette():
                    if lava.poll() is not None:
                        return lava.returncode
                    time.sleep(0.4)
            finally:
                if lava.poll() is None:
                    lava.terminate()
                    lava.wait()
                termios.tcsetattr(sys.stdin, termios.TCSANOW, tty)


if __name__ == "__main__":
    sys.exit(main())
