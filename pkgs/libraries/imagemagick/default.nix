{ pkgs, tvp, ... }:
let
  inherit (pkgs) lib;
  archiveDirectory = "https://download.imagemagick.org/archive/releases/";
  releasePattern = "([67][.][0-9]+[.][0-9]+)-([0-9]+)";
  upstreamTag =
    version:
    let
      match = builtins.match "([67][.][0-9]+[.][0-9]+)[.]([0-9]+)" version;
    in
    "${builtins.head match}-${builtins.elemAt match 1}";
  discovery = {
    type = "directory-index";
    url = archiveDirectory;
    scope = "Stable ImageMagick 6 and 7 source tarballs listed in the official release archive.";
    pattern = "href=\"ImageMagick-${releasePattern}[.]tar[.]xz\"";
    normalise =
      entry:
      let
        match = builtins.match "href=\"ImageMagick-${releasePattern}[.]tar[.]xz\"" entry;
      in
      if match == null then null else "${builtins.head match}.${builtins.elemAt match 1}";
  };
  archiveName = version: "ImageMagick-${upstreamTag version}.tar.xz";
  source = tvp.lib.sources.archive {
    url = version: archiveDirectory + archiveName version;
    fetch =
      { version, sha256 }:
      let
        name = archiveName version;
      in
      tvp.lib.sources.fetchMirrors {
        certificates = tvp.packages.ca-certificates;
        urls = [
          "https://mirror.dogado.de/imagemagick/releases/${name}"
          "https://mirror.metanet.ch/imagemagick/releases/${name}"
          (archiveDirectory + name)
        ];
        inherit name sha256;
      };
    inherit discovery;
  };
  tagSource = tvp.lib.sources.archive {
    url =
      version:
      let
        repository = if lib.versionAtLeast version "7" then "ImageMagick" else "ImageMagick6";
      in
      "https://codeload.github.com/ImageMagick/${repository}/tar.gz/refs/tags/${upstreamTag version}";
    inherit discovery;
  };
  coderRepair = definition: version: repair: path: sha256: {
    inherit sha256;
    def = definition // {
      name = version;
      opts = (definition.opts or { }) // {
        historicalCoderRepair = { inherit repair path; };
      };
    };
  };
  perlModuleRepair = definition: version: sha256: {
    inherit sha256;
    def = definition // {
      name = version;
      opts = (definition.opts or { }) // {
        repairPerlModuleInstall = true;
      };
    };
  };
in
tvp.lib.package {
  pname = "imagemagick";
  inherit source;

  versions = [
    # These releases use png_info fields that libpng 1.6 makes opaque.
    {
      builder = ./build.nix;
      deps = {
        bzip2 = tvp.packages.bzip2;
        djvulibre = tvp.packages.djvulibre;
        fftw = tvp.packages.fftw;
        fontconfig = tvp.packages.fontconfig;
        freetype = tvp.packages.freetype;
        jpeg = tvp.packages.libjpeg-turbo;
        lcms2 = tvp.packages.lcms2;
        libice = tvp.packages.libice;
        libsm = tvp.packages.libsm;
        libtiff = tvp.packages.libtiff;
        libx11 = tvp.packages.libx11;
        libxext = tvp.packages.libxext;
        libxml2 = tvp.packages.libxml2_2;
        libxt = tvp.packages.libxt;
        perl = tvp.packages.perl_5;
        zlib = tvp.packages.zlib_1;
      };
      releases = {
        "6.5.4.10" = "sha256-e3JC6MlVVI0ApgrLphaBF4F6fkT08aZMVmffW8C3L18=";
        "6.5.5.10" = "sha256-gQI/jt3zTsGGniX5+CAInIjqJwXiMvLsTQtp6BLzgKU=";
        "6.5.6.10" = "sha256-HReat3qAW5ErjZ3GGdvyDVuaroxLbMF4jYJq4pyDOC0=";
        "6.5.7.9" = "sha256-rEK67H5/1F9eMdKSQ8vQt04yE7d9/BQyVIuUUsf8Qt4=";
        "6.5.7.10" = "sha256-4fZHPQluJRXKTgNdO+5M6/8g6RkG9Ce7brSmEc8j4KU=";
        "6.5.8.10" = "sha256-+wW8z+5ZM6kVFWfs/ZgHy/EpmXMBUOe8/XbqP8wbNDg=";
        "6.5.9.10" = "sha256-SmJLnm/I8V3eh5phgdlIGTncHzMTwFLgCxqq9xW3/gY=";
        "6.6.0.10" = "sha256-yGVWjFGwxrF63/Za62UL69jsVpysogIcWtKaMGgwhsQ=";
      };
    }
    (
      let
        definition = {
          builder = ./build.nix;
          deps = {
            bzip2 = tvp.packages.bzip2;
            djvulibre = tvp.packages.djvulibre;
            fftw = tvp.packages.fftw;
            fontconfig = tvp.packages.fontconfig;
            freetype = tvp.packages.freetype;
            jpeg = tvp.packages.libjpeg-turbo;
            lcms2 = tvp.packages.lcms2;
            libice = tvp.packages.libice;
            libsm = tvp.packages.libsm;
            libtiff = tvp.packages.libtiff;
            libwebp = tvp.packages.libwebp;
            libx11 = tvp.packages.libx11;
            libxext = tvp.packages.libxext;
            libxml2 = tvp.packages.libxml2_2;
            libxt = tvp.packages.libxt;
            libzip = tvp.packages.libzip;
            libheif = tvp.packages.libheif_1;
            liblqr = tvp.packages.liblqr;
            librsvg = tvp.packages.librsvg;
            openexr = tvp.packages.openexr;
            openjpeg = tvp.packages.openjpeg;
            perl = tvp.packages.perl_5;
            png = tvp.packages.libpng_1;
            xz = tvp.packages.xz_5;
            zlib = tvp.packages.zlib_1;
            zstd = tvp.packages.zstd_1;
          };
        };
      in
      definition
      // {
        releases = {
          "6.6.1.10" = "sha256-bW3sJ/rKZY2PHEvxbEgPmFV3LpEBW/Mc1AopTV7eO4Y=";
          "6.6.2.10" = "sha256-n1cSUbG3m6ZtuRkl2n0l+Yvgoqrb37eISc59dtavi4I=";
          "6.6.3.10" = "sha256-Dy7/jK1oJ29M490/4roSCLmxK80WPYDwhbIZF1mPngE=";
          "6.6.4.10" = "sha256-hkz4F0EcXnuI+GrBE6t5SffOEkslxpcZzkGjN6jTqVw=";
          "6.6.5.10" = "sha256-g+ZnyqkLZQftQXTF8iepXBQ0Uu43qWjYnNmFK4vkjNw=";
          "6.6.6.10" = "sha256-03GHrjBjAw2CYk5VSNtfeI3P2OXJ3j7cFcazbjLJPp4=";
          "6.6.7.10" =
            coderRepair definition "6.6.7.10" "png-palette" "coders/png.c"
              "sha256-nnei+mSVay0i9L7ZXEazTDwnRfak/t/hQxm8DnbibC8=";
          "6.6.8.10" =
            coderRepair definition "6.6.8.10" "dicom-bytes" "coders/dcm.c"
              "sha256-umv4F8ADmXLcrHuMzsoHk5PVe2LnyaXXrkRaN+Jtcgo=";
          "6.6.9.10" = "sha256-rMMWTdKQPeo+mMQSZDdOFve59Qwmoplj+NmB/0iaNWQ=";
          "6.7.0.10" = "sha256-jBDS8sOCwO/cEwdZGlqzu6v/pKAxJT1WsgdXZzbG+sk=";
          "6.7.1.10" = "sha256-v8bNB4mMQki6MU2YbUn73zb0jzAeuRwr47hcN6LBW8w=";
          "6.7.2.10" = "sha256-c6Ybho/M3LD9lDzQAE+gDZ7CUmA0jWVDElp7SATfI1A=";
          "6.7.3.10" = "sha256-pO+QG1Ot7wlCWI3j+0Q4z3Dt1P1uIJd4lpRX+J9Ut/8=";
          "6.7.4.10" = "sha256-SuDmJ3eYPmRk/5YQjP6ciT5mfVJrGxd3lsLiiDw/6xU=";
          "6.7.5.10" = "sha256-UBbcx/bThtjlMh8lvQnO+FGdqFHoCb5vDLIyHXIYeQw=";
          "6.7.6.10" =
            coderRepair definition "6.7.6.10" "wand-cache-arguments" "wand/wand-view.c"
              "sha256-yHKzkkk0hWEFkIRzSOXWqFAAr5TD/6rGAVdotNzWy5c=";
          "6.7.7.10" = "sha256-hbD5r+EixSqCEAGXak9UrgEbs9lKh7l+MRLlFRhXMa0=";
          "6.7.8.10" = "sha256-K/wNvdysHPCOqrdt8b0yEx6X1QVErFptZi8diF4raBQ=";
          "6.7.9.10" = "sha256-NpfeZ0i5mbHtf5EyxL9pZnaSaWh3/dJAYtTL0L9J95A=";
          "6.8.0.10" = "sha256-C6hQCuMSPGMW1lpFofpBlTw287wWDVNUznYd46bU3/Q=";
          "6.8.1.10" = "sha256-fX7N8XGG8B/BrxYcagfliaXquWnkl49D+2IEEpqTMB4=";
          "6.8.2.10" = "sha256-fkJXWweVTxGIfmvW2m6+WK9ezHpm3TIKVSnW8BN1grA=";
          "6.8.3.10" = "sha256-0CnAqwAoKoun2Uhf+mI4nZxkFxG1GglRCm8YNvo2l7k=";
          "6.8.4.10" = "sha256-uos9wOCf/nA1dU7InXaa9vtQFUquJp+kDv39kReN+yQ=";
          "6.8.5.10" = "sha256-oVcS5vt+Lovrck7FeKegOmzF6Lgodb/sMgroJZsFcog=";
          "6.8.6.10" = "sha256-6X1m/xRQbWts/o7jkgfONA3lm6Nh6cM0+ccpZu/5f8s=";
          "6.8.7.10" = "sha256-lcWIJLV8sXFfqwcsaQzpqnaerHMtvjXkWGhVsj8MgiQ=";
          "6.8.8.10" =
            coderRepair definition "6.8.8.10" "openjpeg-stream-api" "coders/jp2.c"
              "sha256-8xx3ce0LgFCDconwx7VTAxcuMazABbDuDRIHJ+JXLTM=";
          "6.8.9.10" = "sha256-ysXdoWWrYDovVhENr0GBEjPZPG/dhOlKhDDgVwQdjmg=";
          "6.9.0.0" = "sha256-EjMckExpHLEohl/cl+X4omVFdvmwMuJ0t03XYXqhubY=";
          "6.9.0.10" = "sha256-0fXc0yqTEw/rnpgKipdRfTosgUqLYI0TnUdWUWVIdIw=";
          "6.9.1.10" = "sha256-IlZUZAWTdlE4abZiaYLgcmozeIzMfhmgjlX/FoPU/5I=";
          "6.9.2.0" = "sha256-B6LeKPf5q4iO9HwC634QzD4N0Ol5fF1x1ucdGfhCOZ4=";
          "6.9.2.10" = "sha256-2i9vukPWnyDdsReD8T93eCsLV3g93pzaOcnl5zPCATw=";
          "6.9.3.10" = "sha256-4z8CHIefMXA/nmIPV4zPfSIaNJQVidpLvpZ7FqgUM2o=";
          "6.9.11.21" = "sha256-2cCAEH180CuN9re4mJZaTOm5dBnf0q4WF2DDDEyJLEk=";
          "6.9.11.58" = "sha256-F2P5BtFmxf848g/AHOIpPNOYrVRcSrWS8Y4OLuHcLcU=";
          "6.9.12.13" = "sha256-pyyxPnmgh4pv0H+HemHmg8KbZG1P08qf8d3AQsroRsY=";
          "6.9.13.20" = "sha256-OFpq8OWhhTSneIzuN2l3otBU+wKLoa0cLzEAKJFIED0=";
          "7.0.6.10" = "sha256-WpiJyH3DUc9LV8o65BjJzc78d6qpo7FgRK6KTuzzru0=";
          "7.0.9.3" = "sha256-sRDUn9ktMClLw+hPkKdUeadlxAu3j64/noNzOk+J1xk=";
          "7.1.1.42" = "sha256-sCOkSCAY9DeRQ5Gw58p1t9WqkxjJp/UcqGSzuTxATBQ=";
        };
      }
    )
    (
      let
        definition = {
          builder = ./build.nix;
          deps = {
            bzip2 = tvp.packages.bzip2;
            djvulibre = tvp.packages.djvulibre;
            fftw = tvp.packages.fftw;
            fontconfig = tvp.packages.fontconfig;
            freetype = tvp.packages.freetype;
            jpeg = tvp.packages.libjpeg-turbo;
            lcms2 = tvp.packages.lcms2;
            libice = tvp.packages.libice;
            libsm = tvp.packages.libsm;
            libtiff = tvp.packages.libtiff;
            libwebp = tvp.packages.libwebp;
            libx11 = tvp.packages.libx11;
            libxext = tvp.packages.libxext;
            libxml2 = tvp.packages.libxml2_2;
            libxt = tvp.packages.libxt;
            libzip = tvp.packages.libzip;
            libheif = tvp.packages.libheif_1;
            liblqr = tvp.packages.liblqr;
            librsvg = tvp.packages.librsvg;
            openexr = tvp.packages.openexr;
            openjpeg = tvp.packages.openjpeg;
            perl = tvp.packages.perl_5;
            png = tvp.packages.libpng_1;
            xz = tvp.packages.xz_5;
            zlib = tvp.packages.zlib_1;
            zstd = tvp.packages.zstd_1;
          };
          source = tagSource;
          opts.sourceCompression = "gzip";
        };
      in
      definition
      // {
        releases = {
          "6.9.4.0" = "sha256-SArW3P+Hs/Wo6TFqWyxdLNuqFXKodOGtl7xmmLj3vJ0=";
          "6.9.4.1" = "sha256-GJvzdvBLWY8IhalbnqcVdbE4f3l6PwtNpEhpxrei/0M=";
          "6.9.4.2" = "sha256-UdGizGNTTYP9+u0B4BceIBCJHfRgDSX9yMWKsqKfj/Q=";
          "6.9.4.4" = "sha256-74ZRiq50BqffX7usJDrVMVLa6lVHhoszpowQ2IIlY4c=";
          "6.9.4.5" = "sha256-n+OdKML6sQ9KNL2l8L9caQ/ue1nWvuUaFbiyAAETAr4=";
          "6.9.4.6" = "sha256-ZPUBkU7RxAJtb/+p6SpKsjLX+Kz25j6Lhyv+7bOALAw=";
          "6.9.4.7" = "sha256-xASwIsqcJ+AuFznHe5A3I+gqEfBa3C6aoYfcxpGztJI=";
          "6.9.4.8" = "sha256-d8NLIS5Asorwd/5aHyZ52YIsuo5wjX/Kq+X6CCY0Ei8=";
          "6.9.4.9" = "sha256-CpKdGbY0g/KtUwFHfkxdciawLmxM5iYX3e4euSvaX8g=";
          "6.9.4.10" = "sha256-wZqM1FeeBW0W0NZy6U/BehBz+/X+Mrmav2lXamDSIfY=";
          "6.9.5.0" = "sha256-rrTJ5zEVh+hsd1e5SaIBNpUzm1IUAtYXAobZRZswvyk=";
          "6.9.5.1" =
            perlModuleRepair definition "6.9.5.1"
              "sha256-vjx4ZRtAqgqxeG66nwoGmX9VK5In/IXoUQPvjcVf9Lo=";
          "6.9.5.2" = "sha256-vuWbFopniPl2UtkqPJoH9ea1+dlAdsa4uLOHlObu4Ss=";
          "6.9.5.3" = "sha256-Psnh1258Xu23mPkJE3U9F0cq+HsRUxyKxVvTNWV146A=";
          "6.9.5.4" = "sha256-RVDYppwxJKevmbZUKXCZO5Z7hA0Qy1DYM4x2c6pIURM=";
          "6.9.5.5" = "sha256-4cWF1jneRlnTuo5/h9lzG96+CDt7Z3i4o+BrimTkRbs=";
          "6.9.5.6" = "sha256-BeQp71HcGRt+kx2tE4QaZ927wRYy7xvDfiSEA/mjHrk=";
          "6.9.5.7" =
            perlModuleRepair definition "6.9.5.7"
              "sha256-3pXpHMrdAx+8U5mwpMAuUfd9mPwzRz8WutJsGsneIqQ=";
          "6.9.5.8" = "sha256-n+o+i9+EgLW3UX2OZO1GkjAoKC2i+QlnJBC4aLzKESA=";
          "6.9.5.9" = "sha256-Axqcmv5Lt129irrPkJEJWFqZshn8QzLWBat7qouVj4c=";
          "6.9.5.10" = "sha256-e5I1jCjgBgwfnmUrP6+BhSdwWwueEW8hnOxkPlkkCmQ=";
          "6.9.6.0" = "sha256-zVad65X8ACa9kExnSUsJ4wgLusAzSyAe/gX1Hvgrx8o=";
          "6.9.6.1" = "sha256-5y3Tbmb56HYCj/yOp5fEV1zxtcXYzL2PCA5OSfpFoqw=";
          "6.9.6.2" = "sha256-erEmlczL7D3Za64fUD3YYZoZiFq4EfR/c7kw5thFBZI=";
          "6.9.6.3" = "sha256-RLn86OxutyXFyZljFXQnM5DXo61bfsTQhmQ+lsCbnJc=";
          "6.9.6.4" = "sha256-BOBJkNOzTMAYse2IfyIKKWsLIvIAXSOVxZ378lraNkk=";
          "6.9.6.5" = "sha256-5CRkEPi+6usfY5xmAPp+r/jtT76/Fs2YjhcOM4xcTjs=";
          "6.9.6.6" = "sha256-r8NZU3ffJZEuMBoJX6lP3KepTNZrvCSBzu94XlfaDbM=";
          "6.9.6.7" = "sha256-ACtZkyVmgoNPHBBBriZAWRDlh/lWDQcI+EKBH7z1yp0=";
          "6.9.6.8" = "sha256-QQv6JRYkZWC+Wh/01mYtdGEXJWmapNTg4BAlfkqfrHw=";
          "6.9.7.0" = "sha256-Cj9+aELEJgyR1weceM/JDKROaxWcvU1nOZOuTtEZZK0=";
          "6.9.7.1" = "sha256-VCiTiI6hVEoOVZB5sRDbHX1KttrODwm6pDn2asq9TZo=";
          "6.9.7.2" = "sha256-xTpg25uRtcRUCzhjuPAxkR+nV54pweD2dCVpJrilqOg=";
          "6.9.7.3" = "sha256-aRErQF/OSj9xAIf2EnL4ggOdiRKUQSAKrTeMcx64CWI=";
          "6.9.7.4" = "sha256-KZzfGo6Ui+TXiyHRrNxsobK1u2nkqBWNcxLkbMyvBZc=";
          "6.9.7.5" = "sha256-twXHJjvNK6I/sBGE5AoDTj6PfFPgV59i3/O0y3Mg89g=";
          "6.9.7.6" = "sha256-42fe3gyZRfX45zC+swUjtw2lebGwHwuZX4CgIbEy0Fc=";
          "6.9.7.7" = "sha256-oRHOhIFnR/GZ/pXRUUUnwBUyJ4zvCLzqrVLpjDJrUy0=";
          "6.9.7.8" = "sha256-OrV3x11BiqI6swVJiPXJ/8eFPDRSzWF3/QvxdgTGVSY=";
          "6.9.7.9" = "sha256-DLwdbz/qnXnNw/rsB4ysL580aHkGj9/2zU9o5uL1Ryw=";
          "6.9.7.10" = "sha256-WeXw1LhoT9I7qimCcG0BtJj9AvJ5inTpMkWV+gaj7s8=";
          "6.9.8.2" = "sha256-3bOeUjzDjLO6utApucFgamfExww+yM3DOg2Np7PD8lw=";
          "6.9.8.3" = "sha256-Rj8YIUtX3Ncr+M+NgTUej4O2xzppYXAm4+dtaoW/+As=";
          "6.9.8.4" = "sha256-Kr44wZQ3n99MHy7IesodrhY3a4EVEQxymvoPxZ0dcj0=";
          "6.9.8.5" = "sha256-FIxlPF4Gqy4jn/cMjoKqAlTAi6MitfsVyxTd3NYBvJI=";
          "6.9.8.6" = "sha256-/tQ3wQ2gafHzw5EYmdNMX15ECZrfzYOMhW8MZALGw3E=";
          "6.9.8.7" =
            coderRepair definition "6.9.8.7" "openjpeg-ping" "coders/jp2.c"
              "sha256-OJCqwxO71fFy/Sja6knzSIm1eywDeqtwnjLDJHrWgpE=";
          "6.9.8.8" = "sha256-I/MmAE7FkbgET88MUPvrWgii8m2P0/aGbpnGR6Jv/Nw=";
          "6.9.8.9" = "sha256-s3v3yEQGdDgOZanYgl04iPhxb1HoBbG2sQqlj8a2Vcw=";
          "6.9.8.10" = "sha256-W9To8v7tCrHvCVfpmFOApxXLusnzaxfWmansIWt0m6A=";
          "6.9.9.0" =
            perlModuleRepair definition "6.9.9.0"
              "sha256-NRe9mNTBkVKdekwZVoXHIMCccVEPhTYcgluiqGjkVuE=";
          "6.9.9.1" = "sha256-5odk4LXy4uwUpbooZo4vgYXp3BsCUXo0xaFJdYP/fag=";
          "6.9.9.2" = "sha256-kGkfJTyr+Mv+zmMjxb4vSmW3giGWS501GaKpamQyUKM=";
          "6.9.9.3" = "sha256-1MKuwdvSacWedQj+PZlpXK26UDeLNpX+GJQ+0PfxW+A=";
          "6.9.9.4" = "sha256-Z5VNIDgeSU3sSlsIkQaFaiLHUFJ02lvZJWrpfCQqKe0=";
          "6.9.9.5" = "sha256-s4Hj89IgF427dkWeco3sDDeacsCBVCxAD2sl8BsTYSg=";
          "6.9.9.6" = "sha256-m/0y19kr/v3i9NgkXy9M/g4aGzCzmaNapKMdP+D7JRo=";
          "6.9.9.7" = "sha256-vv6I1YUkou4Iy3O8ROQLC58CFXsb2hezF/jg20a7iAU=";
          "6.9.9.8" = "sha256-ED4u8mlbDnr7G3RGQJT95bkFAgT8CZZESYe0JeHSXJI=";
          "6.9.9.9" = "sha256-1NiKiTK9nu2Dy4BSbu1nUMyFGomCkiUhNVYschbBPgU=";
          "6.9.9.10" = "sha256-fhoyI/CZarRGvLyqv3YvTj5DN0ExGkxRmcd63YKDpaY=";
          "6.9.9.11" = "sha256-Z7eXKCCHvSN1gh7RGqIvL+jEKea6nH900dffROJCQkA=";
          "6.9.9.12" = "sha256-ShZfLXSYbf8Coas4Bqcw+hg9CCSHbC5YEWzi9XyFTYA=";
          "6.9.9.13" = "sha256-wTEuktkR5CN0Mg5kqbN/o0o33yNXgKJ7oLnG0cUXksc=";
          "6.9.9.14" = "sha256-8kqAEVBl6hNMF3G6GgsRhEiyxSkUFPjT2LvY+fCpw0U=";
          "6.9.9.15" = "sha256-Ep+M8sgwFJGQRbg2HZUn/rJjUxHhIWDcZLS1lkjcDaY=";
          "6.9.9.17" = "sha256-UQ5hcX2xjL6pwirepDeUfpv80agr4x5VbMuZ8cPVz00=";
          "6.9.9.18" = "sha256-WjNPkmKItYZoieK/YWsgaApJY5B523rIkq8zofIDjCE=";
          "6.9.9.19" = "sha256-ma8RpqsZxW+Y2bbNVKQNcpbPZbvL9TR/JhuXsKiKOC4=";
          "6.9.9.20" = "sha256-EfmNf1LOb50jdPII2r2B71plydRSL5zAUiLat9FhwNA=";
          "6.9.9.21" = "sha256-VTE2EMqjdAag9pOHWEUbAzSDBkIiVvUlRt2OacjGbSA=";
          "6.9.9.22" = "sha256-RVGkGa75ULo6r3CYPT/8/gGPL4hRcCqc36QTs5jFflc=";
          "6.9.9.23" = "sha256-6y9FlNb4OZv/lcaEqAJvgKcHnCDimPoc2ZrdZgvJFGI=";
          "6.9.9.24" = "sha256-gLwdtRl7krum71jnvVcjX3yIejEe1dax2AvTdMCO/NQ=";
          "6.9.9.25" = "sha256-gySCBKzCq0rgt1flENtZFBDn0Zjajwsmh1R2+mL6Y00=";
          "6.9.9.26" = "sha256-7tdZ3YxjjB55AQ4KsYYDlLAYYBHiehvZEHGFWoFQr0w=";
          "6.9.9.27" = "sha256-G76mwv5RlRHeUL2xLZ1HKCdqCeeMs848nOQq0OLt5h8=";
          "6.9.9.28" = "sha256-SUsbbxRXY9dQ0GwEpzHEjJxAzvzvaPMf6uEct0gDSfw=";
          "6.9.9.29" = "sha256-evOnoVal8Z9W7zku6G1JxF8heFjLIpPpIH4fAbJPcLs=";
          "6.9.9.30" = "sha256-20f2SdUW9EaCAReglatqYDYiqTCOsVf46l/OOXwol5c=";
          "6.9.9.31" = "sha256-vqxsz/EWcXVjDNfy8m4ngFwsBK5X+qhq7nAcIlgTBo8=";
          "6.9.9.32" = "sha256-qHgIAwfUk+VcCnwgtDl3mwdknZOTuHJ14Lp6Te4SUVU=";
          "6.9.9.33" = "sha256-9zEGtrjbo/zJw7GX4ORrdN5dPTikPwZrOpN6ty4Z0+k=";
          "6.9.9.34" = "sha256-2sBMp+OSja/BMP0Oygeo2GuBPtmXzNqK19joYlsMadg=";
          "6.9.9.35" = "sha256-AubRTsbczuD3qkvpoSFzlwvicZD4eoiQ8QZx17H9ykE=";
          "6.9.9.36" = "sha256-a725szN/rozV8prTuObD+Eqa8Jk2fvkJf+E2v5ceTSw=";
          "6.9.9.37" = "sha256-svRcqmOIKqa6lJdkyI1mCprg62j6Qv29gq2PMPVBzjY=";
          "6.9.9.38" = "sha256-X5x6XMYoR7jN/s3Qt6WeC4/VfcdSoTDPKFmjheXi9eY=";
          "6.9.9.39" = "sha256-QZIrgrFMDPowfbJA93WZlG/MlSvSGBpdykh6FeZBIzM=";
          "6.9.9.40" = "sha256-Gv10uDkuQYuZiAyq/AD2/hOa+0pkYm0/j8+PP+XbyLo=";
          "6.9.9.41" =
            coderRepair definition "6.9.9.41" "svg-compliance" "magick/draw.c"
              "sha256-alzf2TE8Lxpn/KKnAqAYR1RdsykjCefGHBfeEIiTYu0=";
          "6.9.9.42" = "sha256-Inawn3zOg6OMtRBHaogMfiuDHVyDOT39u4pyvhqSKhI=";
          "6.9.9.43" = "sha256-0fBtsE5t6l1+4hXgx9i0Elmp9Uxw4CBq/c9RZ+UgmH0=";
          "6.9.9.44" = "sha256-pxAzYXEbgSv6uPKe9OAPy5qSvxyfkU3sWPdA8Q39I28=";
          "6.9.9.45" = "sha256-U5iqe94+xGCzFYnFYdAmUPci35B698YJlnwWS6/1TC0=";
          "6.9.9.46" = "sha256-xNkPSpEdygbYW6FPg8fmfCjjV3Lyc0PnaNYvpNFPP38=";
          "6.9.9.47" = "sha256-ctywPdqWL5MM+GPgnlYg61H9JVeq1sdnDnA1Sg0XrwE=";
          "6.9.9.48" = "sha256-e3b9QDRh1iRU58uT3dnMLgRDVxi9fPg1MkXkU+S/jjE=";
          "6.9.9.49" = "sha256-ZSCqZ2G9xRgRtycYWKir7rklEasLuRtRGNX8QkFqScA=";
          "6.9.9.50" = "sha256-R2JvRz0MI0V0gwO2FYFwRREjv12n/SSPs84q+n1C6is=";
          "6.9.9.51" = "sha256-08BJi0bIlqXapy7FjfHpvxWjfGVIcNTwIEMDnY6FX4k=";
          "6.9.10.0" = "sha256-K6LDObiCtAT6ugvxzCxoP6r5du5ZsXR+CvrbufqtT4k=";
          "6.9.10.1" = "sha256-iOIDMikkxgU/ucA5nJ195lw5bTuGf+NuXmjZKq/mCzI=";
          "6.9.10.2" = "sha256-DIpPW39YUcUUAdhwKdQy1/GsayEgrxsZAdbcd5QDBvk=";
          "6.9.10.3" = "sha256-AbBrumhubO0b2jOVsMQDEJTW47OaYmG2OPnUZz28k4g=";
          "6.9.10.4" = "sha256-IeEV56p4I/qzCi9bJIiYYt4MxetRxRLRHuPQabGKJhg=";
          "6.9.10.5" = "sha256-y/ifXP1K9UStzvFUC9S0xIhw6rYPUgF14OCtZAk2jUo=";
          "6.9.10.6" = "sha256-IYGELfg9Whv6dNLUI/7Svml394YE9usLYBNTw4Ri/uc=";
          "6.9.10.7" = "sha256-3qpFJOxsNKy6FXWOR+b/XPfO+EIhl/rzLFJuvb+OOhc=";
          "6.9.10.8" = "sha256-grHFNpBiKPUCG+RV57K/vmrxieCjslenWJYy5kVhWBU=";
          "6.9.10.9" = "sha256-BboiFa9soWeptl8LT0F9aLZACyOWgdABHYLYTp7/pkA=";
          "6.9.10.10" = "sha256-Zc8ENSH5PY816h56XysCd62RwB8CxHWxU5OYgYkalQA=";
          "6.9.10.11" = "sha256-LLVOZ6nG0l10Mnq1A7MjnbDC4+iuLmkZI7PgIy0IhBE=";
          "6.9.10.12" = "sha256-76rlFImvn4lXYry3CQY28DGU2qoCbtqX2uIwCY0szsc=";
          "6.9.10.13" = "sha256-av0QrvOQoF89pJ7Mshc0PJKiHVYcSgr87NMLCjyc4/w=";
          "6.9.10.14" = "sha256-yLz79aiJVL9vgsD9CYyteBjPUiUyGRc76ku9CWA8RS4=";
          "6.9.10.15" = "sha256-5QOceW5pAUFO7/tIho9wVecuGeey2qUC3pxhQyHdrLQ=";
          "6.9.10.16" = "sha256-XvJCcNBMHjU2npYCbm5yHVTO6w7XuQu0BA5/mDsmYq0=";
          "6.9.10.18" = "sha256-NvLXJx5g8RgvEe3pu20YTNZswHMwLe9EEZ/zJuYi6Eo=";
          "6.9.10.19" = "sha256-FNqV30Yry7e1/uF2FBAuG9sA2DFFBhn/uNyjPxBnCKY=";
          "6.9.10.20" = "sha256-jAo2tEH0h7sWQrjnaKQCFyG5Az+OyI7S+psf08P9ERc=";
          "6.9.10.21" = "sha256-STB8jR+EetsODi7Czkio1X5eub8iStYwqPohr+ScIz0=";
          "6.9.10.22" = "sha256-KXU5GG05qxSjOmP7bKJMvG6nc4Ui99AsnV2HP31KvQ0=";
          "6.9.10.23" = "sha256-KgsRlSyZSwZWLazhalPAG90PcV3llIMUXrMFOQKkI2E=";
          "6.9.10.24" = "sha256-gYMh+GCRR82FBaKyz7d+6PdrSgX9o9zrfnN9qw4B/es=";
          "6.9.10.25" = "sha256-nvYY+PVRgq5g2+8VJCoYwezlKNrEuKxHMqQbfy9DArA=";
          "6.9.10.26" = "sha256-FKWgsxiq/hGv/ehdAabfzYHhWJkZHx2oi/pXDHF/oms=";
          "6.9.10.27" = "sha256-uMzUqbgj9NPuKRANZzh7apTB4ZOyXmPcASWoTxpVVlI=";
          "6.9.10.28" = "sha256-ud0GIyXZORKkHRNcJoJguglb75NVt3pW4sYw/NfYCPk=";
          "6.9.10.29" = "sha256-+Y3w8Yb6OHR//BqhiYsb2dzlUpnod/mzvU56arrninE=";
          "6.9.10.30" = "sha256-IT/vhXGPOK/pbNdmbvPAR3VS7e0TTGuA60UZXP8b/sI=";
          "6.9.10.31" = "sha256-MXeaWVlISo92bkvbtSq85EArs+tM8eJB6zzz5H6rgCI=";
          "6.9.10.32" = "sha256-RdgHt9jGskUK4wDSleyvg+8wxw3jbLaBNL3J/4C+HQc=";
          "6.9.10.33" = "sha256-sf/vdTk2e931QzLkCMjJZowOM6ZaI0npHJVlKhjoxDo=";
          "6.9.10.34" = "sha256-BpE3xLCs6horLLszySTnzuuDsdEeWzvzEyppolOKB6s=";
          "6.9.10.35" = "sha256-bnXH8ewXhSKOKJz4Yevg09SBLH5h6Nek/6GJNtwE4GU=";
          "6.9.10.36" = "sha256-8TUzUDAdra+nMK1sx5/vvYAO/ll3FqfB91Z6860nAf4=";
          "6.9.10.37" = "sha256-CCuL/dyuk3CGSuaybDWb7Ywdc0F3hi/WobMZPO6x870=";
          "6.9.10.38" = "sha256-pQejJDAfUHs5jYbOTTNGVRALm/1dSQR88okogyP0jrA=";
          "6.9.10.39" = "sha256-tRCP1FZjjS246vecWnPnAKwMv8DeSKozaKahHsGKnh0=";
          "6.9.10.40" = "sha256-Be4zOTc79dsnX5Zsp9wYEv+xa0O81heS5ff8JiZ5WH0=";
          "6.9.10.41" =
            perlModuleRepair definition "6.9.10.41"
              "sha256-qp3pnsuJI5Y9jp0Pfii1z1zkmnwU6PiRmXQJiGUee7Q=";
          "6.9.10.42" = "sha256-Qc+dlkjoGHB2bunh54rOpnYB368IXnYnBb1ZbVBdoPw=";
          "6.9.10.43" = "sha256-qcNNFIIYr4EpDrKVO2phTrlNh1S0FwRxHIgJZPVCl38=";
          "6.9.10.44" = "sha256-RmHw9YMADVclOxqUwm5PNc6veqOiJhkuW7sUwfMvQhs=";
          "6.9.10.45" = "sha256-j8+L5aVs9+iQT9AglN+i+kyAmGoFxNlH24L+Jzthpe8=";
          "6.9.10.46" = "sha256-mdP+h3Slsi2dJ+vV1Mpla4Z4SyC1p0o5jN+8x5nYxds=";
          "6.9.10.47" = "sha256-Zk/U3Uqc3Zsd+lIrfEUMjkhuFt9kfZ5Z+cWsvqG7xVY=";
          "6.9.10.48" = "sha256-oBC4lNRoX4oKUeCzyAl6FmVLElCbSu5EjiWj7bWsYW0=";
          "6.9.10.49" = "sha256-BiD5i7CJPBBSsyFzsDA/lLS2TcNF7t+FaPJZoNXOspU=";
          "6.9.10.50" = "sha256-OsvlGrlnWVyHHPy6FFJO67Mx5E+HnayUsEMoBrXDfDE=";
          "6.9.10.51" = "sha256-ffgmBbuPrvhNPo/O2lWE/vH4OrAjDdECu3WGu8X3uS4=";
          "6.9.10.52" =
            perlModuleRepair definition "6.9.10.52"
              "sha256-RflrLYEwzXKWrs3UWoVesNpG3PPCFGHUpWCvtsiI9aQ=";
          "6.9.10.53" = "sha256-LPduuxYvB6Bl80uTQOX78kL6qELjbeeVjQSqL2JuW/8=";
          "6.9.10.54" = "sha256-LZp1kIVL/fQqeAbRHWgjDE9UyqBa0zta2RIysCqlljU=";
          "6.9.10.55" = "sha256-loydPamPEPCAH/xig4Tn+KyQMLsIR4ms/EAkC/rpx2U=";
          "6.9.10.56" = "sha256-qA9EjqLQq+UqmpGuDOKckFafeq/WFDov5M/koMeJPbw=";
          "6.9.10.57" = "sha256-M+M8eBAifs3Wp0loBqN4X6HOlURJnT0NNKUkr/wn2eI=";
          "6.9.10.58" = "sha256-nCBqkYtfiWZMEhhjrWA8X4It/SNVVnihF8dhbibw/NA=";
          "6.9.10.59" = "sha256-604xLi1XbGHwv0tD7qnMd4IODsrLigJk5etwjfoQFJM=";
          "6.9.10.60" = "sha256-GQfdQ/JlglFQ3kKWtpT/GNgzizH8fNq39DEU1bhwisY=";
          "6.9.10.61" = "sha256-yTG4HpnmoecqC/0qbrp0H1s8vnOyKt2QCO+LqGKE+0g=";
          "6.9.10.62" = "sha256-d8tWri48OcRMDuWIHPslHvGQEFXkNHAPTq0FJqCa7mQ=";
          "6.9.10.63" = "sha256-qKl4Uq3mbRcyV00svk3X5HpEjXs07VU/TS8Mmynt9Rw=";
          "6.9.10.64" = "sha256-UEqbfF3XnnvRnbliLCiRbSZHn1TEBkt71YDKdlSlgWk=";
          "6.9.10.65" = "sha256-O7WKLM913SXD2eyi9/Ot9uN4Qg3m/p3xuDq/co7WflA=";
          "6.9.10.66" = "sha256-DSiZiSs/WPeJ8fDrttRmye1Te1R6ERb2rpJlCfm0bxE=";
          "6.9.10.67" = "sha256-p5tOhwvaQMcO6LaigRlbu2mB/QwjtqtPfADQ3PydSD8=";
          "6.9.10.68" = "sha256-LKo9jR9l5zPeMNH1N+V5kf862z7bW2Cvqc0PbgoglF8=";
          "6.9.10.69" = "sha256-1WJe2S5ZPY3ALNvoeoqDoKWsz0w/aq2TecEwwnWCiHs=";
          "6.9.10.70" = "sha256-J+WpyR7Ia9qfwZOmYQzutth4+/L8UQO9ipyIEHBeQ0w=";
          "6.9.10.71" = "sha256-nXrboUiFcKeGJlVMSNbFDuqMMHtxjvvdtuKpZHQVwKQ=";
          "6.9.10.72" = "sha256-LDE5TZHyg/gHvGRErxBbvE6h/dy/IBuda5bS+Bp0ayw=";
          "6.9.10.73" = "sha256-VjtrTOWzFqpCWi5n1JTUFSRW2shHyrVhPT2zSX1Op7I=";
          "6.9.10.74" = "sha256-GnEvMHqD8F+VoUqkrNqKxn8OOj0XEA6+KhQ6sjdsM1c=";
          "6.9.10.75" = "sha256-VuPd47HJbTMKqgDjVEWi0xctokg2Xk4SsLWFeqALEKw=";
          "6.9.10.77" = "sha256-PqntXyTaHy4mcs9PkMNeBP+iidZnhG1sPERvJLqVrPs=";
          "6.9.10.78" = "sha256-B5a4Pyf7uvENg5tVamoa4l0DIoJd9BIWBWw1aPbhVa8=";
          "6.9.10.79" = "sha256-TbZ5Nixb+PPzlvmS/6aMh1/esmGqcJAEOdK8guB2g1M=";
          "6.9.10.80" = "sha256-cU4/NCNUbkphIGoZ/G1DiyzdcepLnbYBzEtPtzUJo2s=";
          "6.9.10.81" = "sha256-53WqFkBm0R9wb+1Gw09MUo3Cppzcg+1AWltlEfE7Bl0=";
          "6.9.10.82" = "sha256-XXZuggJ1YMTOTTU0UB1Fk5PpCxA1dTRiRyYTrQFYgwE=";
          "6.9.10.83" = "sha256-68OFb8m8sSjbN8cyx6BRVLo6E5Gggh6bS0I8ldBTJnA=";
          "6.9.10.84" = "sha256-FOBCjHpoZ1GjbVJzOQ6pha/EESjLug1azka/KyrA/dY=";
          "6.9.10.85" = "sha256-dgbfQ4p5UX1ILXSW+He2zRbO/6noRl+2FJET8ByFV3E=";
          "6.9.10.86" = "sha256-gsWFtNH6WZpf1RA0LFUsIOaw7atNg3piqq7TS1s1aJA=";
          "6.9.10.87" = "sha256-L8N4n9Fixl86HpMs2C7wMB01kcyEBtZtxtvE6CkAI3k=";
          "6.9.10.88" = "sha256-YtTfg4FXzgwC8k1iStNpn514ZTwN6Yr9Cyasxm51f2s=";
          "6.9.10.89" = "sha256-9bpdIdFIUMts2AAhPzNX+FKmyikg+zlKojrOUouT108=";
          "6.9.10.90" = "sha256-t7IzWwXnXIDB9HLIZixJN1kE43jKedCYkJB42KQ/BLc=";
          "6.9.10.91" = "sha256-Lj9Twqh3mgrMgxXCyNGbyz/YAzCQNlH6YxHAVhzCj9E=";
          "6.9.10.92" = "sha256-Fwz/ikAelYaSUT0ZKQsSu2Onr0jRmi92QPv+fe3mDzo=";
          "6.9.10.93" = "sha256-6kpAMSVvLjD3M5zNNStamtYKJzo1/RVG38mElrsmg+E=";
          "6.9.10.94" = "sha256-1NeRhkf6MdYSgPL1a2zNCkkkDyY7ybCEWdFFt1MbpOI=";
          "6.9.10.95" = "sha256-PXUByzm9DxY/bjCA7Ejgljc22ctgEiZermctycwHXiE=";
          "6.9.10.96" = "sha256-Oh17LKmaBmJiLVCDQAm6XriJVbSHBDz0PGcm1gchLxQ=";
          "6.9.10.97" = "sha256-Q+nZ8qlUtv010Ty1ZaM3QO/t43t2n9yL+ciWMxvgaVo=";
          "6.9.11.0" = "sha256-kYCEjudF4CoCvtvOJDHD4t3bwCh9hpAIG7/STm/oZ6o=";
          "6.9.11.1" = "sha256-NxgRGulgC4ru8zOwPOUWHRmFFgvmdxQcjU1Cfayo79Y=";
          "6.9.11.2" = "sha256-/eAhtBZiaQa3O1YwgmDYrOaOnCBb9WDGyl3faBcbzXA=";
          "6.9.11.3" = "sha256-knjkyJ0sMrWmvn+bsDO0XSZOIiCi/99Kdo7TAx/nxbU=";
          "6.9.11.4" = "sha256-GbCCPOZQ3tTz5bEWx6iYS7+c4Sex7cQeEw4xPkTChgw=";
          "6.9.11.5" = "sha256-+GtMChAvfQybCv6Ee65jO/m7AJ0LTFUiSc8+sUhfoH4=";
          "6.9.11.6" = "sha256-a6MkjEOntTkaZjjH++CN4gMtt4RY5Y7n93DvvjbCPd0=";
          "6.9.11.7" = "sha256-/vKiGCXNjqQksqaVOPltZCFFA1YbLyIsS8ZQCNsMFIk=";
          "6.9.11.8" = "sha256-lljzIHo2YGzIidaSXgzkTsgyQGNqPgNUxeg/wv1Y73Y=";
          "6.9.11.9" = "sha256-Sif3Ch/q9RWfNbvKbTUq5XmXu6LkvI47aiFXenb4m9U=";
          "6.9.11.10" = "sha256-0zyo1yqAXjdVNanCrEUM8sh4uFSeEN4LYLBfM7zCRvw=";
          "6.9.11.11" = "sha256-H6e6ztsPX/adh0JjgDky9q7JYv8lUttgRZ2tpZ5PGqo=";
          "6.9.11.12" = "sha256-xUT9KAufdIRmm9SGwVWJdl/im7Op09LGQeFaoGsuHAQ=";
          "6.9.11.13" = "sha256-JtnCXIdWbLc2W4i5o8joUEZJT8MBW3TNGhKNB4wpS5o=";
          "6.9.11.14" = "sha256-4+6gnCOAUQBnpQa3jReWNmeTgB5k6TfpdUt6xSN2gLc=";
          "6.9.11.15" = "sha256-XnP9K7kd4FYXN5vrxEFFMWAex50I3uEGTfQaR8h4zzU=";
          "6.9.11.16" = "sha256-YXXWwi6i1eZJu6GIT+18PWA1OFH/K9mMZDHJTfI+yFc=";
          "6.9.11.17" = "sha256-TY/fPonzTY01dru+xbFQH1oNI5UmXGlWmorajz15ws0=";
          "6.9.11.18" = "sha256-PMuGxnHN64lgm9UOhHGpsx3/TQjqKTMx3awyAp7b+Hk=";
          "6.9.11.19" = "sha256-oxFLoXtavNTQhqyRlMMvDopmVzGCv1oPV1p8hkBeUI4=";
          "6.9.11.20" = "sha256-J8nKQvL75DikhqI97dAYRTw3rI2Zw6gXTHpE5nA9kOA=";
          "6.9.11.22" = "sha256-Hdbv7cYkc4vDiidhG1CcKZ/JWNxhODcKvTSGTAr4z6A=";
          "6.9.11.23" = "sha256-S5dWS05tSxgs6WyyMlXRqLu52L9NECMu48Sqv+rzXds=";
          "6.9.11.24" = "sha256-MhVw6n6TUfEBXth4v4VZYlDyjRCMxcWzVLctTeOqpHs=";
          "6.9.11.25" = "sha256-++gsnqe1idXZLlpWw8ZhvVdYeK/So/S8pLyQirmJwJY=";
          "6.9.11.26" = "sha256-4+s5JMFEurosrCgBhSlftykRSpnUYWBDGMOChKnTwyg=";
          "6.9.11.27" = "sha256-Ep9oaLttr0MYbs0FFO6gYlz/NYtb0IdQ3KcGNYaDiOQ=";
          "6.9.11.28" = "sha256-T3SpmOY5zh4W/019sLSeeCyHDiTGyo/Ld/OGwq9oRKM=";
          "6.9.11.29" = "sha256-9CXjH2TLSBoUFqA32I0E60Qja++DM05Vt61pL3HGEnA=";
          "6.9.11.30" = "sha256-WB6GE0HsV32uyNDi5dadjLCbf72h5zAWn0oOILNI9v4=";
          "6.9.11.31" = "sha256-WwwOFzUMJTgsFJ+BvmWgIWFO65SPmqa7kiqgXcbKw5Q=";
          "6.9.11.32" = "sha256-xbfZzFlZq3L4saoCey+/1pzldlJ7jlz3rgJBXrKk3j8=";
          "6.9.11.33" = "sha256-o0uHcVoysOBV8bUrIHxR1gsXfmpo/A/VnJcBFsqzrVI=";
          "6.9.11.34" = "sha256-atck7daQuJV0DPwqPk2Wb2iYfVL7tjChTHvAHCLkNo4=";
          "6.9.11.35" = "sha256-2W1NW/FyJFDDaAjrIhxVME/obGQNDrYrn1St5az61uE=";
          "6.9.11.36" = "sha256-BEqYJYZRDxW3RVskEVkQpisQY1IX/y0nKRgADaRjvIc=";
          "6.9.11.37" = "sha256-5XgE1+X4PJlmomzdy3dsynIBJfnpCr+L9h5c5K2/dKI=";
          "6.9.11.38" = "sha256-bFg50TNHEhPf7OPSrOQ71ZLcCUZ3+crpnVYKqXbz0fY=";
          "6.9.11.39" = "sha256-H5nDCHYqtK5tZ0pJpattfXeZ2FMCUkSQnz8fDp+cpeE=";
          "6.9.11.40" = "sha256-JsHZgPWjI8kxH3WucnLYTR56vmKDWl0m392G8hk1cks=";
          "6.9.11.41" = "sha256-LCgth08Ro2lScyE9GZOUxeGSKWjxhxviRsZPSeY73vE=";
          "6.9.11.42" = "sha256-X8N1zxykT1BcoPq5raJJ6UVL2B42rHJxpza5+LWXw1g=";
          "6.9.11.43" = "sha256-vmRl4SIZRvfK8mpCwQ8a+3X0FmVTO1TYIzRHpGRwfsI=";
          "6.9.11.44" = "sha256-g2wsHK9wo6gustGwPCfHXfnVVdtfYe6VnB9hhDEcJ8s=";
          "6.9.11.45" = "sha256-jW6Y31uPA9K4GOZn73EwL4zm0zRgHgGjCwD3xI2Pppo=";
          "6.9.11.46" = "sha256-vM0Fh3Uk+DR730G5qba8NzuiY6M2qOe/rJ5FqYS3kWc=";
          "6.9.11.47" = "sha256-93KMdbYpdXlYnNRfNoOhaWvDZiPoFaup9kCbPxiHegU=";
          "6.9.11.48" = "sha256-zhn7Tu3bZNY+Xxb1ZDuNX4dyMZIH0fwaD2EOyVBs/N8=";
          "6.9.11.49" = "sha256-KeBESVCveZAAMkCIA/BOMcQNkkJ/tWhc8nqbwtIJw1Q=";
          "6.9.11.50" = "sha256-8xuSoVoCuicGMP/8KusSe7N93nHXHYMQQOudes6hWO8=";
          "6.9.11.51" = "sha256-BsQ2NIbhBT5puz+iETdL2u1LqmeMqMzR84cx8NotNJc=";
          "6.9.11.52" = "sha256-J8zZTxb6j36LKVCPg2iXTClo6RiMkN9uPfIETGIuBZw=";
          "6.9.11.53" = "sha256-WI026TlLxza5UAsEDj+IdEBPrmWn9Cj3sv0eoseiJAY=";
          "6.9.11.54" = "sha256-4p+JsECou/Z56wpQhUE1bYowxzNZ9Gm70ZspC/KT9TA=";
          "6.9.11.55" = "sha256-fBlZ172z+D05QJkn0rKCmvdeJ3taxpo7wfNMKAP9xeo=";
          "6.9.11.56" = "sha256-Re0jMVLrRHcOHWE+e5rbra1dCZUnmGxi57gBq4Rf4b0=";
          "6.9.11.57" = "sha256-v6F7KfrZKoWTgdXoluu5X1ISIC+jRaU0xwulFQ+U+JY=";
          "6.9.11.59" = "sha256-MddSJHM/ibQQxbmaOluxLi2vbuCnXlEp+neR2sE0tqo=";
          "6.9.11.60" = "sha256-0yoR3JKuA7TIUxTexR1ox6adpJhoOR9QGC0iYCszThs=";
          "6.9.11.61" = "sha256-hiH2GcXJzhv3JgyPyPoBp0FAec97B3epsKBIoiyFZHo=";
          "6.9.11.62" = "sha256-ptY5IWyY+ltFxe/gOxY+IxP6EhqdB3ijqM1MiwHwPrM=";
          "6.9.12.0" = "sha256-0t17GM7jhVRJtEDqMxZMzcs3kWpTpZEnXG2cL3HVyk8=";
          "6.9.12.1" = "sha256-mnmcBU/1kly+tzBiSqOYViqsBVDzA4nqWq2+7aYAf5U=";
          "6.9.12.2" = "sha256-5xV4g95GAhcs2TaHr6TIb7EYqpdvHKR0KvLN2+V+dN8=";
          "6.9.12.3" = "sha256-RvjnIkzTSqqy3o5SIe0j01fRVK1j8abCjk+gplBTcZA=";
          "6.9.12.4" = "sha256-i6O93SuVoOROX/0/UpLqB6MG6RI6ijGkMrLo6s5/a/k=";
          "6.9.12.5" = "sha256-8Zr0bWeo9yLqqlIfy5D2RylnmlmK2QBPR2yT6XBsmCM=";
          "6.9.12.6" = "sha256-hH1ubGY1lsQBN2rOfykFV8UI3eGTs0O02TJZmB9sdL0=";
          "6.9.12.7" = "sha256-arvWr+cTDtunZSpJwDppllfWpxz2MaPIIBSjHI+TmW0=";
          "6.9.12.8" = "sha256-iUwF8KLDPzp+OscSURJBDOIWyrY1I4/Vvbp2INg+dFg=";
          "6.9.12.9" = "sha256-tRlZl2Nsf/17D5Tsd9THILGVCkOsJUJ0mB/PL/6yxTk=";
          "6.9.12.10" = "sha256-BOcFDcPCGix9MYn+O5yCLMrK3IhlHyZiEgCrgXdbJQk=";
          "6.9.12.11" = "sha256-hWzMKmiOFjFMRT9sTLqDWtTje88ERMnbU9Ku3cQJUhU=";
          "6.9.12.12" = "sha256-Kl7bdBgoys9C4HNEoKpxQdxle/nc+tb2zT4ndK/upH0=";
          "6.9.12.14" = "sha256-8oMZNOvMtESnztbf4uh/oGXs4Cp7KGJ+O+V0KN9GnJM=";
          "6.9.12.15" = "sha256-GnIo/BARFVoA0jy+0ZdzhtxQ59SV2i/kVrzLTjET/xM=";
          "6.9.12.16" = "sha256-kYDDK49DrT04wKXeSiCOZsenn0IlDwgqqmFUzarbY10=";
          "6.9.12.17" = "sha256-RTxCyxyDezoSUVB0PT9lkdFX48p1Ou52CptfHAcMUqw=";
          "6.9.12.18" = "sha256-b/osyPhmG+3X//6GFiRFqMoXLU84tPYln/6CTMwnNf0=";
          "6.9.12.19" = "sha256-LxhPH1w+GYSTR7K0rLbdB0KQkD02+lkklW7gbIXd94M=";
          "6.9.12.20" = "sha256-j6et236sLdQXx/vtRv+d1WFKv3zv6k14Y3Uwa+wmWbE=";
          "6.9.12.21" = "sha256-Xlsji7NISeeyrDkWB0do6nLhqRVQDcraeAZAWelcoKc=";
          "6.9.12.22" = "sha256-L2nwhLTB0w1piYkpt7asVFKjzM6VK+dmtCzUvuibbtQ=";
          "6.9.12.23" = "sha256-F/1mKdThTwzYQy/xpPHWXsMSVJ3P1AnrBisJZuMU56w=";
          "6.9.12.24" = "sha256-mN+3keAu93Zcaq91Z7ibuybQ7Y8s4dvDtjQQMeRp8W4=";
          "6.9.12.25" = "sha256-uK2RoMHcsvweX3DexXuY9hQ3eHQ0qH/E9qeO60uFgdU=";
          "6.9.12.26" = "sha256-8MCyfO9Pa4PSlPWBcR4Zevrb18/FCO+/1qdvFWOpYPQ=";
          "6.9.12.27" = "sha256-LcgDfJjnzvVAGL8SZZoKFgLLQcUS5ydjJp/UYlNhwGk=";
          "6.9.12.28" = "sha256-MVZOAXEQKH1nW7mXIztzpvtb1iZxyn9whQPSYjL4WYs=";
          "6.9.12.29" = "sha256-wd2Bs/f4h1w8ehpzAps8psa2B2m92VAKpXQViUnMrG4=";
          "6.9.12.30" = "sha256-TV7UHpWCDhY5D4aygvPIpP+Jzmm8CxhNdrX7xZiZug8=";
          "6.9.12.31" = "sha256-ucFEV7r8X5QJcAmlK62INdhnKfQtmURiLS1Y/f+dd5c=";
          "6.9.12.32" = "sha256-YZQ7ca4BvazlqNFb7kw+5gcAHQJulMC/4qTDsqMSyRo=";
          "6.9.12.33" = "sha256-gBWNAQsW0ejlP7aw/j3cO+x+0PkhLNZJ5k4LZJuMWVw=";
          "6.9.12.34" = "sha256-mQ+T85rjb5F8ZPflkpgQFQ3kFrJ16K/CWA/epoviglU=";
          "6.9.12.35" = "sha256-1pi0v7GCSRgNP9x/IlgjzwS8M541592WDaERm65sToM=";
          "6.9.12.36" = "sha256-VCzXvlh2bTmmwlerhelV6zgQZs6JJPJjYra7XEmJm2o=";
          "6.9.12.37" = "sha256-XMJGdxRRBckYeXjhV1zmbqwm3CYJb5J6Nlq9TFi1I8U=";
          "6.9.12.38" = "sha256-IJ0sYOGTctptowgASCb45QBEibwoG22UEMEIZVkVY0w=";
          "6.9.12.39" = "sha256-8eoEQBKDWAn5spR5qNmaVirUs8JxAYwqgTJ/Jz5yx/4=";
          "6.9.12.40" = "sha256-IHQQYBTXhQlu8AaL0NFku+ubBYapJkeZR0g+TeRpOio=";
          "6.9.12.41" = "sha256-w3G8C5toj6sj50XRZjW1lJEpBnq4YAu/+9z+b7LjtDY=";
          "6.9.12.42" = "sha256-U9jDXybsPxmSlXiALrB+fdHbYJERZWoROyqG08KXNFU=";
          "6.9.12.43" = "sha256-tUdMu7b40EAKOrNSE2WIGRgTf/wgvTxk9otkYwVnOJA=";
          "6.9.12.44" = "sha256-iaxQ1QdiKFpK6lfA9bAbT+FYT8N+H5AxQ5CkfXM5MGQ=";
          "6.9.12.45" = "sha256-PTPyDmNGLleAke4cLFWP11DJBwM8spP703WqjgRFGd8=";
          "6.9.12.46" = "sha256-i3kJlm9DEHaPGTKzFIpatPQvOYNTm7fqIf110/m4aBQ=";
          "6.9.12.47" = "sha256-6TdWtfCbVjLPkzkv6KTW9DLu1mv3rmjbF/XEUv0t0/c=";
          "6.9.12.48" = "sha256-r0boyqj8hx935s1VcT/cZg2A2IA/6zu1mRvYLhi93RU=";
          "6.9.12.49" = "sha256-gVHQZicmn6WCTkziMakAW+0cZ08yVlVNKpcwt3s3xsM=";
          "6.9.12.50" = "sha256-Nsm+kPYVjjblSWvtbVOap70f4lCcmpEeAe21KD9qDbI=";
          "6.9.12.51" = "sha256-aZzZeehF+WuuMJrfLGrLGh7M8BkHwSo+90P1pLmhiXs=";
          "6.9.12.52" = "sha256-Azu7KwchkzfuSexD07NoE7CmuSu0CJvjmrzrSO3F4TU=";
          "6.9.12.53" = "sha256-/BDluWVoHXi+Od9E/odX/olV991HQUpwXIyrZK7yfWk=";
          "6.9.12.54" = "sha256-rw2Izb/YFM6iMelQNnxNElHhE3G4Suq9pd32PcW+dgo=";
          "6.9.12.55" = "sha256-7xn2Do9+lOMbbNzSafbckfGKVpzCY1yO/2TAbMCIt8k=";
          "6.9.12.56" = "sha256-GsXrKMWh9+Y6sAgcseh+uaI6QufjN59cwr3Q3bBwDDI=";
          "6.9.12.57" = "sha256-t4ZU69hqF83AYFR7UzHRYxBCxT9mRQUZn408/3hIwks=";
          "6.9.12.58" = "sha256-b3d0taG9BqbWfaACUq2I2iGX0NiJWcWZ//bE/IFiiXM=";
          "6.9.12.59" = "sha256-EWyyFlPsYT/PNW6fwdzYVd3O8NK1SC5tchy3FKqvs4A=";
          "6.9.12.60" = "sha256-BrY50gzs4zKU8y6XaFmp8fFLnpI9a0YExz2r2USGq9A=";
          "6.9.12.61" = "sha256-cbLKwvZDHOxd6O/RQwNnnlNj/woMDlLJT9Om0meUBZU=";
          "6.9.12.62" = "sha256-IetMWk8Pnnbx5n+2og97HkN0NG7ZNRvsmJjzcNey8DU=";
          "6.9.12.63" = "sha256-II6N2hIfUayKEjCsXexXtzZhIK4rCwokPEB1fHd20eo=";
          "6.9.12.64" = "sha256-P9KPUt2K8OiWwpu9R0kyZhPsaIHOM/j7a9VgWhmE4Cc=";
          "6.9.12.65" = "sha256-aJUMgrFslgt3OxL9DnZAvU54g/dK/uhvqUjtC3mIHVU=";
          "6.9.12.66" = "sha256-ZoOkLE7ev6eIji4wIEaB1lOUrUEZLb1kMsBZPJKsV0k=";
          "6.9.12.67" = "sha256-PgGZDhVXSR7+42ddOVgRrJ156nF9+TH9KKPFOPOK3dU=";
          "6.9.12.68" = "sha256-3p6qCrxw2Q5eCPt7HthtFLeuEgQLpx+CIHfHZf3Fphw=";
          "6.9.12.69" = "sha256-zOCPp5jhgA8rA0P3MQ+3fPOUmstwP3b1RB6pxuYiefM=";
          "6.9.12.70" = "sha256-oDbJ5M9hLPZbUiRYAdtsyhLf/Pkh7Fle6eR2iC8CM4k=";
          "6.9.12.71" = "sha256-gXtuzVEOQxfQZMivqr8VtvMCsPXEtzaUjGT9dszYt4g=";
          "6.9.12.72" = "sha256-vqgPp5lhMB+snwa8kmMU10vXEaBu3/XrQZD9GBtq74M=";
          "6.9.12.73" = "sha256-gf7Gj+reRaQro6OWyDJdnbb73LACwkXInL2tEiTYnck=";
          "6.9.12.74" = "sha256-qPoCGq1g7tJEILLzJJT+AEvqjKNkYld0MZAAelVhvNA=";
          "6.9.12.75" = "sha256-OE8yMzR6vFBz/xKLO7Nu1d7Y/FlQKofXkZNsOVU+eY4=";
          "6.9.12.76" = "sha256-jbxtZH7BGvzewCzZyLDYQfnr4/egCobRAIckNTBeLZE=";
          "6.9.12.77" = "sha256-StJGuYuKOa4QNFeRyXLeJk5gN27XUgVc6XRO8qUo1ao=";
          "6.9.12.78" = "sha256-uchyc/HC2wMnnjvq1zUul8XJ78EdnO9yUovkQwIONmU=";
          "6.9.12.79" = "sha256-IkZhm3ZCNq7tOOS5SuRKjhezji1J2tuth+B7y4PHxng=";
          "6.9.12.80" = "sha256-jdU36DPDbhqnMtgX62y++Cvzf77jRLlbwYF+b8PO1fA=";
          "6.9.12.81" = "sha256-dZAU/zSdg7EcQQS0mGH7tdp4Oi6jRi/KeVgWgIEQncU=";
          "6.9.12.82" = "sha256-VHIeeTP0FaPX5hpevn0syBsmlRxUGHcix/X8iNpSWnU=";
          "6.9.12.83" = "sha256-vI9pEVR18PByOFo3x3LJa52m4YM+kO+qE2q+V2Wn7q0=";
          "6.9.12.84" = "sha256-O1oGjdAgdRPuPfOIoYdIuE6jNsszK9NZR/yPwjytFp0=";
          "6.9.12.85" = "sha256-0PoWFI057VlKUOTDgYpbjJnfmxKIJg+hu6xJpdlCeng=";
          "6.9.12.86" = "sha256-vu23FhoaeFVAAMhyDBntWUpaAUpKM2+h7tDDbpInqes=";
          "6.9.12.87" = "sha256-E7IwGcj6Jbd7KVnxrKv194esG+sIYEFDo8ffkKXgoyc=";
          "6.9.12.88" = "sha256-1CwLUUAb00NSXLNaEVC2OYPEYDVtUAwIk/GMfK5xvuI=";
          "6.9.12.89" = "sha256-kplg1TMyL5b0bvoeRKzbnFuYgeY6STdt1MP6ga5CL5s=";
          "6.9.12.90" = "sha256-0XvatLo9vnNQJsu+ggRqKOitNv+L8JC+N7009K7cjXg=";
          "6.9.12.91" = "sha256-1V+QaJfugG6Pw7pKIK/iKQYDQ12z93VSIDXFATWPWzI=";
          "6.9.12.92" = "sha256-IfLFG34jW1pSylZnluQKAawbscoa/qCzVSzgZJm3nTk=";
          "6.9.12.93" =
            perlModuleRepair definition "6.9.12.93"
              "sha256-pE//lZfl70B2Ai5APmLQ4aO8XDIY/UJLHDBaFN/S7k0=";
          "6.9.12.94" = "sha256-GUrE2dJgSaPSWPql5vvVo9QJGTdWV4nb0i7C+6kUkc0=";
          "6.9.12.95" = "sha256-9a1alAVhZ1qQMYM5gG5SwllqHmm43GVBLNPD3pVYUvY=";
          "6.9.12.96" = "sha256-YkxDqPDFeeXVlG89/VcCelo7CubUajY3d6aXKjM19WM=";
          "6.9.12.97" = "sha256-gI53KtLSMMOmh7xiyg3Rt5oP6DZYrgYzN1K6NA2NTvQ=";
          "6.9.12.98" = "sha256-az5i3Nv9ohoR3Ak+Rl66aFBj6UhMOojmtjgseLJzs3A=";
          "6.9.12.99" =
            coderRepair definition "6.9.12.99" "bmp-row-stride" "coders/bmp.c"
              "sha256-l0zGcoOJ23ounso5gI6aE+ndAVsXvo8BlKmzlK06bgw=";
          "6.9.13.0" = "sha256-KIXeSehGSBKt2BmJvUACMdr2aCX3Daa2F86lVLg7WV0=";
          "6.9.13.1" = "sha256-8uy341LGrL7LRDZuQVcBdm1U1RSZFgdzdCvxY3iKMbI=";
          "6.9.13.2" = "sha256-+GG/oIR2jAjjXg8olrWZmRqJQcyrkC6G7o8oTv8AxjE=";
          "6.9.13.3" = "sha256-ql3Lwn1uob8WEOTrN4CvhwsUveHSwjgGddyqyOoFDK8=";
          "6.9.13.4" = "sha256-qpEJVEHhRe297Hewf2mJqeAUBnUJ4HKBFVK5EtVq44E=";
          "6.9.13.5" = "sha256-hQOVlQAlZI6R8QICx9pnj5Bmx5iNu9nnIPaqrS2DhJo=";
          "6.9.13.6" = "sha256-yPVv5oOX5nioZMcuaUmViJepTcgWYK+B/JJRUL3GF7M=";
          "6.9.13.7" = "sha256-uI5EcTIuugFA8KU786+YUukBAs90xYY5qAL9s+IbFkY=";
          "6.9.13.8" = "sha256-bA9A/5iSnRWxMqCZ3DMbPJbKl0irhpyEVE6e92P4NjE=";
          "6.9.13.9" = "sha256-BhN1bjH2nL0YVzMVxdJ9m1GskvmeLNNz+N8VT6OSwHU=";
          "6.9.13.10" = "sha256-TwfR29fLfcOpvvkM0OugZ/hIeJVmXyamLo2DEsw6u7A=";
          "6.9.13.11" = "sha256-DHC9CTNGNy9UFTyhtEjI+AHAgMU2nKRPtviF/fK7YOA=";
          "6.9.13.12" = "sha256-Hdbh/Cy+GscA1Hn7HT26EeH8P0arHGgKaZKl6GhXdGM=";
          "6.9.13.13" = "sha256-SBj36LdpJM3he7hDh5RuKwyYx6c1wuaG1Uy2AL7XTJo=";
          "6.9.13.14" = "sha256-i7t942VGxg9OvTf53OU+cTp47+7ipCRtU0cz4yqM8Uk=";
          "6.9.13.15" = "sha256-D5xm5cl1e7ekHVdwhqJADaJFlUSDRfCq3Go8sJ9GSkc=";
          "6.9.13.16" = "sha256-qwTtwbC27jn9f1aBJcGx7BK720H5emiI9c3oYiYQrjA=";
          "6.9.13.17" = "sha256-5HaCwQpzAwT9eNNJcxRYHAvcm//m0QMgG+ynsuHV0IY=";
          "6.9.13.18" = "sha256-BiCXPqZf4gRLlg3+bmupEK0CbUQiQO2EdmxX1gpPUdk=";
          "6.9.13.19" = "sha256-1WcIgAUwfmIx/MKPEUoaKdcEgq1HS14xEApMQcqfc5s=";
          "6.9.13.21" = "sha256-NqcgXHPbkQes7Fu3WU46+948wIqJ8KIqFe6tOHJE+gU=";
          "6.9.13.22" = "sha256-XK3PRjY6RO4PgbhwQ+OaN2Ic9jfI/t3vc7lgoVY8+LU=";
          "6.9.13.23" = "sha256-REdAe4e+mCXFYHc4r9Ww3FXM6e8MPrxWd6DF8gaFrV4=";
          "6.9.13.24" = "sha256-8U6DHp1w1EAGUCW+VrA5lIovWpO8AN3SkT2stzb/kfo=";
          "6.9.13.25" = "sha256-GChyqwp9u5tAtnbxOk9F15MdMTpms8mD37K+QJl7QEE=";
          "6.9.13.26" = "sha256-/PI1/Ui+GB2HEfLJ4eYeRJj75kp6K7XFbkH7Qa4dwVg=";
          "6.9.13.27" = "sha256-8wN1N7I8pOMvMSU+mfeE3H4l5YNKIGvEZML1U3RLv6g=";
          "6.9.13.28" = "sha256-bYLWwdr/n+urg8HaC95ba9nQoZ3qEm4TkhbXlg8Rruc=";
          "6.9.13.29" = "sha256-gipHLytCqeEWU2KR1zvDdVMqhpCJLUGRhVlx13GY7aw=";
          "6.9.13.30" = "sha256-LXvq6EKhcmE4BL7MTSsbedYhfO0hUxG44cMoVl1mEr4=";
          "6.9.13.31" = "sha256-J1aVZOekC6r9dfFVMiWrKvdyir54wdylLJAfgIjuAG4=";
          "6.9.13.32" = "sha256-uwQsGbalKLk4RcuDmYv2os9wlSxC5fyr06FpqyBiEkM=";
          "6.9.13.33" = "sha256-oaN1O2FrkNNCz/Ao65q4of0kpl6d7FrcqK9Wnj0MV1k=";
          "6.9.13.34" = "sha256-CFTuvNL7OciUrX9+cRoeoNUFEGM10kj99TwfRAW9j9E=";
          "6.9.13.35" = "sha256-tt8DZR9VUZSavIEVh7svgVvDMWF6Ysmsgy6M6L/ny9k=";
          "6.9.13.36" = "sha256-1x1d/VA2O73YzPV5jMVNyraSFjijSexA/xlLUhZJqic=";
          "6.9.13.37" = "sha256-bEPiTKIdsNr82JSyuI5aQOOLUmqUoyBK2oEqzxahEHg=";
          "6.9.13.38" = "sha256-MDKaNNmc9LqjyHA1FHtcPQm4YgGo33CRYLwtIEf+YHE=";
          "6.9.13.39" = "sha256-rG19229w6tP2ngyb0CVqValLcq5dSKF159e1zOMbbZU=";
          "6.9.13.40" = "sha256-B9Xg8VDVBlxu2ldlsdPQY27CpbmQCcRluUViAEMsBwQ=";
          "6.9.13.41" = "sha256-fb6bDLt+p9M1J6juDCu9BzteAImHWyA0WodCbLVx/XU=";
          "6.9.13.42" = "sha256-dKh2UdMTV/fFet6xIBf2ZaqAaRYFcOxy9QFnQolfbo8=";
          "6.9.13.43" = "sha256-rKXbYOiizcMmluctFoX+E3sebagm6bT7/nEfeZkvo3I=";
          "6.9.13.44" = "sha256-PJuFNZm/tlsQ/T68fXXECKnSPcw5Dey3UX/9GlGGww8=";
          "6.9.13.45" = "sha256-VxWpKON0xx+ge2KlKxlISA4pvUXw6hqp6RbaPxXKcxA=";
          "6.9.13.46" = "sha256-c3uWXLMIpFD0SFFtO0zL9l79+kiwFzsboHrO8TOO3fk=";
          "6.9.13.47" = "sha256-zGkKO5roopqgltkDKKbowNoHFArndAv/tPIEb7ngtjI=";
          "6.9.13.48" = "sha256-J37aL0fVxL4+9aO+YYlDqLT/ZeXeLhWnOUnuvbcaoIo=";
          "6.9.13.49" = "sha256-5Ol/Ym6jgHXsNAqy9xzHt2Td2JDDLZecxlACVVxtJLo=";
          "6.9.13.50" = "sha256-fvhpBUStJD3M++b6RFrZiibOyXIrDoagGQ5Gy6ogRAE=";
          "6.9.13.51" = "sha256-IS7gyfUrLTgvq6iqKC7SIr8UyeGCI39rwE4hhaheIlQ=";
          "6.9.13.52" = "sha256-qU4umL7cmoZqy6V1stTvN8a03pAiSgScfjKOoMaiA+g=";
          "6.9.13.53" = "sha256-PAaKOCGTePPjNOCnWPgQnEFA3yQVHwKKKstx/9IoA2Y=";
          "6.9.13.54" = "sha256-DPHtu7f3oRPTRjOtyF6sSuxH2ZHqw5/jziX/41zWbYU=";
          "6.9.13.55" = "sha256-s73M7QAF7pkGcsfPEigYij/Ig2ZxS7eUaRFUj7X3Nhs=";
          "6.9.13.56" = "sha256-l4s2GLBpdXiDj5VYWl/wkq+VcjA4FDRstLZPUEv5lhE=";
          "6.9.13.57" = "sha256-Mslp12ULJTDeag0+mmnhPWaBcbjue0RPPspQ+53jo+g=";
          "6.9.13.58" = "sha256-lcmfeWVorBNJMZV+xuWb4tnvZeH2nsVzbWBklueGMxs=";
          "6.9.13.59" = "sha256-hn8hlJOUWQR0dUdffBVBPkbFKay1f3eQgCmJAVCMxOM=";
          "6.9.13.60" = "sha256-Au/2Bghs++Z4xF4qPSYrUTLn1lEh1EYDVLJPIOwX45M=";
          "6.9.13.61" = "sha256-vPlJOaaeL/rTJzkvt2fW2CW3MW8vQ0NKjoYAEJek5Ck=";
          "7.0.1.0" = "sha256-m3QC/WrfAfS45eh7D8m8lu5r6eBj9ZNNmj/ObOegMkE=";
          "7.0.1.1" = "sha256-9A//bZrxKfS72qn2vK6f2HGtKW68Yey3ftYNUpL/LdE=";
          "7.0.1.2" = "sha256-qetOV+tlC6PoMn5Kl8QUZOVB6Vci5s2b1F5y8nQBzRE=";
          "7.0.1.3" = "sha256-PJbiRBO/qrusnGIV3CzJbkiWtboe34FRKPgqx+efMHA=";
          "7.0.1.4" = "sha256-HuOhreYYTyK102nKK9tAP4jS3KR+wwIgD5AQGSGgZDI=";
          "7.0.1.5" = "sha256-epJsy0y8kxAacWABwJzs8jFZryO3+94VGEU8H1q0H4M=";
          "7.0.1.7" = "sha256-Ssi22FCk07AI5JbbHkcYJPW2oVDImsUy6CeCv6uNlCo=";
          "7.0.1.8" = "sha256-WKFPG+y+sOC1+vYu0h+T/3pguc4demF+JO3GIWZM4/c=";
          "7.0.1.9" = "sha256-Uvpvf9BpEzTGkptaDETwnzyI+FL8tusJ1kbT+07ZSV0=";
          "7.0.1.10" = "sha256-TYMTd2ZtXGqcyWOnB6I9iJrWqvHpSG8YMA4hDKKdBNY=";
          "7.0.2.0" = "sha256-bh+/uQUFW/hJBKA9l6CEbNAkZYrG1PT8jOW7LriXODo=";
          "7.0.2.1" = "sha256-ZTWVbgJB1fjxUaJnhn0nqzGINjZ+UkP2ILQgiOnPTTA=";
          "7.0.2.2" = "sha256-yaOVL4VfOfeKm7OQl/pLKkMEmQzPH+2t2WaZqdhr64k=";
          "7.0.2.3" = "sha256-lT0rt6JxIT/MlPdvwIq7oPZ83YnBS5g85y9uj7IU4sg=";
          "7.0.2.4" = "sha256-yP5pPaXOyjK+3lTNkzlhSV+X94nr16ugsA1yrJK/DCI=";
          "7.0.2.5" = "sha256-+F+K0J66mtvKA/fP2PrKcS+Molj2FSVYZi5a+P9+qfI=";
          "7.0.2.6" = "sha256-fUnKgDD4lcaDyuacUtjt/Eh23mUfW4v9vqkH4iJIC9M=";
          "7.0.2.7" = "sha256-8vGKl/hhwWaL79r/DMOqr7IRGEeqsCioi0wssBes+6o=";
          "7.0.2.8" = "sha256-EkJsa+kQo9AaGxqNiKIWYHAnQX6CoPsnY+Ff0fWN5uw=";
          "7.0.2.9" = "sha256-P37lh1qf3hSOXPxxWKj6goWDJnc9953jAI+bwOn7xOw=";
          "7.0.2.10" = "sha256-D++EXTUWosQQR6/4vxm9gS3ZTPdNH0yaQj6PxCKYGw4=";
          "7.0.3.0" = "sha256-VXRDrRiYidOEDSC8+s7WGJbUpojR1mJHnyxDncUa7LI=";
          "7.0.3.1" = "sha256-kH4cR4EZk9lZiNhB6J1Fw3eVsyb0UXURX8L+1roDs/Y=";
          "7.0.3.2" = "sha256-aRyzVjDRSMCQn6kOwzPYED2qlQygvxadGnwxLIMDF2s=";
          "7.0.3.3" = "sha256-KBexm0U6UCnAUZ3keckyRm1ZHDbHkPtOFu07Wnrn7SE=";
          "7.0.3.4" = "sha256-tetY7nLeAccnT+4OQkEK/ohUcNi8YhhDhUPlaeknfCw=";
          "7.0.3.5" = "sha256-7liGgyCQxUfs1QiN++CCwQRbjti/1Bt16ZS3DllbC2Y=";
          "7.0.3.6" = "sha256-Jh3D7KjmUdFyoUKzTOzBRFEYEXgRL80XPcs3MJyoTe4=";
          "7.0.3.7" = "sha256-osy96DS9IOar3o/381W9WzZ9tNB92MixmORiupG01Y0=";
          "7.0.3.8" = "sha256-HluKRrOU6EudoAoNabg6rcrMu+2/3MUPARyFUqeA7qQ=";
          "7.0.3.9" = "sha256-tAolWC5aMaD5yGOB6n5GRS9qEMXBp4PM38pjfoUrCS0=";
          "7.0.3.10" = "sha256-FJ4J0ODHBkPmh6Ewi9qwXArqQlimVJgVV220zSsmLT4=";
          "7.0.4.0" = "sha256-UEQDd7QXlK0nZEpLzAd/7R8DuYSM2S1APSw+GYbdBKw=";
          "7.0.4.1" = "sha256-7V+hzd+dRX2ML206EAFAMvd+aR2U+6IXwjcNlHnBJto=";
          "7.0.4.2" = "sha256-oU9CwTevK8LuvD8bpshl0CilyqNBNcCEcK/+0lihvoc=";
          "7.0.4.3" = "sha256-11yNy3ETUIMNEbqijYzNQnjAibMz1nRB+rItsbQJoDE=";
          "7.0.4.4" = "sha256-F/7+Qkb6VvtgwJqOaOCgotYpAs6ETnZq4dUYjh6IHEU=";
          "7.0.4.5" = "sha256-LoiybzoVJXl7ZPAJhsNBnLVrHfQo2NSW5SmPAV2ska8=";
          "7.0.4.6" = "sha256-14TO6oKMiA7wuc/1quG/aF67eJ/RN7GJF7KFytU4pK0=";
          "7.0.4.7" = "sha256-uhDMoUinqMK+/dQdfQP+1tn76Q18AVYRiIgD/5f2MmM=";
          "7.0.4.8" = "sha256-+POQbX1Y+ynDFK7kYdbpfLtXdmYbT36okkBPvAI5dMo=";
          "7.0.4.9" = "sha256-AIziT1TTRfXxDkRbE4P1kBTkNld4VfcTFz/YZdAjDQ0=";
          "7.0.4.10" = "sha256-DwmLbdNjcRMsrbxARr/8UixKVKDwuP6r8RLib4ZYGJ4=";
          "7.0.5.0" =
            perlModuleRepair definition "7.0.5.0"
              "sha256-8sDjFgad9jDkL2OmNQaO2UP7PTcWJ+yZicO0YLaeJ1g=";
          "7.0.5.1" = "sha256-OGrVOzcutpHwDQWxpx/M+XIkpIoKS/sOFt2+b8V2wgE=";
          "7.0.5.2" = "sha256-2c97c2IMlv+i6bLCzPsFBPwXdoOO01e6dyXwYJnlbk8=";
          "7.0.5.3" =
            perlModuleRepair definition "7.0.5.3"
              "sha256-vRmhplQ/qIUvoopOwQOVANO+XJfEjusuYi6df1m8ke4=";
          "7.0.5.4" = "sha256-PKnvTPmpMcwzsJi+bfmyUEcd1jdtIQldPHHbKmiOagw=";
          "7.0.5.5" = "sha256-Iwavsl98H61KOuoEmB5C5hEbmiVk920K/OQA1rVx/dI=";
          "7.0.5.6" = "sha256-4MKFfA0uO36pRUNDEulmHaXzyKy8VxtdgehiWezn4x0=";
          "7.0.5.7" = "sha256-XbAO5r39VAocTKGfjWlyFN6aiIJe/xCRmze8N2dT3U4=";
          "7.0.5.8" =
            coderRepair definition "7.0.5.8" "openjpeg-ping" "coders/jp2.c"
              "sha256-qbrduy+/FZAS47uXnzhvF2D9Np5rjj/AsbT87shodXA=";
          "7.0.5.9" = "sha256-uFsmng7RYo6I6EAFOCP4ozwxSyJx8Edi9D0z6dC00mQ=";
          "7.0.5.10" = "sha256-vZZdNqZcvNQg7HmlCaXODs3+8DZ3DNyH/NU3S57RXqc=";
          "7.0.6.0" = "sha256-OmshNS7Q65hL29CUNHHfhgW5eLUnElkh6X5bQE8r7jo=";
          "7.0.6.1" = "sha256-ErLHIpbGNgL1KxHbuBIxKFTqv+TLnPg03RHkchzhLVw=";
          "7.0.6.2" = "sha256-RVgFtrFji6HyTYaBy6Lf6l/53oa6JyxlXaxsr9najew=";
          "7.0.6.3" = "sha256-L3ZKITZGvLqhp8q3mp0T779lclhWDBUHkYwUCR9AnFc=";
          "7.0.6.4" = "sha256-kUTJ7vNc3XLdjV+1GW2DYzL3XFPL8+HFDTXL8QZ3O/c=";
          "7.0.6.5" = "sha256-3fm1Fcxdo4f/GxmHTFEiT5iIfJw4kr+0chMQ+2Lr/TU=";
          "7.0.6.6" = "sha256-7eHct40eSm6h4BgXsbOF6IYuYVdov33PUFcISb4LgzM=";
          "7.0.6.7" = "sha256-dQiE5bMecvVo1X2uqxA0srDwni6/YOS8fmcSCRvCyRk=";
          "7.0.6.8" = "sha256-0Bg04dOz4oupd0pPJLUgT9RQYlHC/Wy0OOCxcS2VYNk=";
          "7.0.6.9" = "sha256-cIoqOvt+4x435ivENvURZvlmE4NhniyOihBTbJH2/ik=";
          "7.0.7.0" = "sha256-gy8/uia+NTNftWBf9mNAqEz0DQdWnuLIw7I3apvRZrk=";
          "7.0.7.1" = "sha256-WkXilQnbsjeTqcjbXEfvERTB7oLJymAFPq8Gs/wkPiw=";
          "7.0.7.2" = "sha256-RPHothNGz5PCg75QkRuICDziKEcCH22vq4GBd3/a0X8=";
          "7.0.7.3" = "sha256-5jm41pVZPvrP7Vhxkxgt+LZWlg9MQCOU/fm2bQxiN/U=";
          "7.0.7.4" = "sha256-ERJ0Ft/fLJnzPGcbdqAyL6XXRTRgiWhA9Vgaqa/NdQ4=";
          "7.0.7.5" = "sha256-Wuwo1vrhZooIn4L0q2J+i7UVPifnzp1rJ4e58Xh91/U=";
          "7.0.7.6" = "sha256-I/zUT/rKGXYzhiKTqRmyUIcrDrERkB+locEXoV+vgGw=";
          "7.0.7.8" = "sha256-Gf/TP6in0LfYBWeAZaPyechSwayy9WKQS5qQsp4WExQ=";
          "7.0.7.9" = "sha256-ezyimEs9PRJI8+1NCzOe5TkBYRJDryJ614FR6oLsrcI=";
          "7.0.7.10" = "sha256-kk0RYe0jmby3L5hBkHKzEwpGbgfZpvzkPSdFj/qQf/o=";
          "7.0.7.11" = "sha256-rxnyQPj6LDup41I4mEMyziRtm6jPRTXoVkYk9XJG5k0=";
          "7.0.7.12" =
            coderRepair definition "7.0.7.12" "webp-progress-context" "coders/webp.c"
              "sha256-HyMDLgJyWcPlZZbEazisMIiPOhZiBLuBpSXyM3Go+VE=";
          "7.0.7.13" =
            coderRepair definition "7.0.7.13" "webp-progress-context" "coders/webp.c"
              "sha256-dQdHI5//kZaau6lQg5iLylbxnjvN0e4mAVC4zhZRYuo=";
          "7.0.7.14" =
            coderRepair definition "7.0.7.14" "webp-progress-context" "coders/webp.c"
              "sha256-V/xLGcCigbi63+KEd7R/1qfovhyzJIGbyHw1qh7Gw/8=";
          "7.0.7.15" =
            coderRepair definition "7.0.7.15" "webp-progress-context" "coders/webp.c"
              "sha256-s25EMMxErP8tEfYNs4iTCfpJR1dkY4TapOH2X1ameSg=";
          "7.0.7.16" = "sha256-vY11eZm1alW9G0+iVzWhWSEjHRz+fg7Jbr1y5/uGdDQ=";
          "7.0.7.17" = "sha256-psQ0CexU3t7AuKToydFrGQUoZFB8tBpbxqmva1jX84s=";
          "7.0.7.18" = "sha256-uKUwQn+v72FsWm5sQbsoTlFbd0AmU1NumGcpIizYPvI=";
          "7.0.7.19" = "sha256-KSHvNZMuJLUgvTEfUpV3TlZhF761Gj4BIDnjLI8BMBA=";
          "7.0.7.20" = "sha256-1aGBLgZgGPwZ7syFhF7YYzlPZ7+eh0NI5cKz8HCcmhw=";
          "7.0.7.21" = "sha256-4AufMDx713tqIfYU4memfnJPolRIuYObF4pWIRmdHvI=";
          "7.0.7.22" = "sha256-zgYKVubYp8Ua9gPdFNne00gKcc5nXXvCpVMu8ftze5M=";
          "7.0.7.23" = "sha256-HfIj5hnPrRzsne26nTEML4+70doKRprOw0qxxMU0fY4=";
          "7.0.7.24" = "sha256-JXEafv1IfBYCdX+cvz812617NXMQxpzaAxtB49OzQiA=";
          "7.0.7.25" = "sha256-AZli4+4gSfR7OyHjXvWTfjxDNpOVyExZSxLijgqt+kc=";
          "7.0.7.26" = "sha256-IC1uAjfFIpp1FmEHSGUvDm3pvTWVMkAm4MPQ3t1lJBE=";
          "7.0.7.27" = "sha256-cjoo+cvFxhMPSWBl/AHIOQg+l78+STD5QKA8AVUEYXA=";
          "7.0.7.28" = "sha256-viw03q5wVLvV9lMldcC8syXsIEsnbRaCgVxcqpttu/c=";
          "7.0.7.29" =
            coderRepair definition "7.0.7.29" "svg-compliance" "MagickCore/draw.c"
              "sha256-vhcdE+WLsZaFs2CA7fnTa5uVYzsDMfv35wtZl6NQHWU=";
          "7.0.7.30" = "sha256-3ZjZ4bq2eLfoaykreQOy81fQGl7kkyiD2BbOvqXUPJQ=";
          "7.0.7.31" =
            perlModuleRepair definition "7.0.7.31"
              "sha256-Igjra5NV/aQnntGGFSODCuwfmwo5v4wgcY0cj1rUJxA=";
          "7.0.7.32" = "sha256-8Xha34u/N4tH54nHTC/Z691ewcTeEuUzBvj261tV1lY=";
          "7.0.7.33" = "sha256-s+gQ//zPDnHOAzOP56a/BIWSL6eaLcNCbe9NWmbArVk=";
          "7.0.7.34" = "sha256-lJliYJ3c3KwVLsT/KMMLaTEIMIrAeyc6OJwyLFxkelE=";
          "7.0.7.35" = "sha256-6xU2c7p6sgrSVRRT27vwXVBQYws2kRYjC7JYmmMYsKU=";
          "7.0.7.36" = "sha256-rfGTt880kU7nYyOTX0wZI4tOu/eN53un0Hibdt9dqtw=";
          "7.0.7.37" = "sha256-wGKUnjyrC2a3svopqpe6Y7A2540G5bxWPAZEbFFz5Y4=";
          "7.0.7.38" = "sha256-rJV+8wP7hwy5IzGUfrzc71tVPoDHiXwK7IZoifNeGiM=";
          "7.0.7.39" = "sha256-58GxmSO7l+1FbHi2OzJZuAnryOOWfG0IZFA3DGfu3wY=";
          "7.0.8.0" = "sha256-qb2b8dAcVyP9c7oREcFN8Zm4rdpQzlIQOcgD9Og3NNc=";
          "7.0.8.1" = "sha256-dWYr6ALVjj9mCiuBrV6XKWcpAz6fwKEUSB4YB/EvHy8=";
          "7.0.8.2" = "sha256-e3CLOlhFV7XAt5LspP4Hvg2aUYlwO4+LgZbpykWXQzA=";
          "7.0.8.3" = "sha256-U7Kbwx9H84mFrH4l9y3r+Ah57Q7z/SgLbTIvo8hom2o=";
          "7.0.8.4" = "sha256-GS31L0A8WzDG92fjF+CilRU3zBUlpWXdROtyWJPDX14=";
          "7.0.8.5" = "sha256-kaN/xgIgMq7zpaCPZQtgOWF2n7+4PWeK2Dier+LM39E=";
          "7.0.8.6" = "sha256-FzIKIBnInB3G3hXjbvVFWhoCOtLccpgjwgQazepfOLo=";
          "7.0.8.7" = "sha256-+ts2tZ8xDp7uUknssjJrMjpk2mzHFt1tCOzo6ix4C4E=";
          "7.0.8.8" = "sha256-QbPVu2S1AKcgXDsxlvTCIq1Wh+Hi/jBvsRdOzHlTfp0=";
          "7.0.8.9" = "sha256-tG5/AtA32Ww2RJb9zfBXUjD5sic8kVX/1RK7LrqTp/g=";
          "7.0.8.10" = "sha256-EZ+Z54SYBXQfvwp4kLrgsKZTD9qzXdPzkYWy3duicvg=";
          "7.0.8.11" = "sha256-leTaX6EJvItZteelTN/PGvMjAGfJWt9gj/IcCOyh3iA=";
          "7.0.8.12" = "sha256-zTolGD1DPzrU+O1jAcWuXfsJWcHwmwWazuRHuziBv5k=";
          "7.0.8.13" =
            coderRepair definition "7.0.8.13" "magic-priority" "MagickCore/magic.c"
              "sha256-EBnhTvzlIPpSh8lVz3w6mJ27o3VFSYZ3Z50k0QqWV5U=";
          "7.0.8.14" = "sha256-CBT1WZgFrH39b0bu/H6ljApA3sbrFrCn7g1JnTNI4sY=";
          "7.0.8.15" = "sha256-o+u2S4LQQs0ikNFxwW9IKnT/X4bFEjfaXfy3V1P8z7Q=";
          "7.0.8.16" = "sha256-uS+jl8WRWAx1IbBgsu08UGBFIqW9pjtwh93FPpHsOBw=";
          "7.0.8.17" = "sha256-E4qpx6uByXYNt8K68OUwXfyckFU3EQovFszlR9CVKhI=";
          "7.0.8.18" = "sha256-b738dNzg0LxSlG3ivRuh4PACcTAMOOkZKXcti0swPcQ=";
          "7.0.8.19" = "sha256-3AGpdrrwaIiehVqQcPhWxgJO/TjpZlXZwkgq3XQxD1w=";
          "7.0.8.20" = "sha256-s8cjZ/OSmfjTXz35xihPWSXcdOQ/yRT2sJqrib1YCeo=";
          "7.0.8.21" = "sha256-AkhY94dWYk3IfSCcud6vPh9hwjE2ax36v6CipPC3YXk=";
          "7.0.8.22" = "sha256-TgmBklFnGpxUJslpPfDLaw5f/n41KOwZcagkClzM5PQ=";
          "7.0.8.23" = "sha256-pcTBOuXocGNTn1zMZkFyEOxe+qSVYRJuC6BmvQy1O+Q=";
          "7.0.8.24" = "sha256-bB58o2AVN7aZrSa6CZ4CfMhqkteuQH9Q0jXGK12JYyI=";
          "7.0.8.25" = "sha256-LMqg92FiicVrpyBttg5y0GgNaTk7aduO9PQ66FQxsfE=";
          "7.0.8.26" = "sha256-6j3dYIXOavRIjXUfWLJdhBDqNsB3hh0lTfr1PK30Gmo=";
          "7.0.8.27" = "sha256-lIZpaKRH+Pkqlpv1NC1hLQWmTHH8deY7stjs+Ifcf6I=";
          "7.0.8.28" = "sha256-gXzYsD7X7/GN/sbfPBbPTYxZmgY/5/93iPi1q2l4LWk=";
          "7.0.8.29" = "sha256-/Z6bzs5KYwlRdWI/A23rjASzxadC6nx+ugcsHRRA/zA=";
          "7.0.8.30" = "sha256-lqDPThqp0Hq9n0vaQXcoWJ1J6OaiiLfTpL1SuC2C79o=";
          "7.0.8.31" = "sha256-4ARkQIO24LxKV1olnHS7pC8q4azOG9cMHvfrFZDrS9k=";
          "7.0.8.32" = "sha256-Vfn5zWcfa80zopb1HHNYY6cZ9sNCJOmsQHVV20V/ZBQ=";
          "7.0.8.33" = "sha256-kqQInczBpCV0KQw+qTo8N2QWXga2/lG7uCMnWGfP0CY=";
          "7.0.8.34" = "sha256-qZPbXOwoePCxCb4rO9XISp8YesCpDuXKHnLVsXRBze0=";
          "7.0.8.35" = "sha256-8cBxwvly2xgzHze059Z0v8htjWnyGWsOFruEfOma3KA=";
          "7.0.8.36" = "sha256-tD0A6sfkrJRvqtGJyDoyjMraMrHDSb7HeiFkbecJglE=";
          "7.0.8.37" = "sha256-SBhzZ+c2S3Husql6bQAlrH2RTCDdRnUZaySTpXL/BIo=";
          "7.0.8.38" = "sha256-XBCdZWvGRd2DWU2ptVr7opCOsxom51JegVPxc+BicCc=";
          "7.0.8.39" = "sha256-0nzrA6aqzKNEa7gt//V/rFGktkewZ4S7RaUORb1FKHQ=";
          "7.0.8.40" = "sha256-+C4qrOU4ws78t3fcDF9gojm30avd5MKYnya+Pa8JEPA=";
          "7.0.8.41" = "sha256-Qm2Jwp5YRVbkvSxVNPQ5Y6k7mFDNv4WZhP5gOYMF44A=";
          "7.0.8.42" = "sha256-Khyl+cOOZZal7p/buuu6HSG1dhjokscsjk5jztVxr0A=";
          "7.0.8.43" = "sha256-cKuTY0keNtU/I/RcN2PreW3ONmcgpnYhIVm9Cp5r54I=";
          "7.0.8.44" = "sha256-STihMSNtTKpDFD8sd94GmoPN48v7y1UuqjsidF0txu4=";
          "7.0.8.45" = "sha256-N9+tu/jqsFRrqZ3lDk62ZKBo9xGtObh8HuhVetftUhs=";
          "7.0.8.46" = "sha256-5vSbWIPSbH+FIHd5OXvbCD5ims7I3kI+ax0yA44j3tg=";
          "7.0.8.47" = "sha256-jSv6aP6lygS2LAldqMRwe7Ys0ZYaJdAxYqwxEtQrNGo=";
          "7.0.8.48" = "sha256-QFtMLu9vqSb53TO1+OTWOpVs/8AuTNATwXsZMNEBuGk=";
          "7.0.8.49" = "sha256-U/eWO76BUg55np4XihN1eJDtQ7yfry6G+uHPWK6ihXU=";
          "7.0.8.50" = "sha256-//6uEuoacnsgb0KMTSXB7nWA+bGecH/6NuOmQ7mfP54=";
          "7.0.8.51" = "sha256-KrwT13gPm8bTCVE9vpgy6H3eMgCzn4rI+kHaQhBSeOU=";
          "7.0.8.52" = "sha256-1Z8OywI/GqvRsuEx9PvC7KlZ9MHLlSP7dmLiDdA+Ov8=";
          "7.0.8.53" = "sha256-uMNeA/xL0r9mvd/iMqNEc+ffaMNxbIMbp23DBSDntJA=";
          "7.0.8.54" = "sha256-zNJbMYjYM3D5eL4QTEbBjKuChSJGxWyribe3geu9w+g=";
          "7.0.8.55" = "sha256-5FXndt6iH5bkgxxmnMPNRJ70uhioIV9m+DcD/84kzYU=";
          "7.0.8.56" = "sha256-BhuA/cPcJUrLbWEWYWLkzf7V8d7RkDTKDMFUl8Thnzg=";
          "7.0.8.57" = "sha256-Vd0WuB5HxzcvsBOS+uUmqQm/n0KcWvCFLiy/sMSeGOc=";
          "7.0.8.58" = "sha256-BfVZ1EwIi/Lx+pvnP9/gvMAVW/bbDOAdRRz/+01ZAOU=";
          "7.0.8.59" = "sha256-I47hcZb8uAu1hIWRCq78EtSPmeQEPCoo8G/5WIFhxOM=";
          "7.0.8.60" = "sha256-oP+mIQUapmtO7JGXYdGnQa7+qLmTrMJCXj7VhVxUAVY=";
          "7.0.8.61" = "sha256-cBD9l0enCAuWJrQJCLyxIxL6OPOtN4uQigpRmPSbqtk=";
          "7.0.8.62" = "sha256-zq4llt+V0PnkLkBbnBtsNpvx8GX8dAeOdqRcXL3lJg4=";
          "7.0.8.64" = "sha256-ARis5wcIdWXhLNw5D0UkaJpLWToyx158yx4OzXj/Wqw=";
          "7.0.8.65" = "sha256-FK+vci2JZO2N4uvYGEoinlIfFCXhjnJ0gG8G4Ai/mqc=";
          "7.0.8.66" = "sha256-Xvy/pAVGL3ePZvxyfTKCNOs4pnMAyAoRP1dwuAQusZ4=";
          "7.0.8.67" = "sha256-3knUmrAnYD+gHprD3AjZKNXAAtU7xIDVBZNowuGfxY4=";
          "7.0.8.68" = "sha256-w6qIZ4mzbT/h9vmfwaMru/JtTOUfSFsyw6S4XhdqU8k=";
          "7.0.9.0" = "sha256-FxAjm4i/5QWQ6oqCv8KGEREqa8AVP94siUMWeTqEjsQ=";
          "7.0.9.1" = "sha256-mAP8WL3e/YuQIzg5VIFifIwZrWckajfVeyPmCTIDTeg=";
          "7.0.9.2" = "sha256-oz367IWjsNAi9Int7yZSC/RrlLfTmUI0AYvEV89JL6Q=";
          "7.0.9.4" = "sha256-gcG/brLtOILhwAKbqWypEYaD6/bsrEA1mCYrTt9m80U=";
          "7.0.9.5" = "sha256-0Vq9Mefhj37exH3xVnc6I+UQA4blXGzlD1NT6VctNBM=";
          "7.0.9.6" = "sha256-g1F3h5IPw6EhW68rgCX9xvKgmpNP1ZtQB+qiFCJcpfw=";
          "7.0.9.7" = "sha256-YBu277ZMfSgDjMJVsNQzGghpDmFGJSshvyArD6M7aPY=";
          "7.0.9.8" = "sha256-4dY9uZAwO/Kv7W+PUmAcDviX6q3NclmumG+VHwtBWGM=";
          "7.0.9.9" = "sha256-fGLwCcl6LtZ5a+5i36eEDtd1tqtiW185s65+vBCSE30=";
          "7.0.9.10" = "sha256-JH+EpzhbekRIJ7kB2rFm1eO/FOWZXp5JkZegsmQXokQ=";
          "7.0.9.11" = "sha256-TIBiM/MPvgZSc65kRBTmFg4O61qJ8wYrLTQMqprCh4w=";
          "7.0.9.12" = "sha256-0LMYfN5pFfIkg/wemuBAme04BpVyypwxMZQkmUwmSJg=";
          "7.0.9.13" = "sha256-TUiKvlvUwilNcQdOzMI49LTPY7juLwervEC95/mcIf8=";
          "7.0.9.14" = "sha256-KwBKyFS5aWAPcH61+AAbsrL0/8KJp9oopHqpMiupVSk=";
          "7.0.9.15" =
            perlModuleRepair definition "7.0.9.15"
              "sha256-ac6d1M79bomDXMlOhMlBUlbg2lbbWtffsOnwIItP9iw=";
          "7.0.9.16" =
            perlModuleRepair definition "7.0.9.16"
              "sha256-wuawIygRD+GQ/BuKHUwJahjByyuqHGm7N+lNc1nDSzs=";
          "7.0.9.17" = "sha256-lEj85CB68pBsZK3Q9K/VDRjO/i0U2iXLTmCZXg1MPB8=";
          "7.0.9.18" = "sha256-fzj66A53v/r0V6sh+NkB7M8yaPKkSfYhQFk3MaChhQA=";
          "7.0.9.19" = "sha256-fD5tMbrEHm7qoSrqG1686uXZHJiNMoV9Uc8IxnYGckM=";
          "7.0.9.20" = "sha256-XFAT4dr2cEKAsPVt2foYOhCDyMo5HcSURTVce2hIFAA=";
          "7.0.9.21" = "sha256-E4xX+W1PO2h9k3kBArSHXhZXKsI8HCTNIdkO70Dh8So=";
          "7.0.9.22" = "sha256-QtRjf7gpc2jZsnVpkJurEIIdbVZtwYep/z6PZhRm9YE=";
          "7.0.9.23" = "sha256-rVGkZnVh7OAgCHvt03EseVGKGaum8K27yLPVWEVCqRc=";
          "7.0.9.24" = "sha256-6JFjFmQqw0UJb6piXOqElQvpbqEjgMlDnmUaetP9yHQ=";
          "7.0.9.25" = "sha256-cRTW9jWKwca1L+Qz3UwNOF8BfVU3d1d2UHd/UWYlGq0=";
          "7.0.9.26" = "sha256-q8Xhh8LR98OPKGEBlYSCvo77RN0ATYKGqkN8uyEhr84=";
          "7.0.9.27" = "sha256-rup3aL8zDYfvqA+onwPFrMI4Lq4y0dhxrLgT5bEWOVo=";
          "7.0.10.0" = "sha256-uvMeAZqlMxupH1t1D4XhoQeuJuHMxMSAOTxItYtMXoA=";
          "7.0.10.1" = "sha256-YfzXSNPDlixhTC3yZFzwm6eulbSVyycUjdXSqPyZVxM=";
          "7.0.10.2" = "sha256-L7QIpW4GrYDOXBpcPbwsNIhgAMegdARhVp50tdc0joY=";
          "7.0.10.3" = "sha256-bJP3FoGnr4RGPBjBMknqcGw7KhAVyf5/IKcJ0whcK68=";
          "7.0.10.4" = "sha256-C17xkNA5jWgf2UkiBenP2okqh5sfWOkshRer4tiQwj4=";
          "7.0.10.5" = "sha256-AXIpMSKVDIWe9Yg4m3LFdMO9Z+5cmj++m/RjTB8Dy7U=";
          "7.0.10.6" = "sha256-N9NvTXNusW4N1DxQMC4dAdG7ESUWUzPfgnNQiiL4pk0=";
          "7.0.10.7" = "sha256-wR8DHgISH5/j6p2Bi0kaUKDnFXwN2rrMh0XZfoSB1AI=";
          "7.0.10.8" = "sha256-WPUnxnIw5woQYh0xw8vqL2szzyUcV2ca6PdMf1eBxbo=";
          "7.0.10.9" = "sha256-6gjHN5sM5AIXZWaZ5mTVGpPqyBnd53j1DKRXsRD/xeM=";
          "7.0.10.10" = "sha256-Uq+sApVMbG9ZPihC++y2MKdl4hUuuEpfS7R0Ka4g21o=";
          "7.0.10.11" = "sha256-i9iCfNaifbqMzaUVkNgUklhfpc5uAM+8YxExnxX9BDA=";
          "7.0.10.12" = "sha256-6CKiqytgE7N4XJoHT9jBzU/azk5pDS1epzqKtBtFlXc=";
          "7.0.10.13" = "sha256-W4p5dsnHpWB6HP9JlPQUy0Yh0glaDkQy0X6cgwxDvjk=";
          "7.0.10.14" = "sha256-8qYKvGD9xanCYNhKJhyzziUAKCtMFfI/+lA4SJd619E=";
          "7.0.10.15" = "sha256-8PX1/tWx9jifGuI23DY/M0Lm0rZkqFXMZZtO1+kZ2/0=";
          "7.0.10.16" = "sha256-N3N1omQDCif9tkHkhTHAuG2VyQBXexF/cmM3JC0XjIA=";
          "7.0.10.17" = "sha256-sc5PG/axSnSmsZ4NWHHLTnhB4WefBGyGDqzxyGMGg2E=";
          "7.0.10.18" = "sha256-LeCg+slZCDjGP8rKzKRzu+7ASxqFGZJMWjYLRP5mHt0=";
          "7.0.10.19" = "sha256-/ot3BuF5YMUsfMN1nMwls84p0/ormQNdgWVEUAMvqtY=";
          "7.0.10.20" = "sha256-ERHp5X5WegJcW5vF7Vs2F9etgxhFOWC8Lx8AB7EmOXM=";
          "7.0.10.21" = "sha256-mK+jyibbMRXoOl0DiVeJEQzS4Z8J/YavG2ksUc09UVM=";
          "7.0.10.22" = "sha256-OJ40WwvRVGNdYJ728hXqP/OXaDJeMW6+Sl+iYvukUQs=";
          "7.0.10.23" = "sha256-J/iiSFjMVliqB6EwAqQdNCuI5cThkX/01QPbv4y/+Rw=";
          "7.0.10.24" = "sha256-xVW0ckEn+Zk1AMmnurFI5gdac5eVdRa54N2fqgLVyY4=";
          "7.0.10.25" = "sha256-trBYpw6aZOtUZy/cbphN259iUwFRUJ0pCyI5BBMpE7o=";
          "7.0.10.26" = "sha256-vEqn6PpsszOdSCb+gvA3HUhw9r+ub+HynsCo8E1UYEo=";
          "7.0.10.27" = "sha256-wzmMkhCPrDWglRwmhp4yjWpmVLv9wbWnw9wQAYGriBE=";
          "7.0.10.28" = "sha256-nyuLExIiNUsZbGQPyk5T6wu/YiRmIbnUZ/IjNmJy16c=";
          "7.0.10.29" = "sha256-ejozR+iw2uI5ZmPIeWRM68uNTtEVZFtMnbpmSUAisv0=";
          "7.0.10.30" = "sha256-WlMxf2nuZO5FLxWI/HpikglNYQxqI2IBHiziGn/o1qo=";
          "7.0.10.31" = "sha256-/R7UDku+WSO3PkE+t3XGO7NCTxODXO056YtLe4b6kmk=";
          "7.0.10.32" = "sha256-akizax/2bigfJmkqZtjXslPU58PQ4+TKceqKVHvcLKQ=";
          "7.0.10.33" = "sha256-sUsX6YIZzT/2nK5XS3uWRFr7sOclb6exEc48B+S//LA=";
          "7.0.10.34" = "sha256-AgKplkR4XwvZ3mEbsxQfv1edcH7qLdhwYWXJvoFglm0=";
          "7.0.10.35" = "sha256-/KjimCKsl7XedV2ICf/Mxlhd9MTd5h+T0TzivSaZgrc=";
          "7.0.10.36" = "sha256-dDi6HLenvR/vKKQ8LtiLyAGkLnRXwWyojTJJFZSApIs=";
          "7.0.10.37" = "sha256-jrJL6DEbnAYUpcsCnEMAWkkG9TgEucYAicpdW+g217o=";
          "7.0.10.38" = "sha256-iqVV8XQmDNwC5KLCgd8NTcgH9wGYN2RsgNkDke5lvHw=";
          "7.0.10.39" = "sha256-IAVO9I4ktdaHMzVA1gsQOoxraS7H1mUcFsdu5t4YlUU=";
          "7.0.10.40" = "sha256-AK0Fsj/VU/B98WQ4A53sIOm6vXJ71i0CkDFZ0Bc79xI=";
          "7.0.10.41" = "sha256-VKIgxpBfaF0laX03oInTqCHMTqLpCZvawT5+k2YaAmc=";
          "7.0.10.42" = "sha256-PG+zr+l+4J/0+3LhPDJRdhc5NIPAvv1QkDG/egZDgB0=";
          "7.0.10.43" = "sha256-2uyqlfN4mjHwlgB1e33B+23qh5oHecQf7LxBeymK1Bs=";
          "7.0.10.44" = "sha256-4hGt1O/P4r92JRgmDpFMyUq2S1/HVydv52xbrkIbsb8=";
          "7.0.10.45" = "sha256-gzren/4nF4cVZ9VdU9OyfSFUaGjHbsr1tbNErMqUoc4=";
          "7.0.10.46" = "sha256-w8mTbqf1RUqFulq8lvWuY1FN23FF79nQRxBRwiiy/Oc=";
          "7.0.10.47" = "sha256-haREX3T1EovnDCA2HKke66I6+sD5nMv8KFjtfTjb13c=";
          "7.0.10.48" = "sha256-j1h7PQtc5cwboAwZPCizIk1+lYj0f3Ipda5F0/N4YdY=";
          "7.0.10.49" = "sha256-au1ryPfAoLplUkikC7m3X1S2TRSXPeup7qDfSUNfV2A=";
          "7.0.10.50" = "sha256-4GxXO6HZZ/kDruUdVKOnXpLRfqk8HuyFnf4BIRrXilo=";
          "7.0.10.51" = "sha256-+pkxaaBgUiZ+r4HPhbv1owwL8kNREBfZhvR6u+Zf8mI=";
          "7.0.10.52" = "sha256-BUi2AutUB/ejQMYMJYyThgZlDN1Qd34oIPORJWKI6QA=";
          "7.0.10.53" = "sha256-XwYIxLgmASo3gg+SsxBo2Q3HwWvP97I1yZPxrBvw57A=";
          "7.0.10.54" = "sha256-Z2a9FzMLQ/HHSSrDNig2iotU3DRrnTETJnKSpTlktRo=";
          "7.0.10.55" = "sha256-/KvGP1tVM/qNc5G7PPzIwXAAbldjzV+J/z9JW41KEA8=";
          "7.0.10.56" = "sha256-dbS6klM67WeKLJGEnyAsVRi59hg3iHBDzOjXdu5sSnk=";
          "7.0.10.57" = "sha256-5bIW6TkXVEFhPAPp2n2TIIUM+PV3Fh2QKvRf/+v5aQg=";
          "7.0.10.58" = "sha256-Daq7ZGAhZJQPv5XL1vFnCZA+710+7nvTKdqHjxdgXfU=";
          "7.0.10.59" = "sha256-0Om5ODxROWdVOdyZ9MQY7PCJFKLsnaDXMI/0+YR4E0Q=";
          "7.0.10.60" = "sha256-BE/BsnvZqrUV1MUSozzzo5MTryuu9K6/XFwwRLc2buQ=";
          "7.0.10.61" = "sha256-xCG8SO/2qnNzOtfBOzPBJN4JejSQjEFlcdrP5W7ZSvU=";
          "7.0.10.62" = "sha256-hEQhWK6gcAle+oMs/oaP2Z1r799glETwyenxtPJUgM0=";
          "7.0.11.0" = "sha256-lFslNFXNhoVWZ5qThfcl6jNP3WvTpUuoVDHWjY5jees=";
          "7.0.11.1" = "sha256-wEmSQpIA0RaNb0XiYV6K1pOd3bj3VZ69pmm8rGa8MWU=";
          "7.0.11.2" = "sha256-k2lZune7nY/atNnGn5AxbAKn4kZ96jeQrTa01QDDGiI=";
          "7.0.11.3" = "sha256-zu8egfSrjr/p5hxJS4NVwbMruyYqpuwStzfGB+MHikA=";
          "7.0.11.4" = "sha256-94Lx0x2tUNwms0pnjc/DWYoXjSuW0l7s0UdOyxdq+yc=";
          "7.0.11.5" = "sha256-008KtA0KR6EK/63VuXB6rHMEV2sn5KmOKwH4rfShNbU=";
          "7.0.11.6" = "sha256-itwWBXhGU7B4VyuCXozR09VPihtLqGsyyiU8A49+TDc=";
          "7.0.11.7" = "sha256-7sAi1WjQG6+9iriLW/jdH/yb/PPxvm3nKQ/KxikwVf4=";
          "7.0.11.8" = "sha256-5gxDBy7Pl8FlTRClf68J8+ZSW9VqeAH/SjrlxCt9RIw=";
          "7.0.11.9" = "sha256-kFD7S9Uc1LFrQXw3UHayHt4SyffZgPXec//8th3+UXk=";
          "7.0.11.10" = "sha256-iYyqQVM8i9myLbu8FuBdmpxgqAjWaVV//k/ewAzGJeo=";
          "7.0.11.11" = "sha256-mK5FsPkEpzO9EmEyOVhkqROlcwTneZSlyDQUwx/tpUk=";
          "7.0.11.12" = "sha256-tAVOn2tmknkfN/5vKrWBkVIhDmYo5pqNvWakEyDDydM=";
          "7.0.11.13" = "sha256-/EVL5iJyTGIk+myCMLucUBkaBfvwW5ycJao+VJcJC4M=";
          "7.0.11.14" = "sha256-36WqP38onxLC+e5sfBmwKuhXtO7AL0Apj2D1wRBIoBY=";
          "7.1.0.0" = "sha256-5P59vrqx0PtfQAwfj9WjQn5eBerH+429kddzpBh60VA=";
          "7.1.0.1" = "sha256-GWmGwYYBz02xr9ppwJHJbNY1FdrGvA3mbPpnifjPA1s=";
          "7.1.0.2" = "sha256-zSkPD5JAv4JuGW2QYTljSV0sFF5KivVojOtajVUtmqQ=";
          "7.1.0.3" =
            perlModuleRepair definition "7.1.0.3"
              "sha256-xi5XQk36EGJfFBhJJbBuKbD+7AAXgo9Wib0BEjJ2UjI=";
          "7.1.0.4" = "sha256-PoQOAYSak8r6XzFAh9IoFCL/fsHrEEuQeHCVxMKY6Dc=";
          "7.1.0.5" = "sha256-A/n0vSU/AGGsw7PxPMvKhp2i7w+o9dwZUwkpgOfVGcY=";
          "7.1.0.6" = "sha256-DpJaHmGSvykIv88ame7CcfNoRGY6s7bSaQzaqhG5KMc=";
          "7.1.0.7" = "sha256-YHu57V1P6mdh9X0dLaDMz1GCFzhKkEMalknxP1Xgkts=";
          "7.1.0.8" =
            perlModuleRepair definition "7.1.0.8"
              "sha256-PZsx/264QIz2EMi7uCC15GAQwhrswSlrkFvmDuHRJ6c=";
          "7.1.0.9" =
            perlModuleRepair definition "7.1.0.9"
              "sha256-sEOy968G9Yr5eJ4cQqrrg98oBJRP4UtM2rKtDIXjaJM=";
          "7.1.0.10" = "sha256-ohOdqafC6X8ohh37GJhvHQNDXPcujuTMcgpJl7X6jWY=";
          "7.1.0.11" = "sha256-FFLxo96kjN2XrLyazBGkUWoLub+7eRQrmCLvIipM5qM=";
          "7.1.0.12" = "sha256-vgzzd11+EMF5Sbm4QhwH1u5kWQpiVMvrRBL8E6mTgi8=";
          "7.1.0.13" = "sha256-cnLb+Jc0ows+GAHf/NYTnHcbuatd4avT7J76N5j9/Aw=";
          "7.1.0.14" =
            perlModuleRepair definition "7.1.0.14"
              "sha256-fDH/x8zwxvXAfYWSicjhnFRfxm46CROyNWHd+UwAJik=";
          "7.1.0.15" = "sha256-CwJyuLvesxsVwG91dkuTsiGYRT73/Oq7wHZV6Q88c8I=";
          "7.1.0.16" = "sha256-buwzKQZVxAOvftQVaeHJqdHCn0HfUbGoMgfl2o75C2E=";
          "7.1.0.17" =
            perlModuleRepair definition "7.1.0.17"
              "sha256-PwIosh3KUg05S58frJazoOO80JAFzDia6FBBkKxjJgs=";
          "7.1.0.18" = "sha256-gGez9xCHq/wF5kjf+se8pfLURrQzb5C9cA8kkJNTnmw=";
          "7.1.0.19" = "sha256-OFylvYzps35oV3nEaGgXGvlJJlydtABnwcTXRC28cj4=";
          "7.1.0.20" = "sha256-x1JsqLNB5C8Cb4FXYysXIlVfDQFcKBhh2cTTFMDI94w=";
          "7.1.0.21" = "sha256-3X36q0sKHYLLprj4lZ0zyuggRCyiMnH4aFnkgDqtusw=";
          "7.1.0.22" = "sha256-nPhAfFndtZbz7zmh1QoRO7fQpyOkaT78Bm/4xreJxfY=";
          "7.1.0.23" = "sha256-YsJDYokdCvK+moHQERcZW6DsjmmCx1aBlaMwGb/IIYg=";
          "7.1.0.24" =
            perlModuleRepair definition "7.1.0.24"
              "sha256-V8NxK5LI5HQDmQzq1PXF9LX1C+Ol7p52AtRQHbbr7RM=";
          "7.1.0.25" = "sha256-9IYSCZR0z10ls6bv9SgVMinGYUYf0Pl3NnRebGEaQXM=";
          "7.1.0.26" =
            perlModuleRepair definition "7.1.0.26"
              "sha256-q79aw3nJjTZkbSLg8kqf0uv5yST4iLinri4X7ZjXS9Q=";
          "7.1.0.27" =
            perlModuleRepair definition "7.1.0.27"
              "sha256-4NsM8NjLk76Xk/a27D2skRlKdTuAn/LPyouP+0By1jw=";
          "7.1.0.28" = "sha256-dxU4vpLWsTFDRdneslM70Yf/hwHw8SnCXJxjT5uR+Nw=";
          "7.1.0.29" = "sha256-iJvhhf0Xqbmz1AkOKK7N7CiaT2kJZKeWS0+JPHqOwhw=";
          "7.1.0.30" = "sha256-y7wBIWhhOfeCDQG/VcNcXlbR/hcGk5xmpyw4R4XPiq8=";
          "7.1.0.31" = "sha256-LRkD8kRM8m0GDGSpS5egsLWQVfOCYdAxMeRotYFTiDs=";
          "7.1.0.32" =
            perlModuleRepair definition "7.1.0.32"
              "sha256-Ij2Swd5UvajAFEacw7PzDRivq908AE8EbPMJmZNnldw=";
          "7.1.0.33" = "sha256-3RgEVhTBnRFzkxGyB2iMLNSA7TCdRmaF8YEfehHfmO4=";
          "7.1.0.34" = "sha256-alvJYn7P+Mw1+Zp+ELOV3mwCtN3ORlIunWNiqQ96EEM=";
          "7.1.0.35" = "sha256-s2inkqPxBMgZtJa0lTSOU64ouNFbccGM7Yhgg4Iv8ww=";
          "7.1.0.36" = "sha256-73NoZHgRK92rr7soUevlXX0jTRlLo8++Qj5gdfF0p88=";
          "7.1.0.37" = "sha256-pUiIoaRtu4CHBaPmxrXsuT7jAYmorm6g8CMAoKsNCZY=";
          "7.1.0.38" = "sha256-wEq9a4c+Fgpn6XGznySMbL/Ced0/SBLZoK1jswqwBjo=";
          "7.1.0.39" =
            perlModuleRepair definition "7.1.0.39"
              "sha256-64FQUXkzyq1iiKD78B52Fr/pXQ9lD6widUFmjuEK/wU=";
          "7.1.0.40" = "sha256-HnKQc9/73culmalnBuRlekDEMWKeFgQdcW/ni6NBpEg=";
          "7.1.0.41" = "sha256-+OwGtcgsurRzSxZrgg8VEyPHj0OFgNqhds7cY5kMAKI=";
          "7.1.0.42" = "sha256-1dbYu6BDrNG7vNk8UVrJGKDaPhUxMlkv580qRbpT3zs=";
          "7.1.0.43" = "sha256-1K8/Yv0ZKajKFbvevZ3q/bS24MCgi3nD97zdklQTG4s=";
          "7.1.0.44" = "sha256-FTLAjE8Eeq8E4nF6rCPG2GbX4X1gpdLDIK4ph0KF1J8=";
          "7.1.0.45" = "sha256-PfbKbf8VpOiiC0WTxgKFpZ44iQRASU2Ro0TlwOK7Puw=";
          "7.1.0.46" = "sha256-UemGOuSlLWR32grsxPeevM/F2ich56DmO/CfQXANpDw=";
          "7.1.0.47" = "sha256-rUia9YO9/Ate3WwhBslVvzr2j+g49r0ywO6FBexokf8=";
          "7.1.0.48" = "sha256-/+ADGFWrSj9YeTy+YPzyzx5J7GS0rjNFKFvuQEkZJuA=";
          "7.1.0.49" = "sha256-GIYyQkYnMyRTCCgTU+7vJ+hqjQ9fgF+PX7YpPVvGa10=";
          "7.1.0.50" = "sha256-P6x9K+lD91SCLBn4CysfpDGxzWjvs1pLqOswn7W/p58=";
          "7.1.0.51" = "sha256-QzPvL+Y/JRCYivgrcm9bGRnr1UA36mZ0Vmxp/M62fhE=";
          "7.1.0.52" = "sha256-us1tY/FkgvJpv1z+dtNLmisB7HN+nLQf0mEtN/NGmPw=";
          "7.1.0.53" = "sha256-TUyt6PQ1c2tiOCtHL+dSBrju9UCpaIYKzlR2qWeZte8=";
          "7.1.0.54" = "sha256-zKhu7G9Ax7NLQ+zrsqjNlpSZad+44ZEXuwZQF4OWjCA=";
          "7.1.0.55" = "sha256-d+FTVEjWx/lRqMnRCAQka3YES4ea31vx8SyDbtnUtew=";
          "7.1.0.56" = "sha256-WMNsp7t7PXj+5gNpReeeC7V/ZwFa8Iu1jCBIjfUVjYg=";
          "7.1.0.57" = "sha256-4BVzVOAoLTSWivZoaDAha0jRdbZXIM2WULT65a8vYlE=";
          "7.1.0.58" = "sha256-V2f0nPlL/4K1WNecgDn2DI6ktRdTxuSw8WqUQik8+mc=";
          "7.1.0.59" = "sha256-4NEjQSR1QTL6slpM4V2lKciURhpikqu0cHciFtD+/bk=";
          "7.1.0.60" = "sha256-lEJMwTxboY4OXVutuDTOdOqxEgewDqMsH1M6XjTIWIc=";
          "7.1.0.61" = "sha256-BKVer4zgkxEjQtd3++DVeKVWemvr7/Dj3g0wkvwVSgY=";
          "7.1.0.62" = "sha256-0oIRe8bQ6RrRrWhdCWYjuW7Y4in5EciR2DJ3s1DviEo=";
          "7.1.1.0" = "sha256-VeAy+WhY73NGk6o2qlcaLaChPYPNcNPXhiixgfJpwLw=";
          "7.1.1.1" = "sha256-XITsS3GNUSO7MhT303rH1wDUnebKeoboTu8KLyHheMc=";
          "7.1.1.2" = "sha256-Q0kehCplCYhPfvcmI3sagenT3MqawlmxE4zeFCgkeis=";
          "7.1.1.3" = "sha256-EvBkvnvLtboisYgucVVmX2Fr/Y/8m1RMRmyM2wt2AL8=";
          "7.1.1.4" = "sha256-AK8CvQKoNX6ZV/vXIJ/d3LbGqgFyGzFET3Lsb8TP9f8=";
          "7.1.1.5" = "sha256-3SNokwS4z0FXLDr2sN3M/iHFudmr3a+XjzFGlkCNB1A=";
          "7.1.1.6" = "sha256-bnrx4YL4Hmt7krEeeN/bDo1QwWdM8ndsE9uccAdQriA=";
          "7.1.1.7" = "sha256-DQekraHO3rAs+PZZLwKwu/6jxRyhCSeuTULw+xleTSI=";
          "7.1.1.8" = "sha256-ysLkdm8s8b0wG5TdzIbWlA1SGQv8HzEFbqo56c8qvkI=";
          "7.1.1.9" = "sha256-CWr/Zwi/XkWnyUn733+2/VTwnQ755CEhpRvytqkqEx4=";
          "7.1.1.10" = "sha256-UAjYJ6eLVtQ29TLmtve21KaapZNCzj2uADg/RoZxjIk=";
          "7.1.1.11" =
            perlModuleRepair definition "7.1.1.11"
              "sha256-mLsng9p9WwbnVDUpvQe1DQNPumEf8V6IF6D09zlX2TQ=";
          "7.1.1.12" = "sha256-UVZ9Efy8pb1ZHRkc6f34IeLtGxLBrYvCovE9pcYxPzM=";
          "7.1.1.13" = "sha256-jjzhqq0Z2p8spEQHK8xjHRk6IZ4+4RwTrW08iVBEFCw=";
          "7.1.1.14" =
            perlModuleRepair definition "7.1.1.14"
              "sha256-cwnte2bIqo9ngFKegT22ViddwIk/R3DP8hdqKUmigvo=";
          "7.1.1.15" = "sha256-I3IZKnavm+Q8BUPdeubfvzSxH8AgNYNFPOP59wfDa8w=";
          "7.1.1.16" = "sha256-d39T24/MY7bvVSnHQE80o9ST/ZDE45yw3X/dCe5SYuU=";
          "7.1.1.17" = "sha256-j3hAED9xAxKlCm3WonIvGJE5wCJmB7Fq98M/lrzzzr0=";
          "7.1.1.18" = "sha256-d6SaW3yMXoXyHOfsueKgkN5rB6GFCQyXKVd2h3Kbfxg=";
          "7.1.1.19" = "sha256-XJVIsVdSvCWBCLzGvZiA//6P6xD4NqQNPkn5HL9teyU=";
          "7.1.1.20" = "sha256-jioLX+qmqABLfWEeRphOsiF+6v+DR8VkLmzoTsrxZEY=";
          "7.1.1.21" = "sha256-CUAuXxfGV1758BC7LiGuFxDx80JvEVrUMX7pEpwyYI4=";
          "7.1.1.22" = "sha256-bcKsQpIxm5lcb0beEXy+MwiQBjccfx4TEHSN/f2jVEE=";
          "7.1.1.23" = "sha256-d5Oi3k8Rw+4I3V14NxPKC8CDPaUzvACXPTHq7om9sNA=";
          "7.1.1.24" = "sha256-uYF0FI3dh15kqGH1pGBsd3u38zrGt4CIZ1bwX/lx+28=";
          "7.1.1.25" = "sha256-mD3wgGG9z5X+SRRkRP0d65wXawY1nTQxBT9ZgTw+lmg=";
          "7.1.1.26" = "sha256-rCH2WTah/RoHPr0OZTxtEzxDzALXeXdID3DImFaxJBs=";
          "7.1.1.27" = "sha256-URFIGevtULn2JAO292GOwyUdyuobH1iTco++4CzrPPo=";
          "7.1.1.28" = "sha256-aRtv41qjnfNRZ4+2Jneb7ei6Gy8Izh2V1CG5hAonpYI=";
          "7.1.1.29" = "sha256-J70l+UXv3X449vmEWnwKOR/bcy9lLdoUC3Q3acXxBug=";
          "7.1.1.30" = "sha256-H3Gc64Cem5tfSFrxIb498yjArOxvcU9Ydam/sVEt4HQ=";
          "7.1.1.31" = "sha256-yCIQ6j/b0ES2Vro9W0LfHamhjnj8DlABabrXDTsNm6M=";
          "7.1.1.32" = "sha256-/aDBpf31EXIYkwFDcKYwNBPHDgwR8rVDp6Sv82+MbpI=";
          "7.1.1.33" = "sha256-P+UnzgTuVIXcb3cm7M0FyWKt1cXZGEPFq/bGCOT1UzA=";
          "7.1.1.34" = "sha256-GfQwN3S1a+GCxXayZsNLyCT8rvHR0kMZI0TQFa2w7Cg=";
          "7.1.1.35" = "sha256-Q425Mqu/TwjVfonfv9uCQDss7YVo3tXND4edjm+36vQ=";
          "7.1.1.36" = "sha256-yyklqt8SYXfxP2cMisR7qakNAS8HXtUPk20UHRYOPpc=";
          "7.1.1.37" = "sha256-fSlNIM4re7zznuOwemC/K0XWWa2vPBJj30qLMb2a9EM=";
          "7.1.1.38" = "sha256-XkSVMMzsi4WuK/0a13MYT7ekc31A/ZQ524pdS+7kQD4=";
          "7.1.1.39" = "sha256-sutlLZIhvetldyUDiR2L/Pw2s7Giybs1udJHoIll/V0=";
          "7.1.1.40" = "sha256-pquiz9nCDJCWFLMy2LkbOJkJ4jMEGqRtKdueNxxvEUo=";
          "7.1.1.41" = "sha256-yr8lFtzmbaVt1OMHFFO4CO769DJqkyktKiIqTqYj1gE=";
          "7.1.1.43" = "sha256-zrlyJmsj3Hwc/ODaWn8Mms+03IH0DrVCpJR2/tvCYY8=";
          "7.1.1.44" = "sha256-x8rp+IWplXUJCe4q156h9mpqNT8Mbae2iKpIUKocJt8=";
          "7.1.1.45" = "sha256-O4B9oZ1W0ONKVqgry24qTpp323Is/UzsHc/9QqsZJtY=";
          "7.1.1.46" = "sha256-WM2Pfyyar0nbpa9vdAp6KVzst2STxHVAImWz58IePNA=";
          "7.1.1.47" = "sha256-gY4hokiYbxWmugIhqzzLrtPTq+5Kb+tGCcbyQyow1+0=";
          "7.1.2.0" = "sha256-A/4p43a1k4JVs/240fUFFcqkgFXAwnQ/qu6lL8Zzo4s=";
          "7.1.2.1" = "sha256-kwZAc4GnvwrF2XB07KPOnfqsZc7U1E9qR7wk+/xpPpo=";
          "7.1.2.2" = "sha256-9RHetYJ7B5BuBVhkCkNqlmRJSd/WuyGxpkGwlpCsO9w=";
          "7.1.2.3" = "sha256-sWQV6GlKLhXlKC1k/Hs1jzCf86UUqQ612iaGdsdy3j0=";
          "7.1.2.5" = "sha256-nssMSRw3LedFefw3tT6E16IqG/Au+1v5QPgR09AAXn8=";
          "7.1.2.6" = "sha256-ki2slsCLmEjFEp9UStTYk9075OLxcpjuSIlZsu0jW48=";
          "7.1.2.7" = "sha256-1TLHvgtPvRfQPvMR9VrYpIRcY8t0+HJTILfT08anpPc=";
          "7.1.2.8" = "sha256-rPdqna+9GPTdeyTEXKEMd+MSifwo5NoM5cw5Kf0K7xY=";
          "7.1.2.9" = "sha256-R3BuGNClEmi0VUaK1VF2Z9s2BLOhOl6DPMMmSMsg6H0=";
          "7.1.2.10" = "sha256-EiyWEzEESEQUGu9Z8FDiuzoMiYM8YTlQdw02csTy5Og=";
          "7.1.2.11" = "sha256-loBHNjljv4SRdUOst3qGmrwvcujZpOX2I4CHnE/ZJaQ=";
          "7.1.2.12" = "sha256-Uh+nqMD2ZKP1z3Q3y8whnxK9bV/gwfsBTyEvoUUHbmA=";
          "7.1.2.13" =
            perlModuleRepair definition "7.1.2.13"
              "sha256-Nhe//kl2kP/ltzEifQJtsRUOE43bEpSBoeICRC5VhRI=";
          "7.1.2.14" =
            perlModuleRepair definition "7.1.2.14"
              "sha256-IcaD6cMVyFeAWNHJWIy9CwqIUuItKeYPabHyoQ5PCMQ=";
          "7.1.2.15" =
            perlModuleRepair definition "7.1.2.15"
              "sha256-v2Ruf//fULfYhu7Gu+UcPO0cTWj7q/zFNOAUV1NZ/n8=";
          "7.1.2.16" = "sha256-qt+mehBNFKNTOd4PLMKGyXOg9DMpdwxp6WZ6IiCHUPs=";
          "7.1.2.17" = "sha256-T/Zec8NkJIHp49sNgKZGKIpb534zcrot3EnYaWV8oMY=";
          "7.1.2.18" = "sha256-Lbih+brBmDHHZXTk/VFOy4CnGkmRHuXcjB8/ttnVUN8=";
          "7.1.2.19" = "sha256-kf/jVwbvAdD8ljDjqBsWi5vbELXh4LCYPChwY8ziEhA=";
          "7.1.2.20" = "sha256-SIByV6CvRqYwlkxLdxulqVf+MGPP1uK6mRwlPokTh6M=";
          "7.1.2.21" = "sha256-S6W4F5eRDvqT5l+1oCtJYoS4Bp1kUTxtJofIDRgN1w8=";
          "7.1.2.22" = "sha256-eN5Q0A4+e2zOXldRRg1D/tpianeJBEOKuDprUUSflFI=";
          "7.1.2.23" = "sha256-8Sn32H/CHaRT0DLdKRuA6hP68kl/E++Cedl3We19XEY=";
          "7.1.2.24" = "sha256-ZF8dxoSCupUqAqhU/69n78pChxsWjgz3AqBD2y7FRjg=";
          "7.1.2.25" = "sha256-/zPSJ9LhdEMnKA6Vbsn3q6672PSCd9Fs2tkG4F5HlLY=";
          "7.1.2.26" = "sha256-1jWU4zThxBD2APuTcNeNSeTcbzFXIspLoIPoZOXDVMs=";
          "7.1.2.27" = "sha256-SF2tUib9okF+pl8+tuP2Pn1d+srN9vV/nDm27x48tmc=";
          "7.1.2.28" = "sha256-tKXsAjZE/TRfHiKxq5KvP7Z2Lc61begF3eU7DOUVxIE=";
          "7.1.2.29" = "sha256-sFkkrXPGkyumLJsy8zjwYZuQt2cWLIt2fzVmVWGHooQ=";
          "7.1.2.30" = "sha256-MDSmTyI5jhXuPdHmsaqD2DjPxH3xuyRq4OypWQ5qznI=";
          "7.1.2.31" = "sha256-NNnMOs3cPjxCnSOvYO2lzqrEd6iylt25Rp93P0SoCl8=";
          "7.1.2.32" = "sha256-lA40nw7zlOZY/VdAC4PR16gblU9ue9v7+tMbJxjBCt0=";
          "7.1.2.33" = "sha256-x2j/B3zM/xtoKqVmU7VCR7JodSQnypmJkrJMx8WX2ec=";
          "7.1.2.34" = "sha256-9RY6VzocG/8WNY0KWSsvsWitD9O53F/1fceCDuvFz3k=";
          "7.1.2.35" = "sha256-QLb++oj+FspaSz09tRM+rr+wFX8h+YUwveiuxd1bB3Y=";
          "7.1.2.36" = "sha256-W6gH44pry3w8lqFmSF4nDFAXqqaxZvBEDcSyut9uYWc=";
        };
      }
    )
  ];

  packageMeta.security =
    { version }:
    {
      schema = 1;
      forVersion = version;
      upstreamVersion = upstreamTag version;
      purl = "pkg:generic/imagemagick";
      cpe = {
        vendor = "imagemagick";
        product = "imagemagick";
      };
    };
  tests = import ./tests;
}
