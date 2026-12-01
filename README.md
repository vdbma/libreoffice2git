# libreoffice2git
A bashscript to convert Libreoffice Writer Documents (.odt) to a Git Friendly Format with text based diff available

## Preamble

Libreoffice file formats are ZIP archives with XML files in them containing the content and styles. As ZIP archives are binary files unfortunately Git (and therefore GitHub, GitLab,etc.) won't display a nice diff for them. 

This script provides a work-around in the meantime by creating a folder for each .ODT file and placing within it content that can easily have diff performed on it with good results.

## Features

- Creates a subfolder called <FILENAME.odt.extracted> in the folder the .odt file resides in
- Creates Markdown and Plaintext using pandoc
- Optionally:
  - Exports embeded pictures from the .odt file
  - Exports the whole "flat odt xml" file but tidies the XML using xmllint for easier comparisions
- Performs the reverse operation: From an de-compressed odt -> creates a new odt file.

## Usage

```
$ bash libreoffice2git.sh --help
USAGE:
  libreoffice2git.sh [-hpmt] -x ODT_FILE <location>
  libreoffice2git.sh -z DIR OUT_ODT_FILE

    where:
        -p    --pictures         Extract the pictures
        -x    --extract          Input file.odt. Save the full unzipped ODT (includes -p). location is './' by default
        -z    --compress         Saves a new odt file from extracted files.
        -h    --help             show this help text
        -t    --text             produce .txt file of contents
        -m    --md               produce markdown file of contents
```

Please note that this script requires unzip, pandoc and xmllint to be installed. These are easily installed on Mac (from Homebrew)(e.g. `brew install pandoc`) or Ubuntu (e.g. `apt-get install pandoc`)

## Examples

Extract just markdown and plaintext from resume.odt

```
./libreoffice2git.sh --input resume.odt
```

Extract just markdown and plaintext with pictures from resume.odt

```
./libreoffice2git.sh --pictures --input resume.odt
```

Flatten the .odt into xml, pictures with markdown and plaintext from resume.odt

```
./libreoffice2git.sh --pictures --unzip --input resume.odt
```

Produce a new odt from data in `directory/`

```
./libreoffice2git.sh -z directory new_file.odt
```


## Git Pre-Commit Hook

To automate the git management of the office files you can install a git pre-commit hook that builds the files on already tracked office files.

Just copy the `githook-pre-commit` to `.git/hooks/pre-commit`

The libreoffice2git.sh will need to be run on each new .odt file before the hook will track the changes automatically

## Based on

This script is based on the powershell script for Microsoft Word .docx files by Tomáš Hübelbauer found at https://github.com/TomasHubelbauer/modern-office-git-diff