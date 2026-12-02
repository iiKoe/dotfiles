# Per-user install locations (exported so scripts and child processes can use them too)
export LOCAL_BIN=$HOME/.local/bin
export LOCAL_LIB=$HOME/.local/lib
export LOCAL_OPT=$HOME/.local/opt
export LOCAL_SRC=$HOME/.local/src

hash -d local_bin=$LOCAL_BIN
hash -d local_lib=$LOCAL_LIB
hash -d local_opt=$LOCAL_OPT
hash -d local_src=$LOCAL_SRC

# path is tied to PATH; -U deduplicates (like prepend_path)
typeset -U path
path=(
  $LOCAL_BIN
  $path
)

typeset -xTU LD_LIBRARY_PATH ld_library_path :
ld_library_path=(
  $ld_library_path
)

export TZ=Europe/Amsterdam

#hash -d lo="~/"
export CCACHE_DIR="~/.ccache"

# I need this for tmux to detect utf8 support
export LANG=en_US.UTF-8

# Default editor
export EDITOR=nvim VISUAL=nvim

# Populate LS_COLORS so ls and the completion menu are colorized
if (( $+commands[dircolors] )); then
  eval "$(dircolors -b)"
fi

#
# Helpers
#
lfc() {
  cd "$(command lf -print-last-dir "$@")"
}

gcb() {
  local branch
  branch=$(git branch --sort=-committerdate | fzf | tr -d '[:space:]')
  [[ -n $branch ]] && git checkout $branch
}

gitroot() {
  git rev-parse --show-toplevel
}

gogitroot() {
  local d
  d=$(gitroot) || return
  cd $d
}

# Dynamic named directory: ~[git] expands to the git root
_git_dir_name() {
  emulate -L zsh
  case $1 in
    (n)  # name -> path
      [[ $2 == git ]] || return 1
      local root
      root=$(gitroot 2>/dev/null) || return 1
      reply=($root)
      ;;
    (c)  # completion: offer "git" after ~[ and close with ] instead of a space
      local expl
      _wanted dynamic-dirs expl 'dynamic directory name' compadd -S ']' git
      return
      ;;
    (*) return 1 ;;
  esac
}
typeset -gaU zsh_directory_name_functions
zsh_directory_name_functions+=(_git_dir_name)

if [[ -o interactive ]]; then
  bindkey -e

  # History (bash-like: per-pane memory, shared file, histrel to sync)
  HISTFILE=~/.histfile
  HISTSIZE=1000000
  SAVEHIST=1000000
  setopt appendhistory inc_append_history hist_ignore_all_dups
  setopt extendedglob interactivecomments
  setopt auto_pushd pushd_ignore_dups pushd_silent autocd
  setopt hist_reduce_blanks hist_ignore_space

  REPORTTIME=10

  histrel() { fc -p; fc -R $HISTFILE }

  setopt PROMPT_SUBST
  PROMPT='%F{green}%n@${WSL_DISTRO_NAME:-%m}:%F{blue}%~%f
  %F{magenta}>%f '

  # Git status (right prompt): [exit] repo@branch *unstaged +staged ?untracked
  # Colors: repo=%F{179} dim gold, @=%F{8} grey, branch=%F{37} dim cyan
  autoload -Uz vcs_info
  zstyle ':vcs_info:*' enable git
  zstyle ':vcs_info:git:*' check-for-changes true
  zstyle ':vcs_info:git:*' formats '%F{8}@%F{37}%b%f%u%c'
  zstyle ':vcs_info:git:*' stagedstr '%F{green}+%f'
  zstyle ':vcs_info:git:*' unstagedstr '%F{yellow}*%f'
  zstyle ':vcs_info:git:*' actionformats '%F{8}@%F{37}%b%f (%a)'

  precmd() {
    local exitcode=$? rp=
    vcs_info

    # 130 = Ctrl+C; skip — not a meaningful failure
    if (( exitcode )) && (( exitcode != 130 )); then
      rp=$'%F{red}['${exitcode}$']%f'
    fi

    if [[ -n ${vcs_info_msg_0_} ]]; then
      local top git_extra=
      top=$(command git rev-parse --show-toplevel 2>/dev/null)
      if [[ -n $top ]]; then
        if [[ -n $(command git -C $top ls-files --others --exclude-standard 2>/dev/null | head -1) ]]; then
          git_extra='%F{red}?%f'
        fi
        [[ -n $rp ]] && rp+=' · '
        rp+=$'%F{179}'${top:t}$'%f'"${vcs_info_msg_0_}${git_extra}"
      fi
    fi

    RPROMPT=$rp
  }

  # Useful aliases
  alias vim=nvim
  alias v=nvim

  # Open a file in the parent Neovim (when nested in its :terminal), in the previous window.
  nvim-remote-open() {
    [[ -n $NVIM ]] || { print -u2 'no remote neovim instance found'; return 1 }
    local p=${1:A}  # absolute path, so Neovim's cwd doesn't matter
    p=${p//\'/\'\'} # escape for a Vim single-quoted string
    p=${p//</<lt>}  # escape for --remote-send key notation
    nvim --server $NVIM --remote-send "<C-\\><C-N><C-W>p:execute 'edit ' .. fnameescape('$p')<CR>"
  }
  alias ro=nvim-remote-open

  alias gis='git status'
  alias gil='git log'
  alias gils='git log --oneline'
  alias gid='git diff'
  alias gim='git -v commit'
  alias gib='git branch --sort=-committerdate'
  alias gadd='git add'
  alias gr=gogitroot

  #alias lo='cd ~lo'
  alias ls='ls --color=auto'
  alias grep='grep --color=auto'
  alias ll='ls --color=auto'

  # Global aliases: expand anywhere on the command line
  alias -g L='| less -R'
  alias -g B='| bat'
  alias -g G='| rg'
  alias -g C='|& osc -n' # |& = stdout + stderr (zsh shorthand for 2>&1 |)
  alias -g NE='2>/dev/null'

  # Completions
  # Native zsh: selectable dropdown on first Tab
  zstyle ':completion:*' menu select=1 select=long-list
  zstyle ':completion:*' list-prompt ''
  zstyle ':completion:*' select-prompt ''
  zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
  zstyle ':completion:*' use-cache
  zstyle ':completion:*' cache-path ~/.cache/zsh
  zstyle ':completion:*' group-names ''
  zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
  zstyle ':completion:*' rehash true
  zstyle ':completion:*:descriptions' format '%F{8}-- %d --%f'
  zstyle ':completion:*' completer _complete _match _approximate
  zstyle ':completion:*:approximate:*' max-errors 1 numeric

  autoload -Uz compinit
  zcompdump=${ZDOTDIR:-$HOME}/.zcompdump
  if [[ -f $zcompdump ]] && [[ -n ${zcompdump}(#qN.mh-24) ]]; then
    compinit -C -d $zcompdump
  else
    compinit -d $zcompdump
  fi

  # fzf: interactive dropdown on Tab (uses fzf's built-in zsh integration, cached)
  if (( $+commands[fzf] )); then
    export FZF_COMPLETION_TRIGGER=**
    export FZF_COMPLETION_OPTS='--border --height 40%'
    fzf_cache=${XDG_CACHE_HOME:-$HOME/.cache}/zsh/fzf.zsh
    if [[ ! -s $fzf_cache || $commands[fzf] -nt $fzf_cache ]]; then
      mkdir -p ${fzf_cache:h}
      fzf --zsh >| $fzf_cache
    fi
    source $fzf_cache
    unset fzf_cache
  fi

  # Ctrl+Left/Right: move by word
  bindkey '^[[1;5D' backward-word
  bindkey '^[[1;5C' forward-word

  # Prefix history search: type a prefix, then Up/Down cycles matching history
  autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
  zle -N up-line-or-beginning-search
  zle -N down-line-or-beginning-search
  bindkey '^[[A' up-line-or-beginning-search
  bindkey '^[[B' down-line-or-beginning-search

  # Ctrl-X Ctrl-E: edit the current command line in $EDITOR
  autoload -Uz edit-command-line
  zle -N edit-command-line
  bindkey '^X^E' edit-command-line

  # zmv: pattern-based batch rename/copy/link (e.g. zmv '(*).txt' '$1.md')
  autoload -Uz zmv
  alias zcp='zmv -C'
  alias zln='zmv -L'

  # Ctrl-N: run lfc (overrides default down-history)
  lfc-line() {
    zle backward-kill-line
    BUFFER=lfc
    zle accept-line
  }
  zle -N lfc-line
  bindkey '^N' lfc-line

  # Directory stack navigation
  #   Ctrl+Up    rotate to the previous (older) directory
  #   Ctrl+Down  rotate to the next (newer) directory
  #   Ctrl+P     fuzzy-find the stack and cd to the choice

  # Redraw prompt (incl. the git RPROMPT) after a programmatic directory change.
  _dirstack-redraw() {
    precmd
    zle reset-prompt
  }

  # Rotate the stack so the previous directory becomes current (and wraps around).
  dirstack-back() {
    pushd -q +1 2>/dev/null && _dirstack-redraw
  }
  zle -N dirstack-back
  bindkey '^[[1;5A' dirstack-back   # Ctrl+Up

  # Inverse rotation: bring the bottom entry to the top (newer direction).
  dirstack-forward() {
    pushd -q -0 2>/dev/null && _dirstack-redraw
  }
  zle -N dirstack-forward
  bindkey '^[[1;5B' dirstack-forward  # Ctrl+Down

  # Fuzzy-find the stack; cd (not pushd) so the stack order stays intact.
  dirstack-fzf() {
    local dir
    dir=$(dirs -lv | fzf --height 40% --reverse --nth 2.. --prompt 'dir stack> ' \
            --preview 'p=$(echo {} | sed "s/^[[:space:]]*[0-9][0-9]*[[:space:]]*//"); eval ls -la --color=always "$p"' \
            | sed 's/^[[:space:]]*[0-9][0-9]*[[:space:]]*//')
    [[ -n $dir ]] && cd -- $dir
    _dirstack-redraw
  }
  zle -N dirstack-fzf
  bindkey '^P' dirstack-fzf

  #   Ctrl+F: fuzzy-find a file and cd to its containing directory
  # Fuzzy-find a file (rg respects .gitignore); cd into its containing directory.
  # Searching a directory name works too: matching narrows to files under it, and
  # selecting any of them lands you in that directory.
  file-fzf() {
    local file
    file=$(rg --files --hidden --no-messages 2>/dev/null \
            | fzf --height 60% --reverse --prompt 'file> ' \
                  --preview 'bat --color=always --style=numbers --line-range :200 {}')
    [[ -n $file ]] && cd -- ${file:h}
    _dirstack-redraw
  }
  zle -N file-fzf
  bindkey '^F' file-fzf

  # Quickly "yank" and "paste" the path
  YYPP=/u/kortbeek/.yypp
  alias yy="pwd > $YYPP/clip"
  alias yyy="pwd | tee ~/.yypp/clip | osc -n"
  alias pp='cd $(cat $YYPP/clip)'
fi

setopt nomatch
unsetopt beep
