#!/bin/bash
#
# Copyright © 2024-2026 Brian Cheeseman
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program.  If not, see <http://www.gnu.org/licenses/>.

TEXT_NORM="\e[0m"

TEXT_GRN="\e[0;32m"

TEXT_BOLD_RED="\e[1;31m"
TEXT_BOLD_YEL="\e[1;33m"
TEXT_BOLD_GRN="\e[1;32m"

function displayOutput() {
    echo -e "$(date +%Y%m%d-%H:%M:%S) $*"
}

################################################################################
# Print a message with informational relevance
# GLOBALS:
#   None
# ARGUMENTS:
#   $1 - Message
#   $2 - Job Filename (optional)
# OUTPUTS:
#   Write message to stdout
# RETURN:
#   0 always.
################################################################################
function printInfo {
    MSG="${1}"
    JOB=$(basename "${2}" .job)
    if [ ! "${JOB}" = "" ]
    then
        MSG="${JOB}: ${MSG}"
    fi
    displayOutput "${TEXT_NORM}\u25b6 ${MSG}${TEXT_NORM}"

    return 0
}

################################################################################
# Print a message with warning relevance
# GLOBALS:
#   None
# ARGUMENTS:
#   $1 - Message
#   $2 - Job Filename (optional)
# OUTPUTS:
#   Write message to stdout
# RETURN:
#   0 always.
################################################################################
function printWarning {
    MSG="${1}"
    JOB=$(basename "${2}" .job)
    if [ ! "${JOB}" = "" ]
    then
        MSG="${JOB}: ${MSG}"
    fi
    displayOutput "${TEXT_BOLD_YEL}\u26a0 ${MSG}${TEXT_NORM}"

    return 0
}

################################################################################
# Print a message indicating a success condition
# GLOBALS:
#   None
# ARGUMENTS:
#   $1 - Message
#   $2 - Job Filename (optional)
# OUTPUTS:
#   Write message to stdout
# RETURN:
#   0 always.
################################################################################
function printSuccess {
    MSG="${1}"
    JOB=$(basename "${2}" .job)
    if [ ! "${JOB}" = "" ]
    then
        MSG="${JOB}: ${MSG}"
    fi
    displayOutput "${TEXT_BOLD_GRN}\u2714${TEXT_GRN} ${MSG}${TEXT_NORM}"

    return 0
}

################################################################################
# Print a message indicating a failed condition
# GLOBALS:
#   None
# ARGUMENTS:
#   $1 - Title
#   $2 - Job Filename (optional)
# OUTPUTS:
#   Write message to stdout
# RETURN:
#   0 always.
################################################################################
function printFailure {
    MSG="${1}"
    JOB=$(basename "${2}" .job)
    if [ ! "${JOB}" = "" ]
    then
        MSG="${JOB}: ${MSG}"
    fi
    displayOutput "${TEXT_BOLD_RED}\u2718 ${MSG}${TEXT_NORM}"

    return 0
}

################################################################################
# Print a header appropriate for the beginning of a files processing
# GLOBALS:
#   None
# ARGUMENTS:
#   $1 - Title
# OUTPUTS:
#   Write message to stdout
# RETURN:
#   0 always.
################################################################################
function printHeader {
    displayOutput " "
    displayOutput "********************************************************************************"
    displayOutput "${1}"

    return 0
}

################################################################################
# Print a footer appropriate for the completion of a files processing
# GLOBALS:
#   None
# ARGUMENTS:
#   Test/Check name to print
# OUTPUTS:
#   Write message to stdout
# RETURN:
#   0 always.
################################################################################
function printFooter {
    displayOutput " "

    return 0
}
