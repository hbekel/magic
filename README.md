# magic
define shell functions on a per-directory basis

# Installation

`make install` installs into `/usr/lib/magic` by default.

`make PREFIX=/your/prefix install` to install to a different prefix.

`make DESTDIR=stage install` for a staged install.

Add the following line to your shell's configuration file:

For bash (.bashrc) or zsh (.zshrc):
```sh
source /usr/lib/magic/magic
```

For fish (~/.config/fish/config.fish):
```fish
source /usr/lib/magic/magic.fish
```

If you used a different `PREFIX`, adjust the path accordingly.

# Usage

Define some bash functions in a script named `.spells` and place it
into the directory below which these functions shall be defined. Be
sure to echo the name of each function you define at the end of the
script.

Upon entering the directory the `.spells` file will be sourced and the
functions defined in it will be available at the prompt. Upon leaving
the directory all functions will be `unset` again (provided the
`.spells` script correctly echoes their names).

For fish shell, use `.spells.fish` instead. Note: echo is not needed for fish spells as the script looks for functions directly.

## Allowing a `.spells` file

Sourcing a `.spells` file runs its code, and any repository you clone or
archive you extract may ship one. So a file is only sourced once you have
allowed it. Until then, entering its directory prints:

    magic: /path/to/project/.spells is not allowed, read it then run: magic allow /path/to/project/.spells

Read the file, then run `magic allow` (the nearest `.spells` file) or
`magic allow path/to/.spells`. `magic deny` revokes it.

The allow list stores each file's path with its SHA-256 hash, in
`$XDG_STATE_HOME/magic/allow` (`~/.local/state/magic/allow` by default, or
`$MAGIC_ALLOW`). Any change to the file, a `git pull` included, revokes it
until you allow it again.

# Examples

## A simple `get` command for github

Assume you have a directory `~/workspace` under which you store your
git repositories.  Create a `.spells` file in this directory, defining
a function called `get`:

    function get() {
       local author="$1"
       local project="$2"

       git clone "https://github.com/${author}/${project}"
    }
    echo get

Now you can clone a repository from github by cd'ing into
`~/workspace` and typing

    $ get hbekel magic

This function will only be defined below the `~/workspace` directory.

## Multiple `.spells` in the current path

Assume that `~/.spells` reads

    function play {
        echo "THE ONLY WINNING MOVE IS NOT TO PLAY"
    }
    echo play

And that `~/music/.spells` reads

    function play {
        mplayer "$@"
    }
    echo play


Anywhere in your home directory `play` will echo `THE ONLY WINNING
MOVE IS NOT TO PLAY`, except below the `music` directory, where `play
foo.mp3` will instead call `mplayer foo.mp3`.

More specifically, whenever you change into a directory, the current
path will be searched top down, starting at the root of the
filesystem. Every readable `.spells` files encountered along the way
will be sourced immediately.  This means that `.spells` files further
down the hierarchy can effectively override functions defined in
`.spells` files residing higher up in the hierarchy.

# Feedback

If you do something interesting with this, please let me know :)
