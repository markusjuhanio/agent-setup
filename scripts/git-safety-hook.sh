#!/bin/bash
# PreToolUse hook for run_command (registered in ~/agent-workflow/hooks.json).
# Reads the hook JSON on stdin and prints one decision on stdout:
#   deny      - git push with --force, -f, --force-with-lease or a +refspec
#   force_ask - git reset, clean, checkout, restore or stash (always asks the owner)
#   allow     - everything else (Antigravity's normal permission policy still applies)
# Contract: ~/.gemini/antigravity/builtin/skills/agy-customizations/docs/hooks.md (PreToolUse).
# The command line is split into shell words, so quoted text (commit messages, grep
# patterns) never matches. Bad input fails open, like every user hook.
set -euo pipefail

exec python3 -c '
import json
import shlex
import sys

ASK_SUBCOMMANDS = {"reset", "clean", "checkout", "restore", "stash"}
GIT_OPTIONS_WITH_VALUE = {"-C", "-c", "--git-dir", "--work-tree", "--namespace", "--exec-path"}
WRAPPERS = {"command", "env", "exec", "nohup", "sudo", "time", "!", "{", "then", "do", "else", "if", "elif", "while", "until"}
SEPARATOR_CHARS = ";&|()"


def respond(decision, reason=""):
    result = {"decision": decision}
    if reason:
        result["reason"] = reason
    print(json.dumps(result))
    sys.exit(0)


def read_command_line():
    try:
        payload = json.load(sys.stdin)
        return payload["toolCall"]["args"]["CommandLine"]
    except (ValueError, KeyError, TypeError):
        respond("allow")


def split_segments(command_line):
    # keep newlines so # comments end at newline before ; starts the next segment
    lexer = shlex.shlex(command_line.replace("\\\n", " ").replace("\n", "\n;\n"), posix=True, punctuation_chars=SEPARATOR_CHARS)
    lexer.whitespace_split = True
    try:
        words = list(lexer)
    except ValueError:
        respond("allow")

    segments = [[]]
    for word in words:
        if word and all(char in SEPARATOR_CHARS for char in word):
            segments.append([])
            continue
        segments[-1].append(word)
    return [segment for segment in segments if segment]


def git_arguments(segment):
    index = 0
    while index < len(segment):
        word = segment[index]
        is_env_assignment = "=" in word and not word.startswith("-")
        if word in WRAPPERS or is_env_assignment:
            index += 1
            continue
        break

    if index >= len(segment):
        return None
    program = segment[index]
    if program != "git" and not program.endswith("/git"):
        return None
    return segment[index + 1:]


def split_subcommand(arguments):
    index = 0
    while index < len(arguments):
        word = arguments[index]
        if word in GIT_OPTIONS_WITH_VALUE:
            index += 2
            continue
        if word.startswith("-"):
            index += 1
            continue
        return word, arguments[index + 1:]
    return None, []


def is_force_push(push_arguments):
    for word in push_arguments:
        if word == "--force" or word.startswith("--force-with-lease"):
            return True
        is_short_option_group = word.startswith("-") and not word.startswith("--")
        if is_short_option_group and "f" in word[1:]:
            return True
        if word.startswith("+") and len(word) > 1:
            return True
    return False


command_line = read_command_line()
ask_subcommand = None
for segment in split_segments(command_line):
    arguments = git_arguments(segment)
    if arguments is None:
        continue
    subcommand, rest = split_subcommand(arguments)
    if subcommand == "push" and is_force_push(rest):
        respond("deny", "Force-push is blocked by the agent-workflow git-safety hook. Hand it to the owner.")
    if subcommand in ASK_SUBCOMMANDS and ask_subcommand is None:
        ask_subcommand = subcommand

if ask_subcommand:
    respond("force_ask", "git " + ask_subcommand + " can discard work. The agent-workflow git-safety hook asks the owner first.")
respond("allow")
'
