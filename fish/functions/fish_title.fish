# ABOUTME: Sets the terminal title to the running or last command plus the folder.
# ABOUTME: Tells apart terminals that are open in the same directory.
function fish_title
    set -l mark ''
    if test -n "$argv[1]"
        set -g __fish_title_cmd (string shorten -m 40 -- (string split \n -- $argv[1])[1])
        set mark '▶ '
    end
    set -l dir (path basename -- $PWD)
    if set -q __fish_title_cmd
        echo -- "$mark$__fish_title_cmd · $dir"
    else
        echo -- $dir
    end
end
