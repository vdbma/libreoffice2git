#!/bin/bash

# TITLE
# Libreoffice ODT to GIT-Friendly

# DESCRIPTION
# Script for converting Libreoffice ODT file format to a git safe format without modifying
# original document

# SEE ALSO
# https://github.com/vdbma/libreoffice2git
# forked and improved from
# https://github.com/timwiel/libreoffice2git

# Author                    vdbma

function checkDependancies {
    #Check required commands are installed
    if ! [ -x "$(command -v unzip)" ]; then
        echo 'Error: unzip is not installed.' >&2
        exit 1
    fi
    if ! [ -x "$(command -v pandoc)" ]; then
        echo 'Error: pandoc is not installed.Install it with\n
        \$ sudo apt install pandoc' >&2
        exit 1
    fi
    if ! [ -x "$(command -v xmllint)" ]; then
        echo 'Error: xmllint is not installed. Install it with\n
        \$ sudo apt install libxml2-utils' >&2
        exit 1
    fi

}



#Specify Usage
function help {
    echo "USAGE:"
    echo "  $PROG_NAME [-hpmt] -x ODT_FILE"
    echo "  $PROG_NAME -z DIR OUT_ODT_FILE"
    echo ""
    echo "    where:
        -p    --pictures         Extract the pictures
        -x    --extract          Input file.odt. Save the full unzipped ODT (includes -p)
        -z    --compress         Saves a new odt file from extracted files.
        -h    --help             show this help text
        -t    --text             produce .txt file of contents
        -m    --md               produce markdown file of contents

    "
    exit 1
}

function parseArgs {
    if [ $# == 0 ]; then
        echo "At least one argument is required, see --help below."
        echo
        help
        exit 1
    fi

    # Transform long options to short ones
    for arg in "$@"; do
        shift
        case "$arg" in
            "--pictures")     set -- "$@" "-p" ;;
            "--extract")      set -- "$@" "-x" ;;
            "--compress")     set -- "$@" "-z" ;;
            "--help")         set -- "$@" "-h" ;;
            "--text")         set -- "$@" "-t" ;;
            "--md")           set -- "$@" "-m" ;;
            *)                set -- "$@" "$arg" ;;
        esac
    done

    # Parse options
    while getopts ":hi:pxzmt" opt; do
        case $opt in
            h)
                help
                exit
                ;;
            p)
                ARG_PICTURES=1
                ;;
            x)
                ARG_EXTRACT=1
                ;;
            z)
                ARG_COMPRESS=1
                ;;
            m)
                ARG_MD=1
                ;;
            t)
                ARG_TXT=1
                ;;
            \?)
                echo "ERROR: Invalid option"
                echo
                help
                exit 1
                ;;
            :)
                echo "ERROR: Option -$OPTARG requires an argument."
                exit 1
                ;;
        esac
    done

    # Collect positional arguments

    if [[ "$ARG_EXTRACT" == 1 && "$ARG_COMPRESS" == 1 ]]; then
        echo "ERROR: Extract and compress are mutually exclusive."
        exit 1
    fi

    shift $((OPTIND - 1))

    if [[ "$ARG_EXTRACT" == 1 ]]; then
        ARG_FILENAME="$1"
    elif [[ "$ARG_COMPRESS" == 1 ]]; then
        ARG_EXTRACTION_DIR="$1"
        ARG_OUTPUT="$2"
    else
        echo "ERROR: Specify either -x or -z."
        help
        exit 1
    fi

    return 0
}

function extract {
    #Recreate the Git Directory
    # - We need to remove and allow commands to add again so that removed pictures, objects, etc. in new revisions are removed from GIT
    echo "Progress:    Creating extraction Directory for ......... $FILE_BASENAME"
    rm -fr $EXTRACTION_DIR
    mkdir -p $EXTRACTION_DIR

    #Unzip the odt file and change to that directory
    if [ $ARG_PICTURES == 1 ]; then
        echo "Progress:    Extracting Pictures ................ $FILE_BASENAME"
        unzip -qo $FILE_BASENAME 'Pictures/*' -d $EXTRACTION_DIR
    fi

    #Unzip the odt file and change to that directory
    if [ $ARG_EXTRACT == 1 ]; then
        echo "Progress:    Unzipping .......................... $FILE_BASENAME"
        unzip -qo $FILE_BASENAME -d $EXTRACTION_DIR
    fi

    #Change to GIT DIR
    cd $EXTRACTION_DIR

    if [ $ARG_MD == 1 ]; then
        #Create raw text formats
        echo "Progress:    Creating markdown file of .......... $FILE_BASENAME"
        pandoc -f odt -i ../$FILE_BASENAME -s -t markdown_strict -o content.md
    fi

    if [ $ARG_TXT == 1 ]; then
        echo "Progress:    Creating text file of .............. $FILE_BASENAME"
        pandoc -f odt -i ../$FILE_BASENAME -s -t plain -o content.txt
    fi

    if [ $ARG_EXTRACT == 1 ]; then
        echo "Progress:    Linting xml from ................... $FILE_BASENAME"
        for f in *.xml; do
            echo $f
            xmllint --format $f --output $f
        done
    fi
    return 0
}

function compress {
    echo "Progress:    Reformatting files in......... $EXTRACTION_DIR"

    tmp_dir=$(mktemp -d)
    echo "$tmp_dir"

    cp -r "$EXTRACTION_DIR"/. "$tmp_dir"/

    find "$tmp_dir" -type f -name '*.xml' -print0 |
    while IFS= read -r -d '' fileName; do
        xmllint --noblanks "$fileName" | tr -d '\n' > "$fileName.tmp"
        mv "$fileName.tmp" "$fileName"
    done

    # Resolve output path before changing directory
    output_file="$(realpath -m "$ARG_FILENAME")"
    rm -f "$output_file"

    echo "Progress:    Compressing files in......... $EXTRACTION_DIR"

    (
        cd "$tmp_dir" || exit 1

        zip -0 "$output_file" mimetype || exit 1
        zip -r "$output_file" . -x mimetype
    )

    result=$?

    rm -rf "$tmp_dir"

    return "$result"
}

function main {

    #Variables
    local ARG_PICTURES=0
    local ARG_MD=0
    local ARG_TXT=0
    local PROG_NAME=$0
    local ARG_EXTRACT=0
    local ARG_COMPRESS=0


    checkDependancies;

    parseArgs "$@";

    echo $ARG_EXTRACT
    echo $ARG_FILENAME

    if [[ "$ARG_EXTRACT" == 1 ]] || [[ "$ARG_COMPRESS" == 1 ]]; then
        #Change to the directory of the file
        cd $(dirname "$ARG_FILENAME")
        FILE_BASENAME=$(basename "$ARG_FILENAME")
        EXTRACTION_DIR="$FILE_BASENAME.extracted"
    fi


    if [[ "$ARG_EXTRACT" == 1 ]]; then
        cd "$(dirname "$ARG_FILENAME")"
        FILE_BASENAME=$(basename "$ARG_FILENAME")
        EXTRACTION_DIR="$FILE_BASENAME.extracted"
        extract

    elif [[ "$ARG_COMPRESS" == 1 ]]; then
        ARG_FILENAME="$ARG_OUTPUT"
        EXTRACTION_DIR="$ARG_EXTRACTION_DIR"
        compress
    fi

    return 0

}

main $@

exit 0
