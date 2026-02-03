#!/usr/bin/env bats

load helpers/bats-mock/stub
load "${BATS_TEST_DIRNAME}"/../src/common.sh

setup() {
    _DATE_ARGS='+%Y%m%d-%H:%M:%S'
    stub date \
        "${_DATE_ARGS} : echo '20260203-00:00:00'" \
        "${_DATE_ARGS} : echo '20260203-00:00:01'" \
        "${_DATE_ARGS} : echo '20260203-00:00:02'" \
        "${_DATE_ARGS} : echo '20260203-00:00:03'" \
        "${_DATE_ARGS} : echo '20260203-00:00:04'" \
        "${_DATE_ARGS} : echo '20260203-00:00:05'"
}

teardown() {
    unstub date || true
}

@test "COMMON: printHeader - No parameters" {
    run printHeader

    [ "${status}" -eq 0 ]
    [ "${lines[0]}" == "20260203-00:00:00  " ]
    [ "${lines[1]}" == "20260203-00:00:01 ********************************************************************************" ]
    [ "${lines[2]}" == "20260203-00:00:02 " ]
}

@test "COMMON: printHeader - 1 parameter" {
    run printHeader "Test"

    [ "${status}" -eq 0 ]
    [ "${lines[0]}" == "20260203-00:00:00  " ]
    [ "${lines[1]}" == "20260203-00:00:01 ********************************************************************************" ]
    [ "${lines[2]}" == "20260203-00:00:02 Test" ]
}

@test "COMMON: printHeader - 2 parameters" {
    run printHeader "One" "Two"

    [ "${status}" -eq 0 ]
    [ "${lines[0]}" == "20260203-00:00:00  " ]
    [ "${lines[1]}" == "20260203-00:00:01 ********************************************************************************" ]
    [ "${lines[2]}" == "20260203-00:00:02 One" ]
}

@test "COMMON: printInfo - No parameters" {
    run printInfo

    EXPECTED=$(echo -e "\e[0m\u25b6 \e[0m")
    [ "${status}" -eq 0 ]
    [ "${lines[0]}" == "20260203-00:00:00 ${EXPECTED}" ]
}

@test "COMMON: printInfo - 1 parameter" {
    run printInfo "Test"

    EXPECTED=$(echo -e "\e[0m\u25b6 Test\e[0m")
    [ "${status}" -eq 0 ]
    [ "${lines[0]}" = "20260203-00:00:00 ${EXPECTED}" ]
}

@test "COMMON: printInfo - 2 parameters, leading dot" {
    run printInfo "Test" "./file.job"

    EXPECTED=$(echo -e "\e[0m\u25b6 file: Test\e[0m")
    [ "${status}" -eq 0 ]
    [ "${lines[0]}" = "20260203-00:00:00 ${EXPECTED}" ]
}

@test "COMMON: printWarning - No parameters" {
    run printWarning

    EXPECTED=$(echo -e "\e[1;33m\u26a0 \e[0m")
    [ "${status}" -eq 0 ]
    [ "${lines[0]}" = "20260203-00:00:00 ${EXPECTED}" ]
}

@test "COMMON: printWarning - 1 parameter" {
    run printWarning "Test"

    EXPECTED=$(echo -e "\e[1;33m\u26a0 Test\e[0m")
    [ "${status}" -eq 0 ]
    [ "${lines[0]}" = "20260203-00:00:00 ${EXPECTED}" ]
}

@test "COMMON: printWarning - 2 parameters, leading dot" {
    run printWarning "Test" "./file.job"

    EXPECTED=$(echo -e "\e[1;33m\u26a0 file: Test\e[0m")
    [ "${status}" -eq 0 ]
    [ "${lines[0]}" = "20260203-00:00:00 ${EXPECTED}" ]
}

@test "COMMON: printSuccess - No parameters" {
    run printSuccess

    EXPECTED=$(echo -e "\e[1;32m\u2714\e[0;32m \e[0m")
    [ "${status}" -eq 0 ]
    [ "${lines[0]}" = "20260203-00:00:00 ${EXPECTED}" ]
}

@test "COMMON: printSuccess - 1 parameter" {
    run printSuccess "Test"

    EXPECTED=$(echo -e "\e[1;32m\u2714\e[0;32m Test\e[0m")
    [ "${status}" -eq 0 ]
    [ "${lines[0]}" = "20260203-00:00:00 ${EXPECTED}" ]
}

@test "COMMON: printSuccess - 2 parameters, leading dot" {
    run printSuccess "Test" "./file.job"

    EXPECTED=$(echo -e "\e[1;32m\u2714\e[0;32m file: Test\e[0m")
    [ "${status}" -eq 0 ]
    [ "${lines[0]}" = "20260203-00:00:00 ${EXPECTED}" ]
}

@test "COMMON: printSuccess - 2 parameters, no leading dot" {
    run printSuccess "Test" "file.job"

    EXPECTED=$(echo -e "\e[1;32m\u2714\e[0;32m file: Test\e[0m")
    [ "${status}" -eq 0 ]
    [ "${lines[0]}" = "20260203-00:00:00 ${EXPECTED}" ]
}

@test "COMMON: printFailure - No parameters" {
    run printFailure

    EXPECTED=$(echo -e "\e[1;31m\u2718 \e[0m")
    [ "${status}" -eq 0 ]
    [ "${lines[0]}" = "20260203-00:00:00 ${EXPECTED}" ]
}

@test "COMMON: printFailure - 1 parameter" {
    run printFailure "Test"

    EXPECTED=$(echo -e "\e[1;31m\u2718 Test\e[0m")
    [ "${status}" -eq 0 ]
    [ "${lines[0]}" = "20260203-00:00:00 ${EXPECTED}" ]
}

@test "COMMON: printFailure - 2 parameters, leading dot" {
    run printFailure "Test" "./file.job"

    EXPECTED=$(echo -e "\e[1;31m\u2718 file: Test\e[0m")
    [ "${status}" -eq 0 ]
    [ "${lines[0]}" = "20260203-00:00:00 ${EXPECTED}" ]
}

@test "COMMON: printFailure - 2 parameters, no leading dot" {
    run printFailure "Test" "file.job"

    EXPECTED=$(echo -e "\e[1;31m\u2718 file: Test\e[0m")
    [ "${status}" -eq 0 ]
    [ "${lines[0]}" = "20260203-00:00:00 ${EXPECTED}" ]
}

@test "COMMON: printFooter" {
    run printFooter

    [ "${status}" -eq 0 ]
    [ "${lines[0]}" = "20260203-00:00:00  " ]
}
