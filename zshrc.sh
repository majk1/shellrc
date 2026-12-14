# zsh

# import profile.d, except the scripts that are slow and useless in a terminal:
#  - im-config_wayland.sh: its real work is commented out, it only parses its config with ~30 grep/head
#    forks and logs 3 lines to the journal on every shell start (100-150 ms)
#  - debuginfod.sh: only sets DEBUGINFOD_URLS for gdb, with ~8 forks (~20 ms)
if [[ -d /etc/profile.d ]]; then
	for i in /etc/profile.d/*.sh(N); do
		case ${i:t} in
			im-config_wayland.sh|debuginfod.sh) continue ;;
		esac
		if [[ -r ${i} ]]; then
			. ${i}
		fi
	done
	unset i
fi

typeset -U fpath

if (( $+commands[brew] )); then
	# brew's prefix is the directory above its bin/ (what `brew --prefix` prints), found without running brew
	fpath=("${HOMEBREW_PREFIX:-${commands[brew]:h:h}}/share/zsh/site-functions" ${fpath})
fi

if [[ -d /usr/local/share/zsh-completions ]]; then
	fpath=(/usr/local/share/zsh-completions ${fpath})
fi

if [[ -d ${SCRIPT_BASE_DIR}/zsh-completion ]]; then
	fpath=(${SCRIPT_BASE_DIR}/zsh-completion ${fpath})
fi

if [[ -d ${HOME}/.scripts/zsh-completion ]]; then
	fpath=(${HOME}/.scripts/zsh-completion ${fpath})
fi

zstyle ':completion:*' completer _expand _complete _ignored
zstyle ':completion:*' max-errors 2
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
zstyle :compinstall filename "${HOME}/.zshrc"

# Ubuntu's /etc/zsh/zshrc runs its own compinit before this file, unless skip_global_compinit=1 is set
# in ~/.zshenv. That run is wasted work, as the compinit below runs anyway with the final fpath, so warn
# about it at login. The file is read only when compinit has already run ($(<file) does not fork).
if (( ${+_comps} )) && [[ -z "$skip_global_compinit" && -o login && -r /etc/zsh/zshrc ]] \
		&& [[ "$(</etc/zsh/zshrc)" == *skip_global_compinit* ]]; then
	print -u2 -P "%F{yellow}shellrc:%f /etc/zsh/zshrc has already run compinit, which slows down every zsh start."
	print -u2 -r -- "        To skip it: echo 'skip_global_compinit=1' >> ${ZDOTDIR:-$HOME}/.zshenv"
fi

# The completion dump is kept in its own file: if another compinit with a different fpath (like the one
# above) shared ~/.zcompdump, each would find the other's dump outdated and rebuild it on every start.
# While the dump is valid, compinit -C loads it without scanning fpath and without compaudit. Valid means
# built from the same fpath, and no fpath directory changed since (adding or removing a completion file
# changes its directory's mtime), so new completions are still picked up. Otherwise the dump is rebuilt
# from scratch and compiled, which makes loading it faster.
_shellrc_compdump="${HOME}/.cache/zsh/zcompdump-${ZSH_VERSION}"
[[ -d ${_shellrc_compdump:h} ]] || mkdir -p "${_shellrc_compdump:h}"
_shellrc_compdump_newer_dirs=( ${^fpath}(N-/e:'[[ $REPLY -nt $_shellrc_compdump ]]':) )
autoload -Uz +X compinit
if [[ -s $_shellrc_compdump && -r $_shellrc_compdump.fpath ]] \
		&& [[ "$(<$_shellrc_compdump.fpath)" == "${(j.:.)fpath}" ]] \
		&& (( ${#_shellrc_compdump_newer_dirs} == 0 )); then
	compinit -C -d "$_shellrc_compdump"
else
	command rm -f "$_shellrc_compdump" "$_shellrc_compdump.zwc"
	compinit -u -d "$_shellrc_compdump"
	[[ -s $_shellrc_compdump ]] && zcompile "$_shellrc_compdump"
	print -r -- "${(j.:.)fpath}" >| "$_shellrc_compdump.fpath"
fi
unset _shellrc_compdump_newer_dirs

autoload -U promptinit && promptinit
autoload -U colors && colors
autoload -U +X bashcompinit && bashcompinit

for compfile in ${SCRIPT_BASE_DIR}/bash-completion/*.sh; do
	. ${compfile}
done

export fzf_default_completion="expand-or-complete"
[[ -f ~/.fzf.zsh ]] && . ~/.fzf.zsh

HISTFILE=~/.histfile
HISTSIZE=10000000
SAVEHIST=10000000
setopt appendhistory autocd extendedglob hist_ignore_dups completealiases
unsetopt beep nomatch notify
bindkey -e

bindkey "\e[1~" beginning-of-line    # Home
bindkey "\e[4~" end-of-line          # End
bindkey "\e[5~" beginning-of-history # PageUp
bindkey "\e[6~" end-of-history       # PageDown
bindkey "\e[2~" quoted-insert        # Ins
bindkey "\e[3~" delete-char          # Del
bindkey "\e[5C" forward-word
bindkey "\eOc" emacs-forward-word
bindkey "\e[5D" backward-word
bindkey "\eOd" emacs-backward-word
bindkey "\e\e[C" forward-word
bindkey "\e\e[D" backward-word
# for rxvt
bindkey "\e[7~" beginning-of-line # Home
bindkey "\e[8~" end-of-line       # End
# # for non RH/Debian xterm, can't hurt for RH/Debian xterm
bindkey "\eOH" beginning-of-line
bindkey "\eOF" end-of-line
# # for freebsd console
bindkey "\e[H" beginning-of-line
bindkey "\e[F" end-of-line

bindkey "^[[A" history-search-backward
bindkey "^[[B" history-search-forward

zle -N bash-backward-kill-word
bash-backward-kill-word() {
  local WORDCHARS="${WORDCHARS:s#/#}"
  zle backward-delete-word
}
bindkey '^e' bash-backward-kill-word

autoload -Uz edit-command-line
zle -N edit-command-line
bindkey "^x^e" edit-command-line

type -p dircolors >/dev/null 2>&1
[[ $? -eq 0 ]] && eval $(dircolors -b)

# prompt

setopt PROMPT_SUBST
[[ -z "$PROMPT_DIRECTORY" ]] && PROMPT_DIRECTORY='~'

if [[ "$USER" == "root" ]]; then
	PS1="$(print "%{\e[2m%}╭─\${(r:COLUMNS-2::─:)}%{\e[0m%}\n%{\e[2m%}├─(%{\e[0m%}%{\e[0;31m%}%?%{\e[0m%}:%{\e[1;31m%}%m%{\e[0m%}%{\e[2m%})%{\e[0m%} %{\e[1;36m%}%\$PROMPT_DIRECTORY%{\e[0m%}%{\e[s\e[G\e[\$((COLUMNS-15))C%}%{\e[2;38m%}%y | %T%{\e[0m%}%{\e[u%}\n%{\e[0;32m%}\»%{\e[0m%}") "
else
	PS1="$(print "%{\e[2m%}╭─\${(r:COLUMNS-2::─:)}%{\e[0m%}\n%{\e[2m%}├─(%{\e[0m%}%{\e[0;31m%}%?%{\e[0m%}:%{\e[1;32m%}%n%{\e[0m%}@%{\e[1;33m%}%m%{\e[0m%}%{\e[2m%})%{\e[0m%} \$(getProjectNameInDir .)%{\e[1;36m%}%\$PROMPT_DIRECTORY%{\e[0m%}%{\e[0;35m%}\$(_git_ps1)%{\e[0m%}%{\e[s\e[G\e[\$((COLUMNS-15))C%}%{\e[2;38m%}%y | %T%{\e[0m%}%{\e[u%}\n%{\e[0;32m%}\»%{\e[0m%}") "
fi

precmd() {
	if [[ ! -z "$SESSION_TITLE" ]]; then
		print -Pn "\e]0;${SESSION_TITLE} - %n@%m: %~\a"
	else
		print -Pn "\e]0;%n@%m: %~\a"
	fi
}

# [[ -z $MC_SID ]] && RPROMPT="$(print '%{\e[2;38m%}%y | %T%{\e[0m%}')"

shortPrompt() {
	PROMPT_DIRECTORY='1~'
}

longPrompt() {
	PROMPT_DIRECTORY='~'
}

if [[ ! -d "$SCRIPT_BASE_DIR/utils/z" ]]; then
	if type -p git > /dev/null; then
		git clone --quiet https://github.com/rupa/z.git "$SCRIPT_BASE_DIR/utils/z"
	fi
fi

if [[ ! -d "$SCRIPT_BASE_DIR/utils/zsh-syntax-highlighting" ]]; then
	if type -p git > /dev/null; then
		git clone --quiet https://github.com/zsh-users/zsh-syntax-highlighting.git "$SCRIPT_BASE_DIR/utils/zsh-syntax-highlighting"
	fi
fi

if [[ -e "$SCRIPT_BASE_DIR/utils/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]]; then
	. "$SCRIPT_BASE_DIR/utils/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
fi

typeset -A KK_MAP=(
    gits	'git status --short'
    gitt	'git log --graph --abbrev-commit --all --pretty=format:"%C(red)%h%C(reset) - %C(green)(%ar)%C(reset) %C(auto)%s - %C(bold blue)%an %C(auto)%d"'
	dp		'docker ps -a --format "table {{.ID}}\t{{.Image}}\t{{.Names}}\t{{.Status}}\t{{.Ports}}"'
    kk		'kubectl --context k3s-home '
    kks		'kubectl --context k3s-home get  -o jsonpath="{.status.conditions[0].type} - {.status.conditions[0].reason}:  {.status.conditions[0].message}"'
    nvp		'npm version patch --message "patch version: %s" --tag-version-prefix="v"'
    nvm		'npm version minor --message "minor version: %s" --tag-version-prefix="v"'
    rsc		'rsync -avP'
    rscm	'rsync -avp --remove-source-files'
)

if [[ "$OSTYPE" == darwin* ]]; then
    KK_MAP+=(
    bb		'brew update && brew upgrade --greedy --no-ask && brew cleanup'
    cdis	'caffeinate -dis'
    cis		'caffeinate -is'
    )
fi

# Debian, Ubuntu, Raspbian and other Debian based systems
if [[ -r /etc/debian_version ]]; then
    KK_MAP+=(
    au		'sudo apt update && sudo apt full-upgrade -y && sudo apt clean'
    )
fi

__kk_replace() {
    if [[ -n ${KK_MAP[$BUFFER]+_} ]]; then
        BUFFER="${KK_MAP[$BUFFER]}"
        CURSOR=${#BUFFER}
    elif (( $+widgets[fzf-completion] )); then
        if [[ "$fzf_default_completion" == "__kk_replace" || "$fzf_default_completion" == "fzf-completion" || -z "$fzf_default_completion" ]]; then
            fzf_default_completion="expand-or-complete"
        fi
        zle fzf-completion
    else
        zle expand-or-complete
    fi
}

zle -N __kk_replace
bindkey '^I' __kk_replace

print_kkmap() {
	printf '%-15s %s\n' SHORTCUT COMMAND; printf '%-15s %s\n' ----- -----; for k in "${(@ko)KK_MAP}"; do printf '%-15s %s\n' "$k" "${KK_MAP[$k]}"; done
}

__get_docker_contexts() {
        docker context ls --format '{{.Name}}' 2>/dev/null | grep -v -E 'default'
}

__get_docker_context_host() {
        if $(__get_docker_contexts | grep -q $1); then
                docker context inspect $1 | jq -r '.[].Endpoints.docker.Host'
        else
                echo "Docker context not found: $1" >&2
                return 1
        fi
}

dhost() {
        DOCKER_HOST=$(__get_docker_context_host $1)
        RET=$?
        if [ $RET -eq 0 ]; then
                echo "Docker context activated with host: $DOCKER_HOST"
                export DOCKER_HOST
        fi
        return $RET
}

_dhost() {
        local -a contexts
        contexts=()
        contexts+=($(__get_docker_contexts))

        _arguments '1:context:->context' && return 0

        case $state in
                context)
                        _describe 'context' contexts
                ;;
        esac
}

compdef _dhost dhost

## custom completion cache helpers

_custom_comp_ttl_minutes=$(( 24 * 60 ))
_custom_comp_cache_dir="${HOME}/.cache/custom-completions"
[[ -d $_custom_comp_cache_dir ]] || mkdir -p "$_custom_comp_cache_dir"

# stale: missing, empty or older than the TTL; the glob qualifiers check the size (L+0) and the age
# in minutes (mm-) without forking stat and date
_custom_comp_is_stale() {
	local -a fresh
	fresh=( $1(N.L+0mm-$_custom_comp_ttl_minutes) )
	(( ${#fresh} == 0 ))
}

typeset -A custom_completions
#custom_completions+=(
#	item	"item completion zsh command to execute"
#)

load_custom_completions() {
  local name file
  for name in ${(k)custom_completions}; do
    file="$_custom_comp_cache_dir/$name.zsh"
    _custom_comp_is_stale "$file" && eval "${custom_completions[$name]}" > $file
    [[ -s $file ]] && source "$file"
  done
}
