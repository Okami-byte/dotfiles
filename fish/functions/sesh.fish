function sesh --wraps sesh --description 'sesh, but `sesh connect .` in ~ makes a cute-named home session'
    if test (count $argv) -eq 2 -a "$argv[1]" = connect -a "$argv[2]" = . -a "$PWD" = "$HOME"
        sesh_home
        return
    end
    command sesh $argv
end
