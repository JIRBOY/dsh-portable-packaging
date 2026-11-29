"""Repair path-dependent Python venv files after the portable drive moves."""
from pathlib import Path
import configparser
import re
import sys


def write_if_changed(path: Path, text: str) -> None:
    if path.exists() and path.read_text(encoding="utf-8") == text:
        return
    path.write_text(text, encoding="utf-8", newline="\n")


def replace_line(path: Path, pattern: str, replacement: str) -> None:
    if not path.exists():
        return
    text = path.read_text(encoding="utf-8")
    updated, count = re.subn(pattern, lambda _: replacement, text, count=1, flags=re.MULTILINE)
    if count != 1:
        raise RuntimeError(f"Cannot locate VIRTUAL_ENV in {path}")
    write_if_changed(path, updated)


def repair_entrypoints(venv: Path) -> None:
    """Replace absolute-path distlib launchers with relative, recoverable CMD shims."""
    scripts = venv / "Scripts"
    site_packages = venv / "Lib" / "site-packages"
    backup_dir = venv.parent.parent / "portable-config" / "venv-launchers"
    safe_name = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._-]*$")
    safe_target = re.compile(r"^[A-Za-z_][A-Za-z0-9_.]*$")
    for metadata in site_packages.glob("*.dist-info/entry_points.txt"):
        parser = configparser.ConfigParser()
        parser.read(metadata, encoding="utf-8")
        if not parser.has_section("console_scripts"):
            continue
        for name, target in parser.items("console_scripts"):
            module, separator, attribute = target.partition(":")
            if not safe_name.fullmatch(name) or not safe_target.fullmatch(module):
                continue
            if separator and not safe_target.fullmatch(attribute):
                continue
            if name.startswith("pip"):
                code = "-m pip"
            else:
                expression = module + ("." + attribute if attribute else "")
                code = f'-c "import sys; import {module}; sys.exit({expression}())"'
            body = f'@echo off\n"%~dp0python.exe" -I {code} %*\nexit /b %ERRORLEVEL%\n'
            wrapper = scripts / f"{name}.cmd"
            if not wrapper.exists() or wrapper.read_bytes() != body.replace("\n", "\r\n").encode("ascii"):
                wrapper.write_bytes(body.replace("\n", "\r\n").encode("ascii"))
            original = scripts / f"{name}.exe"
            if original.is_file():
                backup_dir.mkdir(parents=True, exist_ok=True)
                backup = backup_dir / original.name
                index = 1
                while backup.exists():
                    backup = backup_dir / f"{original.name}.{index}"
                    index += 1
                original.rename(backup)
    # pip also creates a versioned pipX.Y launcher that is not listed in entry_points.txt.
    for original in scripts.glob("pip*.exe"):
        name = original.stem
        if not safe_name.fullmatch(name):
            continue
        body = '@echo off\n"%~dp0python.exe" -I -m pip %*\nexit /b %ERRORLEVEL%\n'
        original.with_suffix(".cmd").write_bytes(body.replace("\n", "\r\n").encode("ascii"))
        backup_dir.mkdir(parents=True, exist_ok=True)
        backup = backup_dir / original.name
        index = 1
        while backup.exists():
            backup = backup_dir / f"{original.name}.{index}"
            index += 1
        original.rename(backup)


def main() -> int:
    if len(sys.argv) != 3:
        raise SystemExit("usage: repair_python.py <base-python-dir> <venv-dir>")
    base = Path(sys.argv[1]).resolve()
    venv = Path(sys.argv[2]).resolve()
    if not (base / "python.exe").is_file():
        raise SystemExit(f"Missing base Python: {base}")
    if not (venv / "Scripts" / "python.exe").is_file():
        raise SystemExit(f"Missing venv Python: {venv}")

    version = ".".join(str(part) for part in sys.version_info[:3])
    config = (
        f"home = {base}\n"
        "include-system-site-packages = false\n"
        f"version = {version}\n"
        f"executable = {base / 'python.exe'}\n"
        f"command = {base / 'python.exe'} -I -m venv {venv}\n"
    )
    write_if_changed(venv / "pyvenv.cfg", config)

    value = str(venv)
    replace_line(venv / "Scripts" / "activate.bat", r'^set "VIRTUAL_ENV=.*"$', f'set "VIRTUAL_ENV={value}"')
    replace_line(venv / "Scripts" / "activate", r"^\s*VIRTUAL_ENV=\$\(cygpath '.*'\)$", f"        VIRTUAL_ENV=$(cygpath '{value}')")
    replace_line(venv / "Scripts" / "activate", r"^\s*export VIRTUAL_ENV='.*'$", f"        export VIRTUAL_ENV='{value}'")
    replace_line(venv / "Scripts" / "activate.fish", r"^set -gx VIRTUAL_ENV '.*'$", f"set -gx VIRTUAL_ENV '{value}'")
    repair_entrypoints(venv)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
