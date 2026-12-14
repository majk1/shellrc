
# IntelliJ IDEA

if [[ -z "$SHOW_IDEA_PROJECT_PROMPT" ]]; then
    export SHOW_IDEA_PROJECT_PROMPT=1
fi

# the JetBrains IDE terminals set TERMINAL_EMULATOR (much faster than searching the output of ps)
[[ "$TERMINAL_EMULATOR" == "JetBrains-JediTerm" ]]
export TERMINAL_IN_IDEA=$?

getAbsolutePath () {
    if [[ -z "$1" ]]; then
        echo "/"
        return 0
    fi
    RELATIVE_DIR="$1"
    if [[ -f "$1" ]]; then
        RELATIVE_DIR="$(dirname "${RELATIVE_DIR}")"
    fi
    echo "$(cd "${RELATIVE_DIR}"; pwd)"
    return 0
}

# prints "{project name} " for the nearest directory upwards that has .idea/.name or an *.iml file
# runs on every prompt, so it walks up the directories in a loop, without subshells
getProjectNameInDir () {
    [[ ${SHOW_IDEA_PROJECT_PROMPT} -eq 0 ]] && return 1
    # an unmatched *.iml has to stay a literal word in zsh too, not an error
    [[ -n "$ZSH_VERSION" ]] && setopt localoptions nonomatch
    local dir iml name
    if [[ -z "$1" ]]; then
        dir="/"
    elif [[ "$1" == "." ]]; then
        dir="$PWD"
    else
        dir="$(getAbsolutePath "$1")"
    fi
    while true; do
        if [[ -f "${dir}/.idea/.name" ]]; then
            read -r name < "${dir}/.idea/.name"
            echo -n "{${name}} "
            return 0
        fi
        for iml in "${dir}"/*.iml; do
            if [[ -f "$iml" ]]; then
                name="${iml##*/}"
                echo -n "{${name%.iml}} "
                return 0
            fi
            break
        done
        [[ -z "$dir" || "$dir" == "/" ]] && return 1
        dir="${dir%/*}"
    done
}

if [[ "$OSTYPE" == darwin* ]]; then
    idea_open() {
        open -b com.jetbrains.intellij "$@"		
    }	
fi

ij-config-hide-py-scientific-toolwindow() {
    if [[ -d ".idea" ]]; then
        if [[ -f ".idea/other.xml" ]]; then
            echo "Editing .idea/other.xml is not supported yet" >&2
        else
            cat <<-EOF > .idea/other.xml
<?xml version="1.0" encoding="UTF-8"?>
<project version="4">
  <component name="PySciProjectComponent">
    <option name="PY_MATPLOTLIB_IN_TOOLWINDOW" value="false" />
  </component>
</project>
EOF
        fi
    else
        echo "Not an IntelliJ Idea project directory" >&2
    fi
}
