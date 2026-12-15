colorscheme palenight

# Set background to Default to keep the background image of the terminal.
set-face global Default default,default
set-face global BufferPadding rgb:4b5263,default

# Set eye-catching and related color to the cursor and the matching char.
set-face global PrimaryCursor rgb:c792ea,white+bfg
set-face global MatchingChar  white,blue+dbfg
add-highlighter global/matching show-matching

# Show newline and tab.
set-face global Whitespace rgb:4b5263,default+fg
add-highlighter global/ws show-whitespaces -spc ' ' -nbsp ' ' -tab ▏

## Highlight something that's ill formed.
set-face global IllFormed ,rgb:444444+g
# Tailing whitespaces.
add-highlighter global/tailing-ws regex '\h+$' 0:IllFormed
# Line length limit exceeded.
evaluate-commands %sh{
    set -- "(jjdescription|git-commit)" 72 "(python|markdown)" 80 "(rust|cpp|kotlin|java)" 100
    while [ $# -ge 2 ]; do
        cat <<EOF
hook -group line-length-limit-highlight global WinSetOption filetype=$1 %{
    add-highlighter window/line-length-limit regex '^\\N{$2}(\\N+)\$' 1:IllFormed
    hook -once -always window WinSetOption filetype=.* %{ remove-highlighter window/line-length-limit }
}
EOF
        shift 2
    done
}

## Disable mouse.
set-option global ui_options terminal_enable_mouse=false

# Show number lines relatively.
add-highlighter global/nu number-lines -hlcursor -relative

define-command -hidden -params 2.. needs-commands %{ evaluate-commands %sh{
    requester="${1}"
    shift
    for cmd in "$@"; do
        if ! command -v "${cmd}" >/dev/null 2>&1; then
            printf '%s\n' "echo -debug Missing ${cmd} command, ${requester} won't be set"
            printf '%s\n' "fail Missing ${cmd} command"
        fi
    done
}}

## Rg is much faster then grep.
try %{ needs-commands grepcmd rg
set-option global grepcmd 'rg --no-heading --column --no-context-separator'
}
map global user g ':grep ' -docstring 'grep text under cwd'
map global user G %{<a-i>w*:grep '<c-r>/'<ret>} -docstring 'grep the word under cursor under cwd'

## Add the same <c-a>/<c-x> functions as vim.
try %{ needs-commands '<c-a>/<c-x>' bc
define-command -hidden -params 2 inc %{
    evaluate-commands %sh{
        if [ "$1" = 0 ]; then
            count=1
        else
            count="$1"
        fi
        printf '%s%s%s\n' 'execute-keys <a-i>na' "$2($count)" '<ret><esc>|bc|tr<space>-d<space>\\n<ret>'
    }
}
map global normal <c-a> ':inc %val{count} +<ret>'
map global normal <c-x> ':inc %val{count} -<ret>'
}

## Handy for selecting multi parapraph ('}p}p}p' vs '}P}P}P').
map global object P p -docstring 'paragraph'

## Faster view mode.
map global normal <c-v> 4V

## Arrow keys alias in view mode.
map global view <left>  h -docstring 'scroll left'
map global view <down>  j -docstring 'scroll down'
map global view <up>    k -docstring 'scroll up'
map global view <right> l -docstring 'scroll right'

## Define the file types that's not officially supported
hook global BufCreate .*\.jjdescription %{
    set-option buffer filetype jjdescription
}

## Highlighting for file types
hook global WinSetOption filetype=jjdescription %{
    require-module jjdescription
    add-highlighter window/jjdescription ref jjdescription
    hook -once -always window WinSetOption filetype=.* %{ remove-highlighter window/jjdescription }
}
provide-module jjdescription %{
add-highlighter shared/jjdescription regions
add-highlighter shared/jjdescription/comments region ^JJ: $ group
add-highlighter shared/jjdescription/comments/ fill comment
add-highlighter shared/jjdescription/comments/ regex "\b(?:(M)|(D)|(A)|(R)) (\N*)$" 1:yellow 2:red 3:green 4:blue 5:magenta
add-highlighter shared/jjdescription/comments/ regex "\bChange ID:(\N*)$" 1:bright-magenta
}

## Indent settings. Default 2 spaces.
set-option global indentwidth 2
# Languages that prefer tabs.
hook global BufSetOption filetype=(go|ini) %{
    set-option buffer indentwidth 0
    set-option buffer tabstop 2
}
# Languages that prefer 4 spaces.
hook global BufSetOption filetype=(rust|kak) %{
    set-option buffer indentwidth 4
}
# Many C projects mix tab and space while assuming width=8.
hook global BufSetOption filetype=c %{
    set-option buffer indentwidth 0
    set-option buffer tabstop 8
}

## Smart Indent.
hook global InsertChar \t -group smart-indent tab-indent
define-command -hidden tab-indent %{
    evaluate-commands -draft -itersel %{ try %{
        execute-keys -draft h<a-h> '<a-k>^\h*\t\z<ret>' '<a-:>;d' <a-gt>
    }}
}
hook global InsertDelete ' ' -group smart-indent bs-de-indent
define-command -hidden bs-de-indent %{
    evaluate-commands -draft -itersel %{ try %{
        execute-keys -draft <a-h> '<a-k>^\h+.\z<ret>' 'i <esc>' <lt>
    }}
}

## Plugins.

nop %sh{
    plug="${kak_config}/plugins/plug.kak"
    test -d "${plug}" || git clone -q https://github.com/andreyorst/plug.kak.git "${plug}"
}
source "%val{config}/plugins/plug.kak/rc/plug.kak"
plug "andreyorst/plug.kak" noload

plug "occivink/kakoune-find"

plug "andreyorst/fzf.kak" config %{
    map global user f ':fzf-mode<ret>' -docstring 'enter fzf mode, which contains several key bindings'
} defer fzf %{
    set-option global fzf_use_main_selection false
    set-option global fzf_preview_height '100%'
    set-option global fzf_window_map 'alt-w'
    set-option global fzf_vertical_map 'alt-v'
    set-option global fzf_horizontal_map 'alt-h'
} defer fzf-file %{
    try %{ needs-commands fzf-file rg
    set-option global fzf_file_command 'rg'
    }
    set-option global fzf_file_preview false
} defer fzf-grep %{
    try %{ needs-commands fzf-grep rg
    set-option global fzf_grep_command 'rg'
    }
    try %{ needs-commands fzf-grep batcat
    set-option global fzf_grep_preview_command 'batcat --color=always --highlight-line {2} {1}'
    }
}

plug "caksoylar/kakoune-focus" config %{
    map global user s ':focus-toggle<ret>' -docstring "toggle selections focus"
    set-option global focus_context_lines 2
}

plug "eburghar/kakpipe" do %{
    cargo install --force --path . --root ~/.local
} config %{
    require-module kakpipe
    define-command -params 1.. -docstring 'launch cargo with the given parameters inside kakoune' cargo %{
        kakpipe -S -- cargo --color=always %arg{@}
    }
}

plug "kakoune-lsp/kakoune-lsp" do %{
    cargo install --locked --force --path .
} config %{
    ## Enable Language Server Protocol.
    set-face global InlayHint rgb:777788,default+d
    set-face global Reference white,magenta+dF
    set-face global ReferenceBind white,magenta+duF
    set-option global lsp_auto_highlight_references true
    hook global WinSetOption filetype=(go|python|rust) %{
        lsp-enable-window
        map window user l ':enter-user-mode lsp<ret>' -docstring 'Enter lsp mode'
        map global goto d <esc>:lsp-definition<ret> -docstring 'LSP definition'
        map global goto r <esc>:lsp-references<ret> -docstring 'LSP references'
        map global goto y <esc>:lsp-type-definition<ret> -docstring 'LSP type definition'
        map window insert <tab> '<a-;>:try lsp-snippets-select-next-placeholders catch %{ execute-keys -with-hooks <lt>tab> }<ret>' \
            -docstring 'Select next snippet placeholder. <c-o> to close the complete window before using this.'
        map global object a '<a-semicolon>lsp-object<ret>' -docstring 'LSP any symbol'
        map global object <a-a> '<a-semicolon>lsp-object<ret>' -docstring 'LSP any symbol'
        map global object f '<a-semicolon>lsp-object Function Method<ret>' -docstring 'LSP function or method'
        map global object t '<a-semicolon>lsp-object Class Interface Module Namespace Struct<ret>' -docstring 'LSP class or module'
        map global object d '<a-semicolon>lsp-diagnostic-object error warning<ret>' -docstring 'LSP errors and warnings'
        map global object D '<a-semicolon>lsp-diagnostic-object error<ret>' -docstring 'LSP errors'
    }
}

plug "harryoooooooooo/src-outline.kak" config %{
    map global user o ':src-outline<ret>' -docstring 'show outline'
}

plug "harryoooooooooo/exchange.kak" config %{
    map global user x ':exchange<ret>' -docstring 'mark/commit the exchange'
    map global user <a-x> ':exchange clear<ret>' \
        -docstring 'clear the marked exchange'
}

plug "harryoooooooooo/diff.kak" config %{
    diff-enable-auto-detect
    map global user n ':diff-jump-hunk next<ret>' -docstring 'jump to next diff hunk'
    map global user p ':diff-jump-hunk prev<ret>' -docstring 'jump to prev diff hunk'
}

## Commands.

define-command -docstring '
pwd: Show the current working directory.' \
    -params 0 pwd %{
    echo %sh{pwd}
}

declare-option -hidden str-list folded_ranges
declare-option -hidden range-specs folded_spec
add-highlighter global/ replace-ranges folded_spec
define-command -docstring '
fold-reset: ' \
    -params 0 fold-reset %{ evaluate-commands %{
    unset-option window folded_ranges
    unset-option window folded_spec
}}
define-command -docstring '
fold-extend: ' \
    -params 0 fold-extend %{ evaluate-commands -save-regs '^' %sh{
    if [ -n "${kak_opt_folded_ranges}" ]; then
        printf '%s\n' "execute-keys -save-regs '' Z"
        printf '%s\n' "select ${kak_opt_folded_ranges}"
        printf '%s\n' "execute-keys -save-regs '' '<a-z>a<a-:>'"
    fi
    printf '%s\n' "fold"
    if [ -n "${kak_opt_folded_ranges}" ]; then
        printf '%s\n' "execute-keys -save-regs '' z"
    fi
    }}
define-command -docstring '
fold: ' \
    -params 0 fold %{ evaluate-commands %sh{
    set -- ${kak_selections_desc}
    spec='%val{timestamp}'
    for x in "$@"; do
        IFS=,. selection_desc=(${x})
        lines=$((selection_desc[2] - selection_desc[0]))
        lines="${lines#-}"  # Remove minus sign
        lines=$((lines + 1))
        if [ "${lines}" = 1 ]; then
            spec="${spec} '${x}|{rgb:697098+iubF}\\{-- folded --}'"
        else
            spec="${spec} '${x}|{rgb:697098+iubF}\\{-- folded ${lines} lines --}'"
        fi
    done
    printf '%s\n' "set-option window folded_spec ${spec}"
    printf '%s\n' "set-option window folded_ranges ${kak_selections_desc}"
}}
map global user z ':fold<ret>'  -docstring 'Set current selections to folds'
map global user Z ':fold-extend<ret>'  -docstring 'Add current selections to folds'
map global user <a-z> ':fold-reset<ret>' -docstring 'Remove all folds'

declare-option -hidden bool toggle_wrap_state false
define-command -docstring '
toggle-wrap: Toggle between wrap and nowrap on current window.
Note that for each window this command always starts from being as nowrap.' \
    -params 0 toggle-wrap %{ evaluate-commands %sh{
    if [ "${kak_opt_toggle_wrap_state}" = true ]; then
        echo 'set-option window toggle_wrap_state false'
        echo 'remove-highlighter window/toggle-wrap'
        echo 'echo -markup {Information}Disabled wrapping'
    else
        echo 'set-option window toggle_wrap_state true'
        echo 'add-highlighter window/toggle-wrap wrap'
        echo 'echo -markup {Information}Enabled wrapping'
    fi
}}
map global user w ':toggle-wrap<ret>' -docstring 'toggle wrap and unwrap line.'

try %{ needs-commands 'clip (see https://chromium.googlesource.com/apps/libapps/+/main/hterm/etc/osc52.sh)' osc52
define-command -docstring '
clip: Copy the selected text to clipboard by using OSC 52 escape sequence.
Additional support/configuring of terminal may be needed.' \
    -params 0 clip %{ evaluate-commands %sh{
    if printf '%s' "${kak_selection}" | osc52 >/proc/$kak_client_pid/fd/1; then
        echo 'echo -markup {Information}Selection copied.'
    else
        echo 'fail Failed to copy the selection'
    fi
}}
map global user c ':clip<ret>' -docstring 'copy selection to clipboard.'
define-command -docstring '
clip-fn: Copy the filename to clipboard by using OSC 52 escape sequence.
Additional support/configuring of terminal may be needed.' \
    -params 0 clip-fn %{ evaluate-commands %sh{
    if printf '%s' "${kak_bufname}" | osc52 >/proc/$kak_client_pid/fd/1; then
        echo 'echo -markup {Information}Filename copied.'
    else
        echo 'fail Failed to copy the filename'
    fi
}}
map global user C ':clip-fn<ret>' -docstring 'copy filename to clipboard.'
}

define-command -docstring '
mouse [on|off]: Enable/disable mouse.' \
    -shell-script-candidates %{ printf 'on\noff\n' } \
    -params 1 mouse %{ evaluate-commands %sh{
    case "$1" in
        on)
            echo "set-option -add global ui_options terminal_enable_mouse=true"
            ;;
        off)
            echo "set-option -add global ui_options terminal_enable_mouse=false"
            ;;
        *)
            echo "fail Invalid parameter"
            ;;
    esac
}}

hook global ModuleLoaded tmux %{

define-command -docstring '
new [<commands>]: Create a new kakoune client horizontally.
The optional arguments are passed as commands to the new client' \
    -override -params .. -command-completion new %{
    tmux-terminal-vertical kak -c %val{session} -e "%arg{@}"
}
define-command -docstring '
vnew [<commands>]: Similar to :new, but vertically.' \
    -params .. -command-completion vnew %{
    tmux-terminal-horizontal kak -c %val{session} -e "%arg{@}"
}
define-command -docstring '
tnew [<commands>]: Similar to :new, but on a new tab.' \
    -params .. -command-completion tnew %{
    tmux-terminal-window -a kak -c %val{session} -e "%arg{@}"
}

define-command -docstring '
smart-split: Split the tmux window vertically when wide enough, otherwise horizontally.' \
    -params .. -command-completion smart-split %{ evaluate-commands %sh{
    if [ "${kak_window_width}" -ge 180 ]; then
        comm=vnew
    else
        comm=new
    fi
    for x in "$@"; do
        comm="${comm} %{${x}}"
    done
    printf %s "${comm}"
}}
map global normal <c-s-F9> ':smart-split b %val{bufname} \; select %val{selection_desc}<ret>'
map global normal <c-F9> ':tnew b %val{bufname} \; select %val{selection_desc}<ret>'

} # End of ModuleLoaded tmux
