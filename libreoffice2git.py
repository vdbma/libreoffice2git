import sys
import subprocess
from pathlib import Path
from git import Repo


def main():
    repo = Repo(Path.cwd(), search_parent_directories=True)
    git_root = Path(repo.working_tree_dir)

    if len(sys.argv) == 1:
         raise ValueError("At least one argument is required for this hook")
    else:
        options = sys.argv[1:]

    for item in repo.index.diff("HEAD"):
        if item.deleted_file:
            continue

        filename = item.a_path
        if not filename.endswith(".odt"):
            continue

        file_path = git_root / filename
        git_path = Path(str(file_path) + ".git")

        if not git_path.is_dir():
            continue

        subprocess.run(
            [
                str(git_root / "libreoffice2git.sh"),
                *options,
                str(file_path),
            ]
        )

        # Stage generated files
        repo.index.add([str(git_path.relative_to(git_root))])

    return 0


if __name__ == "__main__":
    sys.exit(main())