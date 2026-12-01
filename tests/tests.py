# these tests require pytest to run
import subprocess
import os.path
import os
import filecmp
import hashlib
from pathlib import Path


SCRIPT = Path(__file__).parent.parent / "libreoffice2git.sh"
TESTS_DIR = Path(__file__).parent
REFERENCE_FILE = Path(__file__).parent / "ReferenceFile.odt"
EXTRACTED_REF_DIR = TESTS_DIR / "ReferenceFile.odt.extracted"


class dircmp(filecmp.dircmp):
    """
    Compare the content of dir1 and dir2. In contrast with filecmp.dircmp, this
    subclass compares the content of files with the same path.
    """
    def phase3(self):
        """
        Find out differences between common files.
        Ensure we are using content comparison with shallow=False.
        """
        fcomp = filecmp.cmpfiles(self.left, self.right, self.common_files,
                                 shallow=False)
        self.same_files, self.diff_files, self.funny_files = fcomp

def is_same(dir1, dir2):
    """
    Compare two directory trees content.
    Return False if they differ, True is they are the same.
    """
    compared = dircmp(dir1, dir2)
    if (compared.left_only or compared.right_only or compared.diff_files 
        or compared.funny_files):
        print(f"Difference found in {dir1}:\n{os.listdir(dir1)}\n\nand {dir2}:\n{os.listdir(dir2)}")
        return False
    for subdir in compared.common_dirs:
        if not is_same(os.path.join(dir1, subdir), os.path.join(dir2, subdir)):
            print(f"Difference found in {os.path.join(dir1, subdir)} and {os.path.join(dir2, subdir)}")
            return False
    return True

def test_extract(tmp_path):
    subprocess.run(f"bash {SCRIPT} -x {REFERENCE_FILE}  {tmp_path}".split(" ")) 
    subprocess.run(f"mkdir tests/ReferenceFile_Ref/Configurations2") # this empty folder cannot be tracke by git
    assert is_same("tests/ReferenceFile_Ref",f"{tmp_path}/ReferenceFile.odt.extracted")






def sha(file_path):
    """Calculate the SHA256 hash of a file."""
    return hashlib.sha256(file_path.read_bytes()).hexdigest()


def test_odt_roundtrip(tmp_path):
    """
    Because of how xml and compression work
    the odt and recompressed odt are not
    comparable, so we recompress and compare the obtained
    file to extracted-then-recompressed original file
    """

    extraction_dir_tmp = tmp_path / "ReferenceFile.odt.extracted"
    tmp_extracted_then_recompressed_file = tmp_path / "RoundTrip.odt"
    recompressed_ref_file = tmp_path / "RoundTrip.odt"

    # recompress reference dir
    subprocess.run(f"bash {SCRIPT} -z {EXTRACTED_REF_DIR} {tmp_path/"Recompressed_Ref.odt"}".split(" "))
    # extract and recompress reference odt
    os.chdir(tmp_path)
    subprocess.run(f"bash {SCRIPT} -x {REFERENCE_FILE} {tmp_path}".split(" ")) 
    subprocess.run(f"bash {SCRIPT} -z {extraction_dir_tmp} {tmp_extracted_then_recompressed_file}".split(" "))

    assert sha(tmp_extracted_then_recompressed_file) == sha(recompressed_ref_file)
