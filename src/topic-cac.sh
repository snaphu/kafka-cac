#!/bin/bash

################################################################################
# Required Commands
################################################################################
DIRNAME="/usr/bin/dirname"
REALPATH="/usr/bin/realpath"
RM="/bin/rm"

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]
then
    COMMON_FUNCS="$("${REALPATH}" "$("${DIRNAME}" "${0}")")/common.sh"
    # shellcheck disable=SC1090
    source "${COMMON_FUNCS}" || exit 1
fi

################################################################################
# Pre-flight checks
################################################################################
PREFLIGHT=0
for CMND in "${DIRNAME}" "${REALPATH}" "${RM}"
do
    if [ ! -x "${CMND}" ]
    then
        printFailure "Unable locate or execute" "${CMND}"
        PREFLIGHT=1
    else
        printSuccess "Found and usable" "${CMND}"
    fi
done

if [ "${PREFLIGHT}" -eq "1" ]
then
    printFailure "Pre-flight checks failed. Cannot continue." "Pre-flight"
    exit 1
fi    

################################################################################
# Main Program
# GLOBALS:
#   None
# ARGUMENTS:
#   None
# OUTPUTS:
#   None
# RETURN:
#   0 - Success
#   1 - Failure occurred
################################################################################
function main() {
    if [ "$1" = "bats" ]
    then
        return 0
    fi

    # Determine sleep time, defaulting to 10 minutes.
    SLEEP=${TOPIC_CAC_SLEEP_TIME:-600}
    printInfo "Sleep time configured at ${SLEEP} seconds" "Main"

    CONTINUE=0
    trap CONTINUE=1 SIGTERM

    while [ "${CONTINUE}" -eq "0" ]
    do
        # Execute ansible here to apply the configuration.

        /bin/sleep "${SLEEP}"
    done

    return 0
}

################################################################################
# Entrypoint Code
################################################################################
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]
then
    printInfo "Entering main program loop"
    main "$@"
    exit $?
else
    printInfo "Skipping main program loop"
fi
