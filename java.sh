
# JAVA

if [[ "$OSTYPE" == darwin* ]]; then
    # The JDK homes below are looked up on every shell start, so this is done with globs instead of
    # find | sort | tail, and the helpers return their result in _java_vm_dir instead of a $(...) subshell.

    # sets _java_vm_dir to the last of its arguments that exists: given the matches of a glob, this is
    # what find | sort | tail -n 1 would print (an unmatched glob stays a literal word, which does not exist)
    __java_vm_last() {
        local candidate
        _java_vm_dir=""
        for candidate in "$@"; do
            if [[ -e "$candidate" || -L "$candidate" ]]; then
                _java_vm_dir="$candidate"
            fi
        done
    }

    # sets _java_vm_dir to the Contents/Home of the last JDK of version $1 (openjdk-$1*, jdk-$1*, or
    # Oracle's old jdk1.$1.0_xx.jdk), or of openjdk.jdk if $1 is empty; to "" if there is none
    __java_home() {
        [[ -n "$ZSH_VERSION" ]] && setopt localoptions nonomatch
        local vms=/Library/Java/JavaVirtualMachines
        if [[ -z "$1" ]]; then
            __java_vm_last "${vms}/openjdk.jdk"
        else
            __java_vm_last "${vms}/openjdk-${1}"*
            [[ -z "$_java_vm_dir" ]] && __java_vm_last "${vms}/jdk-${1}"*
            [[ -z "$_java_vm_dir" ]] && __java_vm_last "${vms}/jdk1.${1}."*
        fi
        if [[ -d "$_java_vm_dir" ]]; then
            _java_vm_dir="${_java_vm_dir}/Contents/Home"
        else
            _java_vm_dir=""
        fi
    }

    # like __java_home, for GraalVM version $1 (graalvm-ce-$1*, graalvm-*-$1*)
    __graalvm_home() {
        [[ -n "$ZSH_VERSION" ]] && setopt localoptions nonomatch
        local vms=/Library/Java/JavaVirtualMachines
        __java_vm_last "${vms}/graalvm-ce-${1}"*
        [[ -z "$_java_vm_dir" ]] && __java_vm_last "${vms}/graalvm-"*"-${1}"*
        if [[ -d "$_java_vm_dir" ]]; then
            _java_vm_dir="${_java_vm_dir}/Contents/Home"
        else
            _java_vm_dir=""
        fi
    }

    function java_home() {
        __java_home "$1"
        echo "$_java_vm_dir"
    }

    function graalvm_home() {
        __graalvm_home "$1"
        echo "$_java_vm_dir"
    }

    # Java 7 is looked up like the others: /usr/libexec/java_home -v1.7 returns the default JDK when
    # there is no Java 7, so java7 would silently switch to a different version
    for _java_version in 7 8 9 11 16 17 18 21; do
        __java_home "$_java_version"
        export "JAVA_${_java_version}_HOME=${_java_vm_dir}"
    done
    __java_home
    export JAVA_LATEST_HOME="$_java_vm_dir"
    for _java_version in 19 21 22; do
        __graalvm_home "$_java_version"
        export "GRAALVM_${_java_version}_HOME=${_java_vm_dir}"
    done
    unset _java_version _java_vm_dir

    if [[ -z "$JAVA_HOME" ]]; then
        export JAVA_HOME=${JAVA_LATEST_HOME}
    fi

    alias java7='export JAVA_HOME=${JAVA_7_HOME}'
    alias java8='export JAVA_HOME=${JAVA_8_HOME}'
    alias java9='export JAVA_HOME=${JAVA_9_HOME}'
    alias java11='export JAVA_HOME=${JAVA_11_HOME}'
    alias java16='export JAVA_HOME=${JAVA_16_HOME}'
    alias java17='export JAVA_HOME=${JAVA_17_HOME}'
    alias java18='export JAVA_HOME=${JAVA_18_HOME}'
    alias java21='export JAVA_HOME=${JAVA_21_HOME}'

    function graalvm19() {
        export JAVA_HOME=${GRAALVM_19_HOME}
        export PATH=${GRAALVM_19_HOME}/bin:$PATH
    }

    function graalvm21() {
        export JAVA_HOME=${GRAALVM_21_HOME}
        export PATH=${GRAALVM_21_HOME}/bin:$PATH
    }

    function graalvm22() {
        export JAVA_HOME=${GRAALVM_22_HOME}
        export PATH=${GRAALVM_22_HOME}/bin:$PATH
    }
    
    alias java_list='/usr/libexec/java_home -V'
fi

export JAVA_OPTS="-Djavax.servlet.request.encoding=UTF-8 -Dfile.encoding=UTF-8"

jvisualvm-jboss() {
    JBOSS_HOME="$1"
    shift
    
    if [[ ! -d "$JBOSS_HOME" ]]; then
        echo "Usage: jvisualvm-jboss <JBOSS HOME> [optional arguments to pass to jvisualvm]" >&2
    else
        jvisualvm --cp:a "${JBOSS_HOME}/bin/client/jboss-cli-client.jar" -J-Dmodule.path="${JBOSS_HOME}/modules/" "$@" 
    fi
}

wildfly-pid() {
    NODENAME="$1"
    if [[ -z "$NODENAME" ]]; then
        ps ax | awk '/-D\[Server|-D\[Standalone/ {pid=$1; name=$6; if (index(name, "Standalone")) { name="Standalone" } else { split(name, arr, ":"); name=substr(arr[2], 0, length(arr[2])-1) }; print pid " " name}'
    elif [[ "$NODENAME" == "-h" ]]; then
        cat <<-EOF >&2
		Usage: wildfly-pid [jboss.node.name]
		if node name is not defined, then every wildfly node will be listed in format:
		<pid> <node name>
		EOF
	else
		ps ax | awk "/-D\[Server:${NODENAME}/ {pid=\$1; name=\$6; split(name, arr, \":\"); name=substr(arr[2], 0, length(arr[2])-1); print pid \" \" name}"
	fi        
}

alias jmemstat="${SCRIPT_BASE_DIR}/utils/jmemstat.sh"
