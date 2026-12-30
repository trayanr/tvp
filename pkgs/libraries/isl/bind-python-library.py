"""Make the installed ctypes module load the library from its own profile."""

from pathlib import Path
import sys


path = Path(sys.argv[1])
source = path.read_text()
original = """from ctypes.util import find_library

isl_dyld_library_path = os.environ.get('ISL_DYLD_LIBRARY_PATH')
if isl_dyld_library_path != None:
    os.environ['DYLD_LIBRARY_PATH'] =  isl_dyld_library_path
try:
    isl = cdll.LoadLibrary(isl_dlname)
except:
    isl = cdll.LoadLibrary(find_library("isl"))
libc = cdll.LoadLibrary(find_library("c"))"""
replacement = """module_dir = os.path.dirname(os.path.realpath(__file__))
library_dir = os.path.dirname(os.path.dirname(module_dir))
isl = cdll.LoadLibrary(os.path.join(library_dir, isl_dlname))
libc = cdll.LoadLibrary(None)"""
if source.count(original) != 1:
    raise ValueError("unexpected ISL Python binding loader")
path.write_text(source.replace(original, replacement))
