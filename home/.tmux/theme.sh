#!/usr/bin/env sh
# DOTS_THEME is the last result, not an override. Recheck appearance on focus.

if [ "$DOTS_THEME_OVERRIDE" = light ] || [ "$DOTS_THEME_OVERRIDE" = dark ]; then
    printf '%s\n' "$DOTS_THEME_OVERRIDE"
    exit 0
fi

if [ "$(uname)" = Darwin ]; then
    # AppleInterfaceStyle exists only in Dark mode; its absence means Light.
    if [ "$(defaults read -g AppleInterfaceStyle 2>/dev/null)" = Dark ]; then
        printf 'dark\n'
    else
        printf 'light\n'
    fi
    exit 0
fi

if [ -n "${COLORFGBG:-}" ]; then
    bg=${COLORFGBG##*;}
    case $bg in
        '' | *[!0-9]*) bg=0 ;;
    esac
    if [ "$bg" -ge 7 ]; then
        printf 'light\n'
    else
        printf 'dark\n'
    fi
    exit 0
fi

printf 'dark\n'
