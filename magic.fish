#!/usr/bin/env fish

# Files allowed with `magic allow`, one "sha256 path" per line.
if not set -q MAGIC_ALLOW
    set -q XDG_STATE_HOME; and set -g MAGIC_ALLOW "$XDG_STATE_HOME/magic/allow"
    or set -g MAGIC_ALLOW "$HOME/.local/state/magic/allow"
end

function magic_hash
    if command -q sha256sum
        sha256sum < "$argv[1]" | cut -d' ' -f1
    else
        shasum -a 256 < "$argv[1]" | cut -d' ' -f1
    end
end

function magic_allowed
    # grep -F reads each line of a pattern as a separate pattern.
    string match -q -- "*"\n"*" "$argv[1]"; and return 1
    set -l real (realpath "$argv[1]"); or return 1
    set -l hash (magic_hash "$argv[1]")
    test (count $real) -eq 1 -a -n "$hash" -a -r "$MAGIC_ALLOW"
    and grep -qxF -e "$hash $real" -- "$MAGIC_ALLOW"
end

function magic_from
    set -l dir "$argv[1]"

    if test -z "$dir"
        return
    end

    while test "$dir" != "/"
        if test -r "$dir/.spells.fish"
            echo "$dir"
        end
        set dir (dirname "$dir")
    end
end

function magic_load --description "Load/unload spells based on current directory"
    if test "$PWD" != "$MAGIC_LAST"

        set -l uninstall (magic_from "$MAGIC_LAST")
        set -l install (magic_from "$PWD" | tac)

        if test "$uninstall" != "$install"

            # Unload spells from directories we're leaving
            if test -n "$uninstall"
                for magic in $uninstall
                    if test -n "$magic"
                        set -l spells (grep -oP '^function \K\S+' "$magic/.spells.fish" 2>/dev/null)
                        for spell in $spells
                            functions -e "$spell" 2>/dev/null
                        end
                    end
                end
            end

            # Load spells from directories we're entering
            if test -n "$install"
                for magic in $install
                    if test -n "$magic"
                        if magic_allowed "$magic/.spells.fish"
                            source "$magic/.spells.fish" 2>/dev/null
                        else
                            printf 'magic: %s is not allowed, read it then run: magic allow %s\n' "$magic/.spells.fish" (string escape -- "$magic/.spells.fish") >&2
                        end
                    end
                end
            end
        end

        set -g MAGIC_LAST "$PWD"
    end
end

function magic --description "Allow or deny the nearest .spells.fish"
    set -l file $argv[2]
    if not contains -- "$argv[1]" allow deny
        echo "usage: magic allow|deny [path/to/.spells.fish]" >&2
        return 1
    end
    if test -z "$file"
        set -l dir (magic_from "$PWD" | head -n 1)
        test -n "$dir"; and set file "$dir/.spells.fish"
    end
    if not test -r "$file"
        echo "magic: no readable .spells.fish file here or above" >&2
        return 1
    end
    set file (realpath "$file")
    if test (count $file) -ne 1
        echo "magic: refusing a path that contains a newline" >&2
        return 1
    end
    mkdir -p (dirname "$MAGIC_ALLOW")
    if test -f "$MAGIC_ALLOW"
        MAGIC_FILE="$file" awk 'substr($0, index($0, " ") + 1) != ENVIRON["MAGIC_FILE"]' \
            "$MAGIC_ALLOW" > "$MAGIC_ALLOW.tmp"; and mv -f "$MAGIC_ALLOW.tmp" "$MAGIC_ALLOW"
    end
    test "$argv[1]" = allow; and echo (magic_hash "$file")" $file" >> "$MAGIC_ALLOW"
    for dir in (magic_from "$PWD")
        for spell in (grep -oP '^function \K\S+' "$dir/.spells.fish" 2>/dev/null)
            functions -e "$spell" 2>/dev/null
        end
    end
    set -g MAGIC_LAST ""
    magic_load
end

# Hook magic_load on directory change
function __magic_chdir --on-variable PWD
    magic_load
end
