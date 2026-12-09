#include "tvp_ghc_directory.h"
#include <limits.h>
#include <unistd.h>
module TVP.GHC.Directory.Posix where

import Prelude
import Foreign
import Foreign.C

data CDir
data CDirent
data CStat
type CMode = CUInt

foreign import ccall "tvp_ghc_directory_access" c_access :: CString -> CMode -> IO CInt
foreign import ccall "tvp_ghc_directory_chmod" c_chmod :: CString -> CMode -> IO CInt
foreign import ccall "tvp_ghc_directory_chdir" c_chdir :: CString -> IO CInt
foreign import ccall "tvp_ghc_directory_closedir" c_closedir :: Ptr CDir -> IO CInt
foreign import ccall "tvp_ghc_directory_getcwd" c_getcwd :: CString -> CSize -> IO CString
foreign import ccall "tvp_ghc_directory_mkdir" mkdir :: CString -> CInt -> IO CInt
foreign import ccall "tvp_ghc_directory_opendir" c_opendir :: CString -> IO (Ptr CDir)
foreign import ccall "tvp_ghc_directory_rename" c_rename :: CString -> CString -> IO CInt
foreign import ccall "tvp_ghc_directory_rmdir" c_rmdir :: CString -> IO CInt
foreign import ccall "tvp_ghc_directory_stat" c_stat :: CString -> Ptr CStat -> IO CInt
foreign import ccall "tvp_ghc_directory_lstat" lstat :: CString -> Ptr CStat -> IO CInt
foreign import ccall "tvp_ghc_directory_unlink" c_unlink :: CString -> IO CInt
foreign import ccall "tvp_ghc_directory_readdir" readdir :: Ptr CDir -> Ptr (Ptr CDirent) -> IO CInt
foreign import ccall "tvp_ghc_directory_free_dirent" freeDirEnt :: Ptr CDirent -> IO ()
foreign import ccall "tvp_ghc_directory_d_name" d_name :: Ptr CDirent -> IO CString
foreign import ccall "tvp_ghc_directory_st_mode" st_mode :: Ptr CStat -> IO CMode
foreign import ccall "tvp_ghc_directory_st_mtime" st_mtime :: Ptr CStat -> IO CTime
foreign import ccall "tvp_ghc_directory_isdir" nativeIsDirectory :: CMode -> CInt

s_isdir :: CMode -> Bool
s_isdir m = nativeIsDirectory m /= 0

sizeof_stat, long_path_size :: Int
sizeof_stat = #const sizeof(struct stat)
#ifdef PATH_MAX
long_path_size = #const PATH_MAX
#else
long_path_size = 4096
#endif

r_OK, w_OK, x_OK, s_IRUSR, s_IWUSR, s_IXUSR :: CMode
r_OK = #const R_OK
w_OK = #const W_OK
x_OK = #const X_OK
s_IRUSR = #const S_IRUSR
s_IWUSR = #const S_IWUSR
s_IXUSR = #const S_IXUSR

end_of_dir :: CInt
end_of_dir = 0
