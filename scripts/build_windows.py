"""Build a portable Windows x64 CatShift using llvm-mingw on macOS or Windows."""

import argparse
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import zipfile


ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "build" / "windows-x64"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--toolchain", type=Path, help="llvm-mingw directory containing bin/")
    args = parser.parse_args()
    search = str(args.toolchain.resolve() / "bin") if args.toolchain else None

    def tool(name):
        target_name = f"x86_64-w64-mingw32-{name}"
        path = shutil.which(target_name, path=search)
        if not path:
            parser.error(f"Could not find {target_name}. Specify the llvm-mingw folder with --toolchain.")
        return path

    compiler, windres = tool("clang++"), tool("windres")
    OUTPUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=OUTPUT) as scratch:
        stage = Path(scratch)
        exe = stage / "CatShift.exe"
        resources = stage / "CatShift.res.o"
        source = ROOT / "windows"
        subprocess.run([windres, "-i", "CatShift.rc", "-o", resources], cwd=source, check=True)
        subprocess.run([
            compiler, "-std=c++17", "-O2", "-Wall", "-Wextra", "-static", "-s",
            "-DUNICODE", "-D_UNICODE", "-D_WIN32_WINNT=0x0A00", "-DWINVER=0x0A00",
            "-municode", "-mwindows", "main.cpp", resources, "-o", exe,
            "-lgdiplus", "-lshlwapi", "-lshcore", "-lshell32", "-lwinmm",
            "-ladvapi32", "-lgdi32", "-luser32", "-lole32",
        ], cwd=source, check=True)
        if sys.platform == "win32":
            subprocess.run([exe, "--self-check"], check=True)
        archive = stage / "CatShift-Windows11-x64.zip"
        with zipfile.ZipFile(archive, "w", compression=zipfile.ZIP_DEFLATED) as bundle:
            bundle.write(exe, exe.name)
            bundle.write(ROOT / "Resources" / "SoundCredits.txt", "SoundCredits.txt")
        with zipfile.ZipFile(archive) as bundle:
            if bundle.testzip():
                raise RuntimeError("Archive failed its CRC check")
        exe.replace(OUTPUT / exe.name)
        archive.replace(OUTPUT / archive.name)
        print(OUTPUT / archive.name)


if __name__ == "__main__":
    main()
