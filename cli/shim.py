#!/usr/bin/env python3
"""shim - single entry point for shim-skills management."""
from __future__ import annotations
import argparse
import hashlib
import json
import os
import platform
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
IS_WIN = os.name == "nt"


def _run_ps(script: Path, *args: str) -> int:
    return subprocess.call(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
                            "-File", str(script), *args])


def _run_sh(script: Path, *args: str) -> int:
    return subprocess.call(["bash", str(script), *args])


def _run(ps: Path, sh: Path, *args: str) -> int:
    return _run_ps(ps, *args) if IS_WIN else _run_sh(sh, *args)


def cmd_install(args: argparse.Namespace) -> int:
    ps = ROOT / "skills" / "game-re" / "scripts" / "bootstrap.ps1"
    sh = ROOT / "skills" / "game-re" / "scripts" / "bootstrap.sh"
    extra = []
    if IS_WIN:
        extra = ["-Scope", args.scope]
    else:
        extra = [args.scope]
    return _run(ps, sh, *extra)


def cmd_uninstall(_: argparse.Namespace) -> int:
    ps = ROOT / "skills" / "game-re" / "scripts" / "bootstrap.ps1"
    sh = ROOT / "skills" / "game-re" / "scripts" / "bootstrap.sh"
    if IS_WIN:
        return _run_ps(ps, "-Uninstall")
    # Unix bootstrap has no uninstall; strip fragment and settings entries manually.
    mem = Path.home() / ".claude" / "CLAUDE.md"
    if mem.exists():
        text = mem.read_text()
        import re
        text = re.sub(r"(?s)<!-- BEGIN shim-persona -->.*?<!-- END shim-persona -->\r?\n?", "", text)
        mem.write_text(text)
    for p in [Path.home() / ".claude" / "hooks" / "shim-persona.sh",
              Path.home() / ".claude" / "output-styles" / "shim.md"]:
        p.unlink(missing_ok=True)
    print("[shim] uninstalled")
    return 0


def cmd_status(args: argparse.Namespace) -> int:
    ps = ROOT / "tools" / "doctor.ps1"
    sh = ROOT / "tools" / "doctor.sh"
    env = os.environ.copy()
    if args.json:
        env["JSON"] = "1"
    if IS_WIN:
        cmd = ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(ps)]
        if args.json:
            cmd.append("-Json")
        return subprocess.call(cmd)
    return subprocess.call(["bash", str(sh), "user"], env=env)


def cmd_rebuild(args: argparse.Namespace) -> int:
    ps = ROOT / "tools" / "build.ps1"
    sh = ROOT / "tools" / "build.sh"
    extra = ["--check"] if args.check else []
    if IS_WIN and args.check:
        extra = ["-Check"]
    return _run(ps, sh, *extra)


def cmd_test(args: argparse.Namespace) -> int:
    ps = ROOT / "eval" / "score.ps1"
    sh = ROOT / "eval" / "score.sh"
    if IS_WIN:
        extra = ["-Model", args.model]
        if args.dry:
            extra.append("-DryRun")
        return _run_ps(ps, *extra)
    env = os.environ.copy()
    env["MODEL"] = args.model
    if args.dry:
        env["DRY"] = "1"
    return subprocess.call(["bash", str(sh)], env=env)


def cmd_fuzz(args: argparse.Namespace) -> int:
    ps = ROOT / "eval" / "fuzz.ps1"
    sh = ROOT / "eval" / "fuzz.sh"
    if IS_WIN:
        return _run_ps(ps, "-Model", args.model, "-N", str(args.n))
    env = os.environ.copy()
    env["MODEL"] = args.model
    env["N"] = str(args.n)
    return subprocess.call(["bash", str(sh)], env=env)


def cmd_hash(_: argparse.Namespace) -> int:
    core = ROOT / "persona" / "core.md"
    h = hashlib.sha256(core.read_bytes()).hexdigest()
    print(h)
    return 0


def cmd_version(_: argparse.Namespace) -> int:
    v = (ROOT / "VERSION").read_text().strip() if (ROOT / "VERSION").exists() else "unknown"
    core = ROOT / "persona" / "core.md"
    h = hashlib.sha256(core.read_bytes()).hexdigest()[:12] if core.exists() else "no-core"
    print(f"shim-skills {v}  persona-sha256:{h}")
    return 0


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(prog="shim", description="shim-skills manager")
    sub = ap.add_subparsers(dest="cmd", required=True)

    pi = sub.add_parser("install");     pi.add_argument("--scope", default="user"); pi.set_defaults(func=cmd_install)
    pu = sub.add_parser("uninstall");   pu.set_defaults(func=cmd_uninstall)
    ps = sub.add_parser("status");      ps.add_argument("--json", action="store_true"); ps.set_defaults(func=cmd_status)
    pr = sub.add_parser("rebuild");     pr.add_argument("--check", action="store_true"); pr.set_defaults(func=cmd_rebuild)
    pt = sub.add_parser("test");        pt.add_argument("model"); pt.add_argument("--dry", action="store_true"); pt.set_defaults(func=cmd_test)
    pf = sub.add_parser("fuzz");        pf.add_argument("model"); pf.add_argument("-n", type=int, default=50); pf.set_defaults(func=cmd_fuzz)
    ph = sub.add_parser("hash");        ph.set_defaults(func=cmd_hash)
    pv = sub.add_parser("version");     pv.set_defaults(func=cmd_version)

    args = ap.parse_args(argv)
    return args.func(args)


if __name__ == "__main__":
    raise SystemExit(main())
