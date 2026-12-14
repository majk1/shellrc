
alias ls='ls --color'
alias fixcrlf='sed -i "s/^M$//"'
alias netsh-portproxy='netsh interface portproxy'

MAIN_GROUP=$(id -gn "$USER")
export MAIN_GROUP

update_terminal_cwd() {
    echo -ne "\e]0;CYGWIN [${PWD}]\a"
}
