#!/bin/bash

################################################################################
# Required Commands
################################################################################
BASENAME="/usr/bin/basename"
DIRNAME="/usr/bin/dirname"
REALPATH="/usr/bin/realpath"
DOS2UNIX="/usr/bin/dos2unix"
GREP="/bin/grep"
CUT="/usr/bin/cut"
CAT="/bin/cat"
READLINK="/usr/bin/readlink"
FIND="/usr/bin/find"
SORT="/usr/bin/sort"
HEAD="/usr/bin/head"
TR="/usr/bin/tr"
FFMPEG="/usr/bin/ffmpeg"
RM="/bin/rm"
MKDIR="/bin/mkdir"
MV="/bin/mv"
CURL="/usr/bin/curl"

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
for CMND in ${BASENAME} ${DIRNAME} ${REALPATH} ${DOS2UNIX} ${GREP} ${CUT} ${CAT} ${READLINK} ${FIND} ${SORT} ${HEAD} ${TR} ${FFMPEG} ${RM} ${MKDIR} ${MV} ${CURL}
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
# Get config parameter value
# GLOBALS:
#   None
# ARGUMENTS:
#   1 - Parameter to request
# OUTPUTS:
#   Value of requested parameter.
# RETURN:
#   0 - Parmaeter Valid
#   1 - Parameter Invalid
################################################################################
function getConfigValue() {
    if [ ! -r "${CONFIG_FILE}" ]
    then
        printFailure "Unable to read configuration file '${CONFIG_FILE}'" 'getConfigValue'
        return 1
    fi

    local PARAM
    PARAM="${1}"
    if [ -z "${PARAM}" ]
    then
        printFailure 'No parameter reqeusted' 'getConfigValue'
        return 1
    fi

    local VALUE
    VALUE=$("${GREP}" "^${PARAM}=" "${CONFIG_FILE}" | ${CUT} -d '=' -f 2-)
    if [ -z "${VALUE}" ]
    then
        printFailure 'Parameter reqeusted has no value' 'getConfigValue'
        return 1
    fi

    echo "${VALUE}"
    return 0
}

################################################################################
# Validate job file contents
# GLOBALS:
#   None
# ARGUMENTS:
#   1 - File name to validate
# OUTPUTS:
#   None
# RETURN:
#   0 - Job Valid
#   1 - Job Invalid
################################################################################
function validateJobSyntax() {
    local FILE="${1}"

    if [ ! -r "${FILE}" ]
    then
        printFailure "Unable to read job file" "${FILE}"
        return 1
    fi

    if "${GREP}" '`' "${FILE}"
    then
        printFailure "Job file has command execution" "${FILE}"
        return 1
    fi

    # shellcheck disable=SC2016
    if "${GREP}" '\$(' "${FILE}"
    then
        printFailure "Job file has command execution" "${FILE}"
        return 1
    fi

    local REGEX="^#|^\s*$|^TYPE=|^FILE_NAME=|^TITLE=|^SEASON=|^EPISODE=|^EPISODE_TITLE=|^YEAR=|^TVDB=|^TMDB=|^IMDB="
    FILTERED_JOB_CONTENT=$("${CAT}" "${FILE}" | "${GREP}" -vE "${REGEX}")

    if [ "${FILTERED_JOB_CONTENT}" != "" ]
    then
        printFailure "Extra variables or invalid content found"  "${FILE}"
        return 1
    fi

    return 0
}

function convertJobLineEndings() {
    FILE="${1}"

    if [ ! -r "${FILE}" ]
    then
        printError "Unable to convert line endings on '${FILE}'" "${FILE}"
        return 1
    fi

    printInfo "Converting line endings of job file '${FILE}'" "${FILE}"

    if ! "${DOS2UNIX}" -n "${FILE}" "${FILE}.converted" >/dev/null 2>&1
    then
        printError "Unable to convert file to temp" "${FILE}"
        return 1
    fi

    if ! "${RM}" -f "${FILE}" >/dev/null 2>&1
    then
        printError "Unable to remove original job file" "${FILE}"
        "${RM}" -f "${FILE}.converted"
        return 1
    fi

    if ! "${MV}" "${FILE}.converted" "${FILE}" >/dev/null 2>&1
    then
        printError "Unable to rename converted job file" "${FILE}"
        "${RM}" -f "${FILE}.converted"
        return 1
    fi

    return 0
}

################################################################################
# Load job file into memory
# GLOBALS:
#   None
# ARGUMENTS:
#   1 - Job file name to validate
# OUTPUTS:
#   None
# RETURN:
#   0 - Metadata Valid
#   1 - Metadata Invalid
################################################################################
function loadJobMetadata() {
    local FILE="${1}"

    unset TYPE FILE_NAME TITLE SEASON EPISODE EPISODE_TITLE YEAR TVDB TMDB IMDB

    if "${CAT}" -e "${FILE}" | ${GREP} '\^M' >/dev/null 2>&1
    then
        if ! convertJobLineEndings "${FILE}"
        then
            return 1
        fi
    fi

    if ! validateJobSyntax "${FILE}"
    then
        printFailure "Job file has not validated" "${FILE}"
        return 1
    fi

    # shellcheck disable=SC1090
    source "${FILE}"

    export TYPE FILE_NAME TITLE SEASON EPISODE EPISODE_TITLE YEAR TVDB TMDB IMDB

    return 0
}

################################################################################
# Validate the metadata loaded into memory
# GLOBALS:
#   None
# ARGUMENTS:
#   None
# OUTPUTS:
#   None
# RETURN:
#   0 - Metadata Valid
#   1 - Metadata Invalid
################################################################################
function validateMetadata() {
    local FILE="${1}"

    # Validate TYPE
    if [ "${TYPE}" != "movie" ] && [ "${TYPE}" != "series" ]
    then
        printFailure "Invalid job type found '${TYPE}'" "${FILE}"
        return 1
    fi

    # Validate FILE_NAME
    if ! JOB_MEDIA_DIR=$(getConfigValue "JOB_MEDIA_DIR")
    then
        printFailure "Unable to load job media directory configuration" "${JOB_FILE}"
        return 1
    fi

    if [ ! -r "${JOB_MEDIA_DIR}/${FILE_NAME}" ]
    then
        printFailure "Content file does not exist or cannot be read '${JOB_MEDIA_DIR}/${FILE_NAME}'" "${FILE}"
        return 1
    fi

    # Validate TITLE
    if ! "${GREP}" -q -E "^([0-9a-zA-Z '])*\$" <<< "${TITLE}"
    then
        printFailure "Invalid title found '${TITLE}'" "${FILE}"
        return 1
    fi

    if [ "${TYPE}" = "series" ]
    then
        # Validate SEASON
        if ! "${GREP}" -q -E '^([0-9])*$' <<< "${SEASON}"
        then
            printFailure "Invalid season number found '${SEASON}'" "${FILE}"
            return 1
        fi

        # Validate EPISODE
        if ! "${GREP}" -q -E '^([0-9])*$' <<< "${EPISODE}"
        then
            printFailure "Invalid episode number found '${EPISODE}'" "${FILE}"
            return 1
        fi

        # Validate EPISODE_TITLE
        if ! "${GREP}" -q -E "^([0-9a-zA-Z '])*\$" <<< "${EPISODE_TITLE}"
        then
            printFailure "Invalid title found '${EPISODE_TITLE}'" "${FILE}"
            return 1
        fi
    fi

    # Validate YEAR
    if ! "${GREP}" -q -E '^([0-9]){4}$' <<< "${YEAR}"
    then
        printFailure "Invalid year found '${YEAR}'" "${FILE}"
        return 1
    fi

    return 0
}

################################################################################
# Loads the next job file into memory
# GLOBALS:
#   None
# ARGUMENTS:
#   None
# OUTPUTS:
#   Full path to next job file.
# RETURN:
#   0 - Job loaded
#   1 - Job load failed
################################################################################
function loadNextJobFile() {
    unset JOB_FILE

    local JOB_FILE_DIR
    if ! JOB_FILE_DIR=$(getConfigValue "JOB_QUEUE_DIR")
    then
        printFailure "Unabled to retrieve the job file directory configuration"
        return 1
    fi
    
    JOB_FILE=$("${READLINK}" -f "$("${FIND}" "${JOB_FILE_DIR}" -maxdepth 1 -type f -name "*.job" -printf "%T@ %p\n" 2>/dev/null | "${SORT}" -n | "${CUT}" -d' ' -f2- | "${HEAD}" -n 1)")
    if [ -z "${JOB_FILE}" ]
    then
        printInfo "No Jobs in '${JOB_FILE_DIR}' to process"
        return 1
    fi

    if ! loadJobMetadata "${JOB_FILE}"
    then
        printFailure "Failed calling loadJobMetadata"
        return 1
    fi

    if ! validateMetadata "${JOB_FILE}" 
    then
        printFailure "Failed to validate job metadata"
        return 1
    fi

    printInfo "Loaded job" "${JOB_FILE}"

    export JOB_FILE

    return 0
}

function leadingZeroFill() {
    printf "%0$1d" "$2"
}

function getMediaOutputFileName() {
    local MEDIA_FILE_NAME=""

    case "${TYPE}" in
        "movie")
            if ! MEDIA_FILE_NAME="$(getConfigValue "EMBY_LIBRARY_DIR_MOVIE")"
            then
                printFailure "Cannot determine movie library path" "${JOB_FILE}"
                return 1
            fi

            # Extend path to include path and beginning of file name.
            MEDIA_FILE_NAME="${MEDIA_FILE_NAME}/$("${TR}" '[:lower:]' '[:upper:]' <<< "${TITLE:0:1}")/${TITLE} (${YEAR})/${TITLE} (${YEAR})"

            # Append DB Identifier if available.
            if [ ! -z "${TVDB}" ]
            then
                MEDIA_FILE_NAME="${MEDIA_FILE_NAME} [tvdbid=${TVDB}]"
            elif [ ! -z "${TMDB}" ]
            then
                MEDIA_FILE_NAME="${MEDIA_FILE_NAME} [tmdbid=${TMDB}]"
            elif [ ! -z "${IMDB}" ]
            then
                MEDIA_FILE_NAME="${MEDIA_FILE_NAME} [imdbid=${IMDB}]"
            fi
            ;;
        "series")
            if ! MEDIA_FILE_NAME="$(getConfigValue "EMBY_LIBRARY_DIR_SERIES")"
            then
                printFailure "Cannot determine series library path" "${JOB_FILE}"
                return 1
            fi

            # Extend path to include path and beginning of file name.
            MEDIA_FILE_NAME="${MEDIA_FILE_NAME}/${TITLE} (${YEAR})/Season ${SEASON}/${TITLE} S$(leadingZeroFill 2 "${SEASON}")E$(leadingZeroFill 2 "${EPISODE}") ${EPISODE_TITLE}"

            # Append DB Identifier if available.
            if [ ! -z "${TVDB}" ]
            then
                MEDIA_FILE_NAME="${MEDIA_FILE_NAME} [tvdbid=${TVDB}]"
            elif [ ! -z "${TMDB}" ]
            then
                MEDIA_FILE_NAME="${MEDIA_FILE_NAME} [tmdbid=${TMDB}]"
            elif [ ! -z "${IMDB}" ]
            then
                MEDIA_FILE_NAME="${MEDIA_FILE_NAME} [imdbid=${IMDB}]"
            fi
            ;;
        *)
            echo ""
            printFailure "Unknown media type found '${TYPE}'" "${JOB_FILE}"
            return 1
            ;;
    esac

    echo "${MEDIA_FILE_NAME}.mp4"

    return 0
}

################################################################################
# Convert media file 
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
function covertVideo() {
    JOB_NAME=$("${BASENAME}" "${JOB_FILE}" .job)

    if ! OUTPUT_MEDIA_FILE=$(getMediaOutputFileName)
    then
        printFailure "Unable to generate media output file name" "${JOB_FILE}"
        return 1
    fi

    if ! JOB_MEDIA_DIR=$(getConfigValue "JOB_MEDIA_DIR")
    then
        printFailure "Unable to get job media directory configuration" "${JOB_FILE}"
        return 1
    fi

    if ! TEMP_MEDIA_DIR=$(getConfigValue "TEMP_MEDIA_DIR")
    then
        printFailure "Unable to get temporary media directory configuration" "${JOB_FILE}"
        return 1
    fi
    
    if ! "${FFMPEG}" -y -i "${JOB_MEDIA_DIR}/${FILE_NAME}" -c:v libx265 -c:a copy -preset slow -crf 22 "${TEMP_MEDIA_DIR}/${JOB_NAME}.mp4" >"${TEMP_MEDIA_DIR}/${JOB_NAME}.ffmpeg" 2>&1
    then
        printFailure "Failed to re-encode media content" "${JOB_FILE}"
        return 1
    fi
    "${RM}" "${TEMP_MEDIA_DIR}/${JOB_NAME}.ffmpeg" >/dev/null 2>&1

    OUTPUT_MEDIA_DIR=$("${DIRNAME}" "${OUTPUT_MEDIA_FILE}")
    if [ ! -d "${OUTPUT_MEDIA_DIR}" ]
    then
        printInfo "Creating media output directory '${OUTPUT_MEDIA_DIR}'" "${JOB_FILE}"
        "${MKDIR}" -p "${OUTPUT_MEDIA_DIR}" >/dev/null 2>&1
    fi

    printInfo "Moving output to '${OUTPUT_MEDIA_FILE}'" "${JOB_FILE}"
    if ! "${MV}" "${TEMP_MEDIA_DIR}/${JOB_NAME}.mp4" "${OUTPUT_MEDIA_FILE}" >/dev/null 2>&1
    then
        printFailure "Failed to move re-encoded media to final destination" "${JOB_FILE}"
        return 1
    fi

    printSuccess "Media transcode complete" "${JOB_NAME}"
    return 0
}

################################################################################
# Notify the Emby service that it needs to rescan the library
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
function notifyEmby() {
    if [ -z "${EMBY_SERVER_API_KEY}" ]
    then
        printFailure "Emby API variable set (EMBY_SERVER_API_KEY)" "${JOB_FILE}"
        return 1
    fi

    if ! EMBY_URL="$(getConfigValue "EMBY_SERVER_API_URL")"
    then
        printFailure "Cannot determine Emby server URL" "${JOB_FILE}"
        return 1
    fi

    EMBY_URL="${EMBY_URL}/emby/Library/Refresh"
    
    # Call Emby to update library, we are not concerned if it fails as this is only to refresh the library.
    printInfo "Poking Emby" "${JOB_FILE}"
    "${CURL}" -X POST --header "X-Emby-Token: ${EMBY_SERVER_API_KEY}" "${EMBY_URL}" >/dev/null 2>&1

    return 0
}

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

    CONFIG_FILE=""
    if [ -n "${1}" ]
    then
        CONFIG_FILE="${1}"
    else
        CONFIG_FILE="$("${REALPATH}" "$("${DIRNAME}" "${0}")")/vidproc.conf"
    fi

    if [ ! -r "${CONFIG_FILE}" ]
    then
        printFailure "Unable to load a configuration file '${CONFIG_FILE}'"  "Main"
        return 1
    fi
    export CONFIG_FILE
    printInfo "Using configuration file '${CONFIG_FILE}'" "Main"

    if ! SLEEP=$(getConfigValue "SLEEP_TIME")
    then
        printInfo "Sleep time (SLEEP_TIME) not specified in configuration file, using default" "Main"
        SLEEP=30
        export SLEEP
    else
        printInfo "Sleep time configured at ${SLEEP} seconds" "Main"
    fi

    if ! JOB_COMPLETED_DIR=$(getConfigValue "JOB_COMPLETED_DIR")
    then
        printFailure "Job completed directory not specified in configuration file" "Main"
        return 1
    else
        printInfo "Completed jobs will be moved to '${JOB_COMPLETED_DIR}'" "Main"
    fi

    CONTINUE=0
    trap CONTINUE=1 SIGTERM

    while [ "${CONTINUE}" -eq "0" ]
    do
        if loadNextJobFile
        then
            # Convert Video
            if ! covertVideo
            then
                printFailure "Failed to convert video for job" "${JOB_FILE}" "Main"
                "${MV}" "${JOB_FILE}" "${JOB_FILE}.failed"
                continue
            fi

            # Remove source file
            if ! JOB_MEDIA_DIR=$(getConfigValue "JOB_MEDIA_DIR")
            then
                printFailure "Unable to get job media directory configuration" "${JOB_FILE}" "Main"
                return 1
            fi
            "${RM}" -f "${JOB_MEDIA_DIR}/${FILE_NAME}"

            # Notify EMBY to rescan library
            if ! notifyEmby
            then
                printWarning "Configuration found for Emby intergration." "${JOB_FILE}" "Main"
            fi
            
            # Clean up job file now that we have completed successfully
            if JOB_COMPLETED_DIR=$(getConfigValue "JOB_COMPLETED_DIR")
            then
                "${MV}" "${JOB_FILE}" "${JOB_COMPLETED_DIR}"
            else
                "${RM}" -f "${JOB_FILE}"
            fi
        fi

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


##
## NOTES
##
## Use: ffprobe -i ./samples/dvd.mkv -print_format flat -show_streams 2>/dev/null
## to identify the stream details like resolution for the video in question.
##
## Use: ffmpeg -y -i ./dvd.mkv -c:v libx265 -c:a copy -preset slow -crf 23 dvd-23-slow-audio-copy.mp4
## to re-encode media.