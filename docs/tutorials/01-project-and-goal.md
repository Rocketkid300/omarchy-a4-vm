# Tutorial 1: Project and goal

## What you will learn
- What this repo is trying to do: boot Linux + Omarchy on an Apple A4/S5L8930 QEMU path (`-M iPhone-4`), not generic `virt`.
- What is already proven.

## Prerequisites
- Linux host, git, basic shell.

## Current proven evidence
- A4 shell: `logs/a4-serial-1.log` (`Run /init as init process`, BusyBox `~ #`).
- Omarchy multi-user/login: `logs/a4-omarchy-3.log` (`Welcome to Omarchy!`, `omarchy-a login:`).

## Expected outcome
You understand the target and current state. Next: [02-build-qemu-and-kernel.md](02-build-qemu-and-kernel.md).
